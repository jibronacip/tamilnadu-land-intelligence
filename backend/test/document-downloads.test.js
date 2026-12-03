import test from "node:test";
import assert from "node:assert/strict";
import pino from "pino";
import request from "supertest";
import { Readable } from "node:stream";
import { createApp } from "../src/app.js";

const caseId = "a6e8c3e1-04e6-49e0-9c4d-1d55d1a4a911";
const versionId = "b7c1e5b6-9f4e-4e3a-9b83-fc13d5f0a8c1";

function makeApp({ rows, storage }) {
  const pool = {
    async query(sql) {
      if (sql.includes("SELECT dv.private_storage_key")) {
        assert.match(sql, /malware_scan_status = 'clean'/);
        assert.match(sql, /lifecycle_status = 'available'/);
        return { rowCount: rows.length, rows };
      }
      return { rowCount: 1, rows: [] };
    }
  };
  return createApp({
    config: { corsOrigins: [] },
    pool,
    logger: pino({ level: "silent" }),
    storage,
    authenticate: (req, _res, next) => {
      req.auth = { userId: "c2b7b2a1-4f8e-4b0e-8b5e-2c5a5e2f7f10" };
      next();
    }
  });
}

test("download streams only an authorized clean document as an attachment", async () => {
  let openedKey;
  const app = makeApp({
    rows: [{ private_storage_key: "quarantine/opaque-key", original_filename: "patta-record.pdf", byte_size: 7 }],
    storage: {
      statObject: async () => ({ byteSize: 7 }),
      openReadStream: async (key) => {
        openedKey = key;
        return Readable.from([Buffer.from("private")]);
      }
    }
  });
  const response = await request(app).get(`/api/v1/cases/${caseId}/documents/${versionId}/content`);
  assert.equal(response.status, 200);
  assert.equal(response.body.toString(), "private");
  assert.equal(openedKey, "quarantine/opaque-key");
  assert.equal(response.headers["content-type"], "application/octet-stream");
  assert.match(response.headers["content-disposition"], /attachment/);
  assert.equal(response.headers["cache-control"], "private, no-store, max-age=0");
  assert.equal(response.headers["x-content-type-options"], "nosniff");
});

test("pending, rejected, missing and non-member documents are not downloadable", async () => {
  let opened = false;
  const app = makeApp({
    rows: [],
    storage: { statObject: async () => ({ byteSize: 0 }), openReadStream: async () => { opened = true; return Readable.from([]); } }
  });
  const response = await request(app).get(`/api/v1/cases/${caseId}/documents/${versionId}/content`);
  assert.equal(response.status, 404);
  assert.equal(opened, false);
});
