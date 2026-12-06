import test from "node:test";
import assert from "node:assert/strict";
import { processNextOfficialSourceDeletionJob } from "../src/workers/official-source-deletion-worker.js";

const job = {
  id: "a6e8c3e1-04e6-49e0-9c4d-1d55d1a4a911",
  source_document_id: "b7c1e5b6-9f4e-4e3a-9b83-fc13d5f0a8c1",
  requested_by: "00000000-0000-4000-8000-000000000001",
  private_storage_key: "sources/tn-land-eservices/00000000-0000-4000-8000-000000000002",
  attempt_count: 0,
  derivative_key_pairs: ["derivatives/source-doc/page-1-jpg\nderivatives/source-doc/page-1-thumb-jpg"],
  text_payload_keys: ["sources/tn-land-eservices/00000000-0000-4000-8000-000000000003"]
};

function fakePool({ hasJob = true, scanActive = false, extractionActive = false, leaseValid = true } = {}) {
  const statements = [];
  const client = {
    async query(sql, values = []) {
      statements.push({ sql, values });
      if (sql === "BEGIN" || sql === "COMMIT" || sql === "ROLLBACK") {
        return { rowCount: 0, rows: [] };
      }
      if (sql.includes("SELECT job.id")) {
        if (scanActive || extractionActive) {
          assert.match(sql, /NOT EXISTS/);
          if (scanActive) assert.match(sql, /official_source_processing_outbox/);
          if (extractionActive) assert.match(sql, /official_source_extraction_outbox/);
          return { rowCount: 0, rows: [] };
        }
        return hasJob ? { rowCount: 1, rows: [job] } : { rowCount: 0, rows: [] };
      }
      if (sql.includes("RETURNING lease_token")) {
        return { rowCount: 1, rows: [{ lease_token: "source-delete-lease" }] };
      }
      if (sql.includes("SELECT status, lease_token")) {
        return {
          rowCount: 1,
          rows: [{
            status: "processing",
            lease_token: leaseValid ? "source-delete-lease" : "stale-lease"
          }]
        };
      }
      return { rowCount: 1, rows: [] };
    },
    release() {}
  };
  return { pool: { connect: async () => client }, statements };
}

test("deletion worker removes the private object and appends a deletion event", async () => {
  const { pool, statements } = fakePool();
  const removed = [];
  const result = await processNextOfficialSourceDeletionJob({
    pool,
    storage: { deleteObject: async (key) => removed.push(key) },
    logger: { info() {}, warn() {} }
  });
  assert.equal(result, true);
  assert.deepEqual(removed, [
    "sources/tn-land-eservices/00000000-0000-4000-8000-000000000003",
    "derivatives/source-doc/page-1-jpg",
    "derivatives/source-doc/page-1-thumb-jpg",
    job.private_storage_key
  ]);
  assert.equal(statements.some((entry) =>
    entry.sql.includes("INSERT INTO app.official_source_document_events") &&
    entry.sql.includes("'deleted'")
  ), true);
  assert.equal(statements.some((entry) =>
    entry.sql.includes("UPDATE app.official_source_deletion_jobs") &&
    entry.sql.includes("status = 'completed'")
  ), true);
  assert.equal(statements.some((entry) =>
    entry.sql.includes("DELETE FROM app.official_source_documents")
  ), false);
});

test("deletion waits while a source scan holds an active lease", async () => {
  const { pool } = fakePool({ scanActive: true });
  let deleteCalled = false;
  const result = await processNextOfficialSourceDeletionJob({
    pool,
    storage: { deleteObject: async () => { deleteCalled = true; } },
    logger: { info() {}, warn() {} }
  });
  assert.equal(result, false);
  assert.equal(deleteCalled, false);
});

test("deletion is idempotent when storage removal succeeds but the lease is stale", async () => {
  const { pool, statements } = fakePool({ leaseValid: false });
  let deleteCalled = false;
  const result = await processNextOfficialSourceDeletionJob({
    pool,
    storage: { deleteObject: async () => { deleteCalled = true; } },
    logger: { info() {}, warn() {} }
  });
  assert.equal(result, true);
  assert.equal(deleteCalled, true);
  assert.equal(statements.some((entry) =>
    entry.sql.includes("INSERT INTO app.official_source_document_events")
  ), false);
});

test("storage deletion failures schedule a bounded retry", async () => {
  const { pool, statements } = fakePool();
  await processNextOfficialSourceDeletionJob({
    pool,
    storage: {
      deleteObject: async () => {
        throw Object.assign(new Error("temporary storage failure"), { code: "ECONNRESET" });
      }
    },
    logger: { info() {}, warn() {} }
  });
  assert.equal(statements.some((entry) =>
    entry.sql.includes("SET status = 'failed'") &&
    entry.values.includes("ECONNRESET")
  ), true);
});

test("deletion worker returns false when no deletion job is pending", async () => {
  const { pool } = fakePool({ hasJob: false });
  const result = await processNextOfficialSourceDeletionJob({
    pool, storage: {}, logger: { info() {}, warn() {} }
  });
  assert.equal(result, false);
});


test("deletion waits while official source extraction holds an active lease", async () => {
  const { pool } = fakePool({ extractionActive: true });
  let deleteCalled = false;
  const result = await processNextOfficialSourceDeletionJob({
    pool,
    storage: { deleteObject: async () => { deleteCalled = true; } },
    logger: { info() {}, warn() {} }
  });
  assert.equal(result, false);
  assert.equal(deleteCalled, false);
});
