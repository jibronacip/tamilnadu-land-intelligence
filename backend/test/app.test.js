import test from "node:test";
import assert from "node:assert/strict";
import pino from "pino";
import request from "supertest";
import { createApp } from "../src/app.js";

const config = {
  corsOrigins: ["http://localhost:3000"]
};

function makeApp(query = async () => ({ rows: [{ "?column?": 1 }] })) {
  const pool = { query };
  const logger = pino({ level: "silent" });
  return createApp({ config, pool, logger });
}

test("liveness endpoint responds without checking dependencies", async () => {
  const app = makeApp(async () => {
    throw new Error("Database must not be called for liveness");
  });

  const response = await request(app).get("/health/live");
  assert.equal(response.status, 200);
  assert.deepEqual(response.body, { status: "alive" });
});

test("readiness endpoint reports database availability", async () => {
  const response = await request(makeApp()).get("/health/ready");
  assert.equal(response.status, 200);
  assert.equal(response.body.status, "ready");
});

test("readiness endpoint returns 503 when database is unavailable", async () => {
  const app = makeApp(async () => {
    throw new Error("database unavailable");
  });

  const response = await request(app).get("/health/ready");
  assert.equal(response.status, 503);
  assert.equal(response.body.status, "not_ready");
});

test("API root identifies the versioned foundation", async () => {
  const response = await request(makeApp()).get("/api/v1");
  assert.equal(response.status, 200);
  assert.equal(response.body.version, "v1");
});

test("unknown routes return a stable not-found response", async () => {
  const response = await request(makeApp()).get("/does-not-exist");
  assert.equal(response.status, 404);
  assert.equal(response.body.error.code, "NOT_FOUND");
});

test("configured browser origin receives CORS permission", async () => {
  const response = await request(makeApp())
    .get("/api/v1")
    .set("Origin", "http://localhost:3000");
  assert.equal(response.headers["access-control-allow-origin"], "http://localhost:3000");
});

test("unconfigured browser origin does not receive CORS permission", async () => {
  const response = await request(makeApp())
    .get("/api/v1")
    .set("Origin", "https://untrusted.example");
  assert.equal(response.headers["access-control-allow-origin"], undefined);
});
