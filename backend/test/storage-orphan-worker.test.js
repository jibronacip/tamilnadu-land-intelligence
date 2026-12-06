import test from "node:test";
import assert from "node:assert/strict";
import {
  processNextStorageOrphanJob,
  reconcileStorageOrphanPage
} from "../src/workers/storage-orphan-worker.js";

const old = new Date("2020-01-01T00:00:00.000Z").toISOString();

function inventoryPool({ referenced = false } = {}) {
  const statements = [];
  const client = {
    async query(sql, values = []) {
      statements.push({ sql, values });
      if (sql.includes("pg_try_advisory_xact_lock")) return { rowCount: 1, rows: [{ acquired: true }] };
      if (sql.includes("SELECT prefix, continuation_token")) {
        return { rowCount: 1, rows: [{ prefix: "quarantine/", continuation_token: null }] };
      }
      if (sql.includes("AS referenced")) return { rowCount: 1, rows: [{ referenced }] };
      if (sql.includes("INSERT INTO app.storage_orphan_cleanup_jobs")) return { rowCount: 1, rows: [{ id: "orphan-job" }] };
      return { rowCount: 1, rows: [] };
    },
    release() {}
  };
  return { pool: { connect: async () => client }, statements };
}

function processingPool({ hasJob = true, referenced = false } = {}) {
  const statements = [];
  const client = {
    async query(sql, values = []) {
      statements.push({ sql, values });
      if (sql.includes("SELECT id, storage_key, attempt_count")) {
        return hasJob ? {
          rowCount: 1,
          rows: [{ id: "orphan-job", storage_key: "quarantine/orphan-1", attempt_count: 0 }]
        } : { rowCount: 0, rows: [] };
      }
      if (sql.includes("RETURNING lease_token")) return { rowCount: 1, rows: [{ lease_token: "lease-1" }] };
      return { rowCount: 1, rows: [] };
    },
    release() {}
  };
  return {
    pool: {
      connect: async () => client,
      async query(sql, values = []) {
        statements.push({ sql, values });
        if (sql.includes("AS referenced")) return { rowCount: 1, rows: [{ referenced }] };
        return { rowCount: 1, rows: [] };
      }
    },
    statements
  };
}

test("reconciliation queues old unreferenced objects from both private namespaces", async () => {
  const { pool, statements } = inventoryPool();
  const prefixes = [];
  const storage = {
    async listObjects({ prefix }) {
      prefixes.push(prefix);
      return {
        objects: [{ key: prefix + "orphan-1", lastModified: old, byteSize: 12 }],
        nextToken: null
      };
    }
  };
  const result = await reconcileStorageOrphanPage({
    pool, storage, logger: { info() {} }, graceHours: 48, maxPages: 3
  });
  assert.equal(result.candidates, 3);
  assert.equal(result.completedCycle, true);
  assert.deepEqual(prefixes, ["quarantine/", "derivatives/", "sources/"]);
  assert.equal(statements.filter((entry) => entry.sql.includes("INSERT INTO app.storage_orphan_cleanup_jobs")).length, 3);
});

test("reconciliation ignores referenced objects including page thumbnails", async () => {
  const { pool, statements } = inventoryPool({ referenced: true });
  const result = await reconcileStorageOrphanPage({
    pool,
    storage: {
      async listObjects({ prefix }) {
        return { objects: [{ key: prefix + "live", lastModified: old }], nextToken: null };
      }
    },
    graceHours: 48,
    maxPages: 2
  });
  assert.equal(result.candidates, 0);
  assert.equal(
    statements.some((entry) => entry.sql.includes("thumbnail_storage_key")),
    true
  );
  assert.equal(
    statements.some((entry) => entry.sql.includes("official_source_documents")),
    true
  );
  assert.equal(
    statements.some((entry) => entry.sql.includes("official_source_pages")),
    true
  );
  assert.equal(
    statements.some((entry) => entry.sql.includes("official_source_extraction_runs")),
    true
  );
  assert.equal(statements.some((entry) => entry.sql.includes("INSERT INTO app.storage_orphan_cleanup_jobs")), false);
});

test("orphan worker rechecks references and skips a now-referenced object", async () => {
  const { pool, statements } = processingPool({ referenced: true });
  let deleted = false;
  const processed = await processNextStorageOrphanJob({
    pool,
    storage: { deleteObject: async () => { deleted = true; } },
    logger: { info() {}, warn() {} }
  });
  assert.equal(processed, true);
  assert.equal(deleted, false);
  assert.equal(statements.some((entry) => entry.values[0] === "skipped"), true);
});

test("orphan worker removes an unreferenced object", async () => {
  const { pool, statements } = processingPool();
  const deleted = [];
  const processed = await processNextStorageOrphanJob({
    pool,
    storage: { deleteObject: async (key) => deleted.push(key) },
    logger: { info() {}, warn() {} }
  });
  assert.equal(processed, true);
  assert.deepEqual(deleted, ["quarantine/orphan-1"]);
  assert.equal(statements.some((entry) => entry.values[0] === "completed"), true);
});

test("orphan worker retries storage failures", async () => {
  const { pool, statements } = processingPool();
  await processNextStorageOrphanJob({
    pool,
    storage: { deleteObject: async () => { throw Object.assign(new Error("offline"), { code: "ECONNREFUSED" }); } },
    logger: { info() {}, warn() {} }
  });
  assert.equal(statements.some((entry) => entry.sql.includes("SET status = 'failed'") && entry.values[0] === "ECONNREFUSED"), true);
});

test("orphan worker returns false when no cleanup job is available", async () => {
  const { pool } = processingPool({ hasJob: false });
  const processed = await processNextStorageOrphanJob({
    pool, storage: {}, logger: { info() {}, warn() {} }
  });
  assert.equal(processed, false);
});


test("reconciliation ignores objects inside the configured grace period", async () => {
  const { pool, statements } = inventoryPool();
  const recent = new Date().toISOString();
  const result = await reconcileStorageOrphanPage({
    pool,
    storage: {
      async listObjects({ prefix }) {
        return { objects: [{ key: prefix + "recent", lastModified: recent }], nextToken: null };
      }
    },
    graceHours: 48,
    maxPages: 2
  });
  assert.equal(result.candidates, 0);
  assert.equal(statements.some((entry) => entry.sql.includes("INSERT INTO app.storage_orphan_cleanup_jobs")), false);
});

test("reconciliation persists pagination cursor and resumes the same prefix", async () => {
  const statements = [];
  let state = { prefix: "quarantine/", continuation_token: null };
  const client = {
    async query(sql, values = []) {
      statements.push({ sql, values });
      if (sql.includes("pg_try_advisory_xact_lock")) return { rowCount: 1, rows: [{ acquired: true }] };
      if (sql.includes("SELECT prefix, continuation_token")) return { rowCount: 1, rows: [state] };
      if (sql.includes("UPDATE app.storage_orphan_scan_state") && sql.includes("continuation_token = $1")) {
        state = { ...state, continuation_token: values[0] };
      }
      if (sql.includes("AS referenced")) return { rowCount: 1, rows: [{ referenced: true }] };
      return { rowCount: 1, rows: [] };
    },
    release() {}
  };
  const pool = { connect: async () => client };
  const result = await reconcileStorageOrphanPage({
    pool,
    storage: {
      async listObjects() {
        return { objects: [], nextToken: "resume-here" };
      }
    },
    maxPages: 1
  });
  assert.equal(result.completedCycle, false);
  assert.equal(state.continuation_token, "resume-here");
});
