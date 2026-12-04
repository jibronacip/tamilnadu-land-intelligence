import test from "node:test";
import assert from "node:assert/strict";
import { processNextDocumentDeletionJob } from "../src/workers/document-deletion-worker.js";

const job = {
  id: "d1c4c4d4-8d0a-4f90-8ad7-8e5e3a6a4a11",
  case_id: "a6e8c3e1-04e6-49e0-9c4d-1d55d1a4a911",
  document_version_id: "b7c1e5b6-9f4e-4e3a-9b83-fc13d5f0a8c1",
  requested_by: "c2b7b2a1-4f8e-4b0e-8b5e-2c5a5e2f7f10",
  document_id: "e8d1e6b5-9f4e-4e3a-9b83-fc13d5f0a8c1",
  private_storage_key: "quarantine/original",
  derivative_storage_keys: ["derivatives/page-1", "derivatives/page-2"],
  attempt_count: 0
};

function fakePool({ hasJob = true } = {}) {
  const statements = [];
  const client = {
    async query(sql, values = []) {
      statements.push({ sql, values });
      if (sql.includes("SELECT job.id")) return hasJob ? { rowCount: 1, rows: [job] } : { rowCount: 0, rows: [] };
      if (sql.includes("RETURNING lease_token")) return { rowCount: 1, rows: [{ lease_token: "lease-token-1" }] };
      if (sql.includes("SELECT status, lease_token")) return { rowCount: 1, rows: [{ status: "processing", lease_token: "lease-token-1" }] };
      return { rowCount: 1, rows: [] };
    },
    release() {}
  };
  return { pool: { connect: async () => client }, statements };
}

test("deletion worker removes source and derivatives before purging database records", async () => {
  const { pool, statements } = fakePool();
  const deletedKeys = [];
  const processed = await processNextDocumentDeletionJob({
    pool,
    storage: { deleteObject: async (key) => deletedKeys.push(key) },
    logger: { info() {}, warn() {} }
  });
  assert.equal(processed, true);
  assert.deepEqual(deletedKeys, [
    "quarantine/original",
    "derivatives/page-1",
    "derivatives/page-2"
  ]);
  assert.equal(statements.some((entry) => entry.sql.includes("DELETE FROM app.comparison_runs")), true);
  assert.equal(statements.some((entry) => entry.sql.includes("DELETE FROM app.document_versions")), true);
  assert.equal(statements.some((entry) => entry.sql.includes("DELETE FROM app.documents")), true);
  assert.equal(statements.some((entry) => entry.sql.includes("status = 'completed'") && entry.sql.includes("derivative_storage_keys = '[]'::jsonb")), true);
});

test("storage deletion failures remain queued for retry", async () => {
  const { pool, statements } = fakePool();
  await processNextDocumentDeletionJob({
    pool,
    storage: { deleteObject: async () => { throw Object.assign(new Error("offline"), { code: "ECONNREFUSED" }); } },
    logger: { info() {}, warn() {} }
  });
  assert.equal(statements.some((entry) => entry.sql.includes("SET status = 'failed'") && entry.values[1] === "ECONNREFUSED"), true);
  assert.equal(statements.some((entry) => entry.sql.includes("DELETE FROM app.document_versions")), false);
});

test("deletion worker returns false when no jobs are eligible", async () => {
  const { pool } = fakePool({ hasJob: false });
  const processed = await processNextDocumentDeletionJob({
    pool, storage: {}, logger: { info() {}, warn() {} }
  });
  assert.equal(processed, false);
});


test("deletion worker can claim cleanup after a case cascade removed the version row", async () => {
  let claimSql = "";
  const client = {
    async query(sql) {
      if (sql.includes("SELECT job.id")) {
        claimSql = sql;
        return { rowCount: 0, rows: [] };
      }
      return { rowCount: 1, rows: [] };
    },
    release() {}
  };
  await processNextDocumentDeletionJob({
    pool: { connect: async () => client },
    storage: {},
    logger: { info() {}, warn() {} }
  });
  assert.match(claimSql, /LEFT JOIN app\.document_versions/);
  assert.match(claimSql, /version\.id IS NULL/);
});
