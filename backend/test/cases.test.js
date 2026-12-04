import test from "node:test";
import assert from "node:assert/strict";
import pino from "pino";
import request from "supertest";
import { createApp } from "../src/app.js";

const config = { corsOrigins: ["http://localhost:3000"], oidc: null };
const logger = pino({ level: "silent" });
const principal = {
  userId: "6b8c18c0-7b9e-4c1b-8f14-9d67a4d8a8a1",
  preferredLanguage: "en"
};
const authenticate = (req, _res, next) => {
  req.auth = principal;
  next();
};

function appWith(pool) {
  return createApp({ config, pool, logger, authenticate });
}

test("case listing is scoped to the authenticated user's memberships", async () => {
  let query;
  const pool = {
    query: async (...args) => {
      query = args;
      return { rows: [{ id: "case-id", title: "My land", role: "owner" }] };
    }
  };
  const response = await request(appWith(pool)).get("/api/v1/cases");
  assert.equal(response.status, 200);
  assert.equal(response.body.data[0].title, "My land");
  assert.equal(query[1][0], principal.userId);
  assert.match(query[0], /cm\.user_id = \$1/);
});

test("case detail returns not found when the user is not a member", async () => {
  const pool = { query: async () => ({ rows: [], rowCount: 0 }) };
  const response = await request(appWith(pool))
    .get("/api/v1/cases/6b8c18c0-7b9e-4c1b-8f14-9d67a4d8a8a1");
  assert.equal(response.status, 404);
  assert.equal(response.body.error.code, "NOT_FOUND");
});

test("case creation validates input before opening a database transaction", async () => {
  const pool = {
    connect: async () => {
      throw new Error("Database must not be reached for invalid input");
    }
  };
  const response = await request(appWith(pool))
    .post("/api/v1/cases")
    .send({ title: "My land", unexpected: true });
  assert.equal(response.status, 400);
  assert.equal(response.body.error.code, "VALIDATION_ERROR");
});

test("case creation commits case, owner membership and audit event atomically", async () => {
  const statements = [];
  const client = {
    query: async (sql, values = []) => {
      statements.push({ sql, values });
      if (sql.includes("INSERT INTO app.cases")) {
        return { rows: [{
          id: "case-123",
          title: "Gingee land",
          goalCode: null,
          goalDescription: null,
          preferredLanguage: "ta",
          status: "active",
          createdAt: "2026-12-03T00:00:00Z",
          updatedAt: "2026-12-03T00:00:00Z"
        }] };
      }
      return { rows: [], rowCount: 1 };
    },
    release: () => {}
  };
  const pool = { connect: async () => client };
  const response = await request(appWith(pool))
    .post("/api/v1/cases")
    .send({ title: "Gingee land", preferredLanguage: "ta" });

  assert.equal(response.status, 201);
  assert.equal(response.body.data.role, "owner");
  assert.deepEqual(statements.map((entry) => entry.sql.trim().split(/\s+/)[0]), [
    "BEGIN", "INSERT", "INSERT", "INSERT", "COMMIT"
  ]);
  assert.equal(statements[2].values[1], principal.userId);
});

test("case routes fail closed when OIDC is not configured", async () => {
  const response = await request(createApp({
    config,
    pool: { query: async () => ({ rows: [] }) },
    logger
  })).get("/api/v1/cases");
  assert.equal(response.status, 503);
  assert.equal(response.body.error.code, "AUTHENTICATION_NOT_CONFIGURED");
});


test("case owner can request deletion and queues every document version", async () => {
  const statements = [];
  const client = {
    async query(sql, values = []) {
      statements.push({ sql, values });
      if (sql.includes("SELECT c.owner_user_id")) {
        return { rowCount: 1, rows: [{ owner_user_id: principal.userId, status: "active", role: "owner" }] };
      }
      if (sql.includes("SELECT id, status FROM app.case_deletion_jobs")) return { rowCount: 0, rows: [] };
      if (sql.includes("INSERT INTO app.case_deletion_jobs")) {
        return { rowCount: 1, rows: [{ id: "case-delete-job", status: "pending" }] };
      }
      return { rowCount: 1, rows: [] };
    },
    release() {}
  };
  const app = createApp({
    config, pool: { connect: async () => client }, logger,
    storage: { deleteObject: async () => {} }, authenticate
  });
  const response = await request(app).delete("/api/v1/cases/6b8c18c0-7b9e-4c1b-8f14-9d67a4d8a8a1");
  assert.equal(response.status, 202);
  assert.equal(response.body.data.deletionJobId, "case-delete-job");
  assert.equal(statements.some((entry) => entry.sql.includes("status = 'deletion_pending'")), true);
  assert.equal(statements.some((entry) => entry.sql.includes("INSERT INTO app.document_deletion_jobs")), true);
  assert.equal(statements.some((entry) => entry.sql.includes("INSERT INTO app.case_deletion_jobs")), true);
});

test("case viewer cannot request case deletion", async () => {
  const statements = [];
  const client = {
    async query(sql) {
      statements.push(sql);
      if (sql.includes("SELECT c.owner_user_id")) {
        return { rowCount: 1, rows: [{ owner_user_id: principal.userId, status: "active", role: "viewer" }] };
      }
      return { rowCount: 0, rows: [] };
    },
    release() {}
  };
  const app = createApp({
    config, pool: { connect: async () => client }, logger,
    storage: { deleteObject: async () => {} }, authenticate
  });
  const response = await request(app).delete("/api/v1/cases/6b8c18c0-7b9e-4c1b-8f14-9d67a4d8a8a1");
  assert.equal(response.status, 403);
  assert.equal(statements.some((sql) => sql.includes("INSERT INTO app.case_deletion_jobs")), false);
});

test("case deletion fails closed when private storage is unavailable", async () => {
  const app = appWith({ connect: async () => { throw new Error("Database should not be reached"); } });
  const response = await request(app).delete("/api/v1/cases/6b8c18c0-7b9e-4c1b-8f14-9d67a4d8a8a1");
  assert.equal(response.status, 503);
  assert.equal(response.body.error.code, "DOCUMENT_STORAGE_UNAVAILABLE");
});
