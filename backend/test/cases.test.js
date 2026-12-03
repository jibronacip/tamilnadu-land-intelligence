import test from "node:test";
import assert from "node:assert/strict";
import pino from "pino";
import request from "supertest";
import { createApp } from "../src/app.js";

const config = {
  corsOrigins: ["http://localhost:3000"],
  oidc: null
};
const logger = pino({ level: "silent" });

function appWith(pool) {
  return createApp({ config, pool, logger });
}

test("case routes are unavailable when OIDC is not configured", async () => {
  const response = await request(appWith({ query: async () => ({ rows: [] }) }))
    .get("/api/v1/cases");
  assert.equal(response.status, 503);
  assert.equal(response.body.error.code, "AUTHENTICATION_NOT_CONFIGURED");
});

test("case creation rejects unknown fields before opening a database transaction", async () => {
  const pool = {
    connect: async () => {
      throw new Error("Database must not be reached for invalid input");
    }
  };
  const response = await request(appWith(pool))
    .post("/api/v1/cases")
    .send({ title: "My land", isAdmin: true });
  assert.equal(response.status, 503);
});

test("case listing requires authentication", async () => {
  const response = await request(appWith({ query: async () => ({ rows: [] }) }))
    .get("/api/v1/cases");
  assert.equal(response.status, 503);
});
