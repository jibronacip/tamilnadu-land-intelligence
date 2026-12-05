import test from "node:test";
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import os from "node:os";
import path from "node:path";
import { mkdtemp, readFile, rm } from "node:fs/promises";
import pino from "pino";
import request from "supertest";
import { createApp } from "../src/app.js";
import { createLocalPrivateStorage } from "../src/storage/local-private-storage.js";

const caseId = "a6e8c3e1-04e6-49e0-9c4d-1d55d1a4a911";
const uploadId = "f47d4c6b-2c2d-4f68-a6db-bdba9dfd83e1";
const documentId = "5bb8b21f-a9bb-4ec5-92fd-3e8d24d0b2e1";
const versionId = "b7c1e5b6-9f4e-4e3a-9b83-fc13d5f0a8c1";
const principal = { userId: "6b8c18c0-7b9e-4c1b-8f14-9d67a4d8a8a1", preferredLanguage: "en" };
const config = { corsOrigins: ["http://localhost:3000"], oidc: null };
const logger = pino({ level: "silent" });
const authenticate = (req, _res, next) => { req.auth = principal; next(); };

function makeClient(role = "owner") {
  const state = {
    role,
    session: null,
    documentId: null,
    versionId: null,
    statements: []
  };
  const client = {
    async query(sql, values = []) {
      state.statements.push({ sql, values });
      if (sql.includes("SELECT cm.role")) return { rowCount: 1, rows: [{ role: state.role }] };
      if (sql.includes("SELECT id, request_fingerprint")) {
        if (!state.session) return { rowCount: 0, rows: [] };
        return { rowCount: 1, rows: [{
          id: uploadId,
          request_fingerprint: state.session.fingerprint,
          status: state.session.status,
          document_id: state.documentId,
          document_version_id: state.versionId,
          expires_at: new Date(Date.now() + 60_000).toISOString()
        }] };
      }
      if (sql.includes("INSERT INTO app.document_upload_sessions")) {
        state.session = {
          fingerprint: values[3],
          status: "reserved",
          originalFilename: values[4],
          mediaType: values[5],
          expectedBytes: values[6],
          storageKey: values[7]
        };
        return { rowCount: 1, rows: [{ id: uploadId, status: "reserved", expiresAt: new Date(Date.now() + 60_000).toISOString() }] };
      }
      if (sql.includes("SELECT id, original_filename")) {
        return { rowCount: 1, rows: [{
          id: uploadId,
          original_filename: state.session.originalFilename,
          declared_media_type: state.session.mediaType,
          expected_byte_size: state.session.expectedBytes,
          private_storage_key: state.session.storageKey,
          status: state.session.status,
          expires_at: new Date(Date.now() + 60_000).toISOString()
        }] };
      }
      if (sql.includes("SET status = 'uploading'")) {
        state.session.status = "uploading";
        state.session.uploadStartedAt = true;
        return { rowCount: 1, rows: [] };
      }
      if (sql.includes("SELECT status FROM app.document_upload_sessions") || sql.includes("SELECT session.status")) {
        return { rowCount: 1, rows: [{ status: state.session.status }] };
      }
      if (sql.includes("INSERT INTO app.documents")) {
        state.documentId = documentId;
        return { rowCount: 1, rows: [{ id: documentId }] };
      }
      if (sql.includes("INSERT INTO app.document_versions")) {
        state.versionId = versionId;
        return { rowCount: 1, rows: [{ id: versionId }] };
      }
      if (sql.includes("UPDATE app.document_upload_sessions") && sql.includes("'received'")) {
        state.session.status = "received";
        return { rowCount: 1, rows: [] };
      }
      if (sql.includes("UPDATE app.document_upload_sessions") && sql.includes("'failed'")) {
        state.session.status = "failed";
        return { rowCount: 1, rows: [] };
      }
      return { rowCount: 1, rows: [] };
    },
    release() {}
  };
  return { state, client };
}

test("document reservation requires an owner/editor and returns an idempotent session", async () => {
  const { state, client } = makeClient("owner");
  const app = createApp({
    config, pool: { connect: async () => client, query: async () => ({ rowCount: 1, rows: [] }) },
    logger, authenticate, storage: { putStream: async () => ({ byteSize: 8 }) }
  });
  const response = await request(app)
    .post(`/api/v1/cases/${caseId}/documents`)
    .set("Idempotency-Key", "upload-test-0001")
    .send({ originalFilename: "patta.pdf", declaredMediaType: "application/pdf", expectedByteSize: 8 });
  assert.equal(response.status, 201);
  assert.equal(response.body.data.uploadId, uploadId);
  assert.equal(state.session.status, "reserved");
  const retry = await request(app)
    .post(`/api/v1/cases/${caseId}/documents`)
    .set("Idempotency-Key", "upload-test-0001")
    .send({ originalFilename: "patta.pdf", declaredMediaType: "application/pdf", expectedByteSize: 8 });
  assert.equal(retry.status, 200);
  assert.equal(retry.body.data.uploadId, uploadId);
});

