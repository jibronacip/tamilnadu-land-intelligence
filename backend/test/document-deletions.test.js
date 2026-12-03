import test from "node:test";
import assert from "node:assert/strict";
import pino from "pino";
import request from "supertest";
import { createApp } from "../src/app.js";

const caseId = "a6e8c3e1-04e6-49e0-9c4d-1d55d1a4a911";
const versionId = "b7c1e5b6-9f4e-4e3a-9b83-fc13d5f0a8c1";

function makeApp(role = "owner") {
  const statements = [];
  const client = {
    async query(sql) {
      statements.push(sql);
      if (sql.includes("SELECT cm.role")) return { rowCount: 1, rows: [{ role }] };
      if (sql.includes("SELECT dv.id")) {
        return {
          rowCount: 1,
          rows: [{
            id: versionId,
            document_id: "e8d1e6b5-9f4e-4e3a-9b83-fc13d5f0a8c1",
            private_storage_key: "quarantine/source",
            lifecycle_status: "available",
            derivative_storage_keys: ["derivatives/page-1"]
          }]
        };
      }
      if (sql.includes("SELECT id, status FROM app.document_deletion_jobs")) return { rowCount: 0, rows: [] };
      if (sql.includes("RETURNING id, status")) return { rowCount: 1, rows: [{ id: "f8d1e6b5-9f4e-4e3a-9b83-fc13d5f0a8c1", status: "pending" }] };
      return { rowCount: 1, rows: [] };
    },
    release() {}
  };
  const pool = { connect: async () => client };
  return {
    app: createApp({
      config: { corsOrigins: [] },
      pool,
      logger: pino({ level: "silent" }),
      authenticate: (req, _res, next) => {
        req.auth = { userId: "c2b7b2a1-4f8e-4b0e-8b5e-2c5a5e2f7f10" };
        next();
      }
    }),
    statements
  };
}

test("owner can request deletion and the version is queued before bytes are removed", async () => {
  const { app, statements } = makeApp("owner");
  const response = await request(app)
    .post(`/api/v1/cases/${caseId}/documents/${versionId}/deletion-requests`);
  assert.equal(response.status, 202);
  assert.equal(response.body.data.status, "pending");
  assert.equal(statements.some((sql) => sql.includes("lifecycle_status = 'deletion_pending'")), true);
  assert.equal(statements.some((sql) => sql.includes("INSERT INTO app.document_deletion_jobs")), true);
});

test("viewer cannot request document deletion", async () => {
  const { app, statements } = makeApp("viewer");
  const response = await request(app)
    .post(`/api/v1/cases/${caseId}/documents/${versionId}/deletion-requests`);
  assert.equal(response.status, 403);
  assert.equal(statements.some((sql) => sql.includes("INSERT INTO app.document_deletion_jobs")), false);
});
