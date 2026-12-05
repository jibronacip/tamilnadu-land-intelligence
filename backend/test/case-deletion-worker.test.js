import test from "node:test";
import assert from "node:assert/strict";
import { processNextCaseDeletionJob } from "../src/workers/case-deletion-worker.js";

const job = {
  id: "case-job-1",
  case_id: "case-1",
  requested_by: "user-1",
  attempt_count: 0
};

function fakePool({ hasJob = true, caseExists = true } = {}) {
  const statements = [];
  const client = {
    async query(sql, values = []) {
      statements.push({ sql, values });
      if (sql.includes("SELECT job.id")) {
        return hasJob ? { rowCount: 1, rows: [job] } : { rowCount: 0, rows: [] };
      }
      if (sql.includes("RETURNING lease_token")) return { rowCount: 1, rows: [{ lease_token: "lease-case-1" }] };
      if (sql.includes("SELECT status, lease_token")) {
        return { rowCount: 1, rows: [{ status: "processing", lease_token: "lease-case-1" }] };
      }
      if (sql.includes("SELECT id, status FROM app.cases")) {
        return caseExists ? { rowCount: 1, rows: [{ id: "case-1", status: "deletion_pending" }] } : { rowCount: 0, rows: [] };
      }
      if (sql.includes("SELECT") && sql.includes("AS has_versions")) {
        return { rowCount: 1, rows: [{ has_versions: false, has_active_uploads: false, has_pending_document_deletions: false }] };
      }
      if (sql.includes("SELECT private_storage_key FROM app.document_upload_sessions")) {
        return { rowCount: 2, rows: [{ private_storage_key: "quarantine/upload-1" }, { private_storage_key: "quarantine/upload-2" }] };
      }
      return { rowCount: 1, rows: [] };
    },
    release() {}
  };
  return {
    pool: {
      connect: async () => client,
      async query(sql) {
        statements.push({ sql, values: [] });
        if (sql.includes("SELECT private_storage_key FROM app.document_upload_sessions")) {
          return caseExists
            ? { rowCount: 2, rows: [{ private_storage_key: "quarantine/upload-1" }, { private_storage_key: "quarantine/upload-2" }] }
            : { rowCount: 0, rows: [] };
        }
        return { rowCount: 1, rows: [] };
      }
    },
    statements
  };
}

test("case deletion waits for document deletion and removes residual upload objects", async () => {
  const { pool, statements } = fakePool();
  const deletedKeys = [];
  const processed = await processNextCaseDeletionJob({
    pool,
    storage: { deleteObject: async (key) => deletedKeys.push(key) },
    logger: { info() {}, warn() {} }
  });
  assert.equal(processed, true);
  assert.deepEqual(deletedKeys, ["quarantine/upload-1", "quarantine/upload-2"]);
  assert.equal(statements.some((entry) => entry.sql.includes("DELETE FROM app.cases")), true);
  assert.equal(statements.some((entry) => entry.sql.includes("case.deleted")), true);
  assert.equal(statements.some((entry) => entry.sql.includes("status = 'completed'")), true);
  const claim = statements.find((entry) => entry.sql.includes("SELECT job.id"));
  const completion = statements.find((entry) => entry.sql.includes("AS has_active_uploads"));
  assert.match(claim.sql, /session[.]upload_started_at > now[(][)] - interval '20 minutes'/);
  assert.match(completion.sql, /upload_started_at > now[(][)] - interval '20 minutes'/);
});

test("case deletion job completes when the case row was already removed", async () => {
  const { pool, statements } = fakePool({ caseExists: false });
  await processNextCaseDeletionJob({
    pool, storage: { deleteObject: async () => {} }, logger: { info() {}, warn() {} }
  });
  assert.equal(statements.some((entry) => entry.sql.includes("DELETE FROM app.cases")), false);
  assert.equal(statements.some((entry) => entry.sql.includes("status = 'completed'")), true);
});

test("case deletion worker returns false when no eligible job exists", async () => {
  const { pool } = fakePool({ hasJob: false });
  const processed = await processNextCaseDeletionJob({
    pool, storage: { deleteObject: async () => {} }, logger: { info() {}, warn() {} }
  });
  assert.equal(processed, false);
});


test("case deletion uses the transfer start lease, not the original reservation age", async () => {
  const { pool, statements } = fakePool();
  await processNextCaseDeletionJob({
    pool, storage: { deleteObject: async () => {} }, logger: { info() {}, warn() {} }
  });
  const claim = statements.find((entry) => entry.sql.includes("SELECT job.id"));
  const completion = statements.find((entry) => entry.sql.includes("AS has_active_uploads"));
  assert.match(claim.sql, /session[.]upload_started_at > now[(][)] - interval '20 minutes'/);
  assert.doesNotMatch(claim.sql, /session[.]created_at > now[(][)]/);
  assert.match(completion.sql, /upload_started_at > now[(][)] - interval '20 minutes'/);
});
