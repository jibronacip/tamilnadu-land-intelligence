import test from "node:test";
import assert from "node:assert/strict";
import { Readable } from "node:stream";
import { processNextOfficialSourceScanJob } from "../src/workers/official-source-scan-worker.js";

const job = {
  id: "a6e8c3e1-04e6-49e0-9c4d-1d55d1a4a911",
  source_document_id: "b7c1e5b6-9f4e-4e3a-9b83-fc13d5f0a8c1",
  private_storage_key: "sources/tn-land-eservices/00000000-0000-4000-8000-000000000001",
  attempt_count: 0,
  allowed_extract: false
};

function fakePool({ hasJob = true, permissionDecision = "approved", allowedExtract = false, allowedDerive = false, deletionRequested = false } = {}) {
  const statements = [];
  const client = {
    async query(sql, values = []) {
      statements.push({ sql, values });
      if (sql.includes("SELECT outbox.id")) {
        return hasJob ? { rowCount: 1, rows: [job] } : { rowCount: 0, rows: [] };
      }
      if (sql.includes("RETURNING lease_token")) {
        return { rowCount: 1, rows: [{ lease_token: "source-lease-1" }] };
      }
      if (sql.includes("SELECT status, lease_token")) {
        return { rowCount: 1, rows: [{ status: "processing", lease_token: "source-lease-1" }] };
      }
      if (sql.includes("SELECT decision, allowed_store, allowed_extract")) {
        return { rowCount: 1, rows: [{ decision: permissionDecision, allowed_store: permissionDecision === "approved", allowed_extract: allowedExtract, allowed_derive: allowedDerive, started: true, current: true }] };
      }
      if (sql.includes("SELECT 1 FROM app.official_source_deletion_jobs")) {
        return { rowCount: deletionRequested ? 1 : 0, rows: [] };
      }
      return { rowCount: 1, rows: [] };
    },
    release() {}
  };
  return { pool: { connect: async () => client }, statements };
}

test("source scan worker claims private source artifacts using a lease", async () => {
  const { pool, statements } = fakePool();
  let opened;
  const result = await processNextOfficialSourceScanJob({
    pool,
    storage: {
      openReadStream: async (key) => {
        opened = key;
        return Readable.from([Buffer.from("private source")]);
      }
    },
    scanner: { scanStream: async () => ({ status: "clean" }) },
    logger: { info() {}, warn() {} }
  });
  assert.equal(result, true);
  assert.equal(opened, job.private_storage_key);
  const claim = statements.find((entry) => entry.sql.includes("SELECT outbox.id"));
  assert.match(claim.sql, /FOR UPDATE OF outbox SKIP LOCKED/);
  assert.equal(statements.some((entry) =>
    entry.sql.includes("INSERT INTO app.official_source_document_events") &&
    entry.values[1] === "scan_clean"
  ), true);
  assert.equal(statements.some((entry) =>
    entry.sql.includes("SET status = 'completed'")
  ), true);
});

test("infected source documents are rejected and never receive a clean event", async () => {
  const { pool, statements } = fakePool();
  await processNextOfficialSourceScanJob({
    pool,
    storage: { openReadStream: async () => Readable.from([Buffer.from("infected")]) },
    scanner: { scanStream: async () => ({ status: "infected" }) },
    logger: { info() {}, warn() {} }
  });
  assert.equal(statements.some((entry) =>
    entry.sql.includes("INSERT INTO app.official_source_document_events") &&
    entry.values[1] === "scan_rejected"
  ), true);
  assert.equal(statements.some((entry) => entry.values.includes("scan_clean")), false);
});

test("scanner outages append an error event and schedule a retry", async () => {
  const { pool, statements } = fakePool();
  await processNextOfficialSourceScanJob({
    pool,
    storage: { openReadStream: async () => Readable.from([Buffer.from("private")]) },
    scanner: {
      scanStream: async () => {
        throw Object.assign(new Error("scanner unavailable"), { code: "ECONNREFUSED" });
      }
    },
    logger: { info() {}, warn() {} }
  });
  assert.equal(statements.some((entry) =>
    entry.sql.includes("INSERT INTO app.official_source_document_events") &&
    entry.sql.includes("'scan_error'")
  ), true);
  assert.equal(statements.some((entry) =>
    entry.sql.includes("SET status = 'failed'") && entry.values[0] === "ECONNREFUSED"
  ), true);
});

test("source scan worker returns false when no pending scan exists", async () => {
  const { pool } = fakePool({ hasJob: false });
  const result = await processNextOfficialSourceScanJob({
    pool, storage: {}, scanner: {}, logger: { info() {}, warn() {} }
  });
  assert.equal(result, false);
});


test("scan result is not marked clean after permission revocation", async () => {
  const { pool, statements } = fakePool({ permissionDecision: "revoked" });
  let opened;
  await processNextOfficialSourceScanJob({
    pool,
    storage: { openReadStream: async (key) => { opened = key; return Readable.from([Buffer.from("private")]); } },
    scanner: { scanStream: async () => ({ status: "clean" }) },
    logger: { info() {}, warn() {} }
  });
  assert.equal(opened, job.private_storage_key);
  assert.equal(statements.some((entry) =>
    entry.sql.includes("INSERT INTO app.official_source_document_events") &&
    entry.values[1] === "scan_clean"
  ), false);
  assert.equal(statements.some((entry) =>
    entry.sql.includes("SET status = 'completed'")
  ), true);
});

test("scan result is not marked clean when deletion has been requested", async () => {
  const { pool, statements } = fakePool({ deletionRequested: true });
  await processNextOfficialSourceScanJob({
    pool,
    storage: { openReadStream: async () => Readable.from([Buffer.from("private")]) },
    scanner: { scanStream: async () => ({ status: "clean" }) },
    logger: { info() {}, warn() {} }
  });
  assert.equal(statements.some((entry) =>
    entry.sql.includes("INSERT INTO app.official_source_document_events") &&
    entry.values[1] === "scan_clean"
  ), false);
});


test("clean scan queues extraction only when extract and derivative scopes are granted", async () => {
  const { pool, statements } = fakePool({ allowedExtract: true, allowedDerive: true });
  await processNextOfficialSourceScanJob({
    pool,
    storage: { openReadStream: async () => Readable.from([Buffer.from("private")]) },
    scanner: { scanStream: async () => ({ status: "clean" }) },
    logger: { info() {}, warn() {} }
  });
  assert.equal(statements.some((entry) =>
    entry.sql.includes("INSERT INTO app.official_source_extraction_outbox")
  ), true);
  assert.equal(statements.some((entry) =>
    entry.sql.includes("'extraction_queued'")
  ), true);
});

test("clean scan does not queue extraction when derivative permission is absent", async () => {
  const { pool, statements } = fakePool({ allowedExtract: true, allowedDerive: false });
  await processNextOfficialSourceScanJob({
    pool,
    storage: { openReadStream: async () => Readable.from([Buffer.from("private")]) },
    scanner: { scanStream: async () => ({ status: "clean" }) },
    logger: { info() {}, warn() {} }
  });
  assert.equal(statements.some((entry) =>
    entry.sql.includes("INSERT INTO app.official_source_extraction_outbox")
  ), false);
});