test("viewer cannot reserve a document upload", async () => {
  const { client } = makeClient("viewer");
  const app = createApp({
    config, pool: { connect: async () => client }, logger, authenticate,
    storage: { putStream: async () => ({ byteSize: 8 }) }
  });
  const response = await request(app)
    .post(`/api/v1/cases/${caseId}/documents`)
    .set("Idempotency-Key", "upload-test-0002")
    .send({ originalFilename: "patta.pdf", declaredMediaType: "application/pdf", expectedByteSize: 8 });
  assert.equal(response.status, 403);
  assert.equal(response.body.error.code, "FORBIDDEN");
});

test("streamed PDF is signature-checked, hashed and kept quarantined pending scan", async () => {
  const root = await mkdtemp(path.join(os.tmpdir(), "tli-upload-"));
  try {
    const { state, client } = makeClient("owner");
    const storage = createLocalPrivateStorage({ root });
    const pool = {
      connect: async () => client,
      query: async (sql) => {
        if (sql.includes("SET status = 'failed'")) state.session.status = "failed";
        return { rowCount: 1, rows: [] };
      }
    };
    const app = createApp({ config, pool, logger, authenticate, storage });
    const bytes = Buffer.from("%PDF-1.7");
    const reservation = await request(app)
      .post(`/api/v1/cases/${caseId}/documents`)
      .set("Idempotency-Key", "upload-test-0003")
      .send({ originalFilename: "patta.pdf", declaredMediaType: "application/pdf", expectedByteSize: bytes.length });
    assert.equal(reservation.status, 201);

    const response = await request(app)
      .put(`/api/v1/cases/${caseId}/documents/${uploadId}/content`)
      .set("Content-Type", "application/octet-stream")
      .send(bytes);
    assert.equal(response.status, 202);
    assert.equal(response.body.data.status, "quarantined");
    assert.equal(response.body.data.malwareScanStatus, "pending");
    assert.equal(state.session.status, "received");
    const startUpdate = state.statements.find((entry) => entry.sql.includes("SET status = 'uploading'"));
    const receivedUpdate = state.statements.find((entry) => entry.sql.includes("'received'"));
    assert.match(startUpdate.sql, /upload_started_at = now\\(\\)/);
    assert.match(receivedUpdate.sql, /upload_started_at = NULL/);
    assert.equal(state.statements.some((entry) => entry.sql.includes("INSERT INTO app.document_processing_outbox")), true);
    const versionInsert = state.statements.find((entry) => entry.sql.includes("INSERT INTO app.document_versions"));
    assert.equal(versionInsert.values[3], bytes.length);
    assert.equal(versionInsert.values[4], createHash("sha256").update(bytes).digest("hex"));
    assert.deepEqual(await readFile(path.join(root, state.session.storageKey)), bytes);
  } finally {
    await rm(root, { recursive: true, force: true });
  }
});

test("invalid file signature is rejected and quarantine bytes are removed", async () => {
  const root = await mkdtemp(path.join(os.tmpdir(), "tli-upload-"));
  try {
    const { state, client } = makeClient("owner");
    const storage = createLocalPrivateStorage({ root });
    const pool = {
      connect: async () => client,
      query: async (sql) => {
        if (sql.includes("SET status = 'failed'")) state.session.status = "failed";
        return { rowCount: 1, rows: [] };
      }
    };
    const app = createApp({ config, pool, logger, authenticate, storage });
    const bytes = Buffer.from("NOTPDF!!");
    const reservation = await request(app)
      .post(`/api/v1/cases/${caseId}/documents`)
      .set("Idempotency-Key", "upload-test-0004")
      .send({ originalFilename: "patta.pdf", declaredMediaType: "application/pdf", expectedByteSize: bytes.length });
    assert.equal(reservation.status, 201);

    const response = await request(app)
      .put(`/api/v1/cases/${caseId}/documents/${uploadId}/content`)
      .set("Content-Type", "application/octet-stream")
      .send(bytes);
    assert.equal(response.status, 400);
    assert.equal(response.body.error.code, "FILE_SIGNATURE_MISMATCH");
    assert.equal(state.session.status, "failed");
    await assert.rejects(readFile(path.join(root, state.session.storageKey)));
  } finally {
    await rm(root, { recursive: true, force: true });
  }
});
