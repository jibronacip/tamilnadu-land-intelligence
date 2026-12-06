import test from "node:test";
import assert from "node:assert/strict";
import { createHash, randomUUID } from "node:crypto";
import { Readable } from "node:stream";
import { mkdtemp, readFile, rm } from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import pg from "pg";
import pino from "pino";
import request from "supertest";
import { createApp } from "../src/app.js";
import { createLocalPrivateStorage } from "../src/storage/local-private-storage.js";
import { processNextDocumentScanJob } from "../src/workers/document-scan-worker.js";
import { processNextDocumentOcrJob } from "../src/workers/document-ocr-worker.js";

const databaseUrl = process.env.DOCUMENT_FLOW_TEST_DATABASE_URL;
const { Pool } = pg;

test("case document upload reaches source-linked OCR and append-only review", {
  skip: !databaseUrl && "Set DOCUMENT_FLOW_TEST_DATABASE_URL to a disposable migrated test database."
}, async () => {
  const pool = new Pool({ connectionString: databaseUrl });
  const storageRoot = await mkdtemp(path.join(os.tmpdir(), "tli-document-flow-"));
  const storage = createLocalPrivateStorage({ root: storageRoot });
  const userId = randomUUID();
  const caseId = randomUUID();
  const logger = pino({ level: "silent" });
  const app = createApp({
    config: { corsOrigins: [], oidc: null },
    pool,
    logger,
    storage,
    authenticate: (req, _res, next) => {
      req.auth = { userId, preferredLanguage: "en" };
      next();
    }
  });

  try {
    await pool.query(
      `INSERT INTO app.users (id, auth_issuer, auth_subject, display_name)
       VALUES ($1, $2, $3, $4)`,
      [userId, "https://tli-test.invalid", randomUUID(), "Synthetic test user"]
    );
    await pool.query(
      "INSERT INTO app.cases (id, owner_user_id, title) VALUES ($1, $2, $3)",
      [caseId, userId, "Disposable document-flow test"]
    );
    await pool.query(
      "INSERT INTO app.case_members (case_id, user_id, role) VALUES ($1, $2, 'owner')",
      [caseId, userId]
    );

    const bytes = Buffer.from("%PDF-1.7\nSynthetic integration fixture\n");
    const reservation = await request(app)
      .post(`/api/v1/cases/${caseId}/documents`)
      .set("Idempotency-Key", "document-flow-smoke-0001")
      .send({
        originalFilename: "synthetic-patta.pdf",
        declaredMediaType: "application/pdf",
        expectedByteSize: bytes.length
      });

    assert.equal(reservation.status, 201);
    assert.equal(reservation.body.data.status, "reserved");

    const upload = await request(app)
      .put(`/api/v1/cases/${caseId}/documents/${reservation.body.data.uploadId}/content`)
      .set("Content-Type", "application/octet-stream")
      .send(bytes);

    assert.equal(upload.status, 202);
    assert.equal(upload.body.data.status, "quarantined");
    assert.equal(upload.body.data.malwareScanStatus, "pending");

    const documentVersionId = upload.body.data.documentVersionId;
    const listed = await request(app).get(`/api/v1/cases/${caseId}/documents`);
    assert.equal(listed.status, 200);
    assert.equal(listed.body.data.length, 1);
    assert.equal(listed.body.data[0].documentVersionId, documentVersionId);
    assert.equal(listed.body.data[0].ocrProcessingStatus, "pending");

    const storedRecord = await pool.query(
      "SELECT private_storage_key, sha256 FROM app.document_versions WHERE id = $1",
      [documentVersionId]
    );
    assert.equal(storedRecord.rowCount, 1);
    assert.equal(storedRecord.rows[0].sha256, createHash("sha256").update(bytes).digest("hex"));
    assert.deepEqual(await readFile(path.join(storageRoot, storedRecord.rows[0].private_storage_key)), bytes);

    const scanProcessed = await processNextDocumentScanJob({
      pool,
      storage,
      scanner: { scanStream: async (stream) => {
        let scanned = 0;
        for await (const chunk of stream) scanned += chunk.length;
        assert.equal(scanned, bytes.length);
        return { status: "clean" };
      } },
      logger
    });
    assert.equal(scanProcessed, true);

    const queued = await pool.query(
      "SELECT malware_scan_status, lifecycle_status, ocr_processing_status FROM app.document_versions WHERE id = $1",
      [documentVersionId]
    );
    assert.equal(queued.rows[0].malware_scan_status, "clean");
    assert.equal(queued.rows[0].lifecycle_status, "available");
    assert.equal(queued.rows[0].ocr_processing_status, "queued");

    const derivativeBytes = Buffer.from("synthetic-rendered-page");
    const derivativeKey = `derivatives/${randomUUID()}/page-1-jpg`;
    const derivativeBytesPage2 = Buffer.from("synthetic-rendered-page-two");
    const derivativeKeyPage2 = `derivatives/${randomUUID()}/page-2-jpg`;
    const thumbnailBytesPage1 = Buffer.from("synthetic-thumbnail-page-one");
    const thumbnailBytesPage2 = Buffer.from("synthetic-thumbnail-page-two");
    const thumbnailKeyPage1 = `derivatives/${randomUUID()}/page-1-thumb-jpg`;
    const thumbnailKeyPage2 = `derivatives/${randomUUID()}/page-2-thumb-jpg`;
    const ocrProcessed = await processNextDocumentOcrJob({
      pool,
      storage,
      processor: {
        async processDocument({ job }) {
          assert.equal(job.document_version_id, documentVersionId);
          const stored = await storage.putStream(derivativeKey, Readable.from([derivativeBytes]));
          const storedPage2 = await storage.putStream(
            derivativeKeyPage2,
            Readable.from([derivativeBytesPage2])
          );
          const storedThumbnailPage1 = await storage.putStream(
            thumbnailKeyPage1, Readable.from([thumbnailBytesPage1])
          );
          const storedThumbnailPage2 = await storage.putStream(
            thumbnailKeyPage2, Readable.from([thumbnailBytesPage2])
          );
          return {
            status: "succeeded",
            engine: { name: "synthetic-fixture", version: "1.0" },
            configuration: { fixture: true, pageDpi: 200 },
            languages: ["ta", "en"],
            pages: [
              {
                pageNumber: 1,
                width: 612,
                height: 792,
                dimensionUnit: "pdf_point",
                intrinsicRotation: 0,
                derivativeStorageKey: derivativeKey,
                derivativeSha256: stored.sha256,
                thumbnailStorageKey: thumbnailKeyPage1,
                thumbnailSha256: storedThumbnailPage1.sha256,
                regions: []
              },
              {
                pageNumber: 2,
                width: 612,
                height: 792,
                dimensionUnit: "pdf_point",
                intrinsicRotation: 90,
                derivativeStorageKey: derivativeKeyPage2,
                derivativeSha256: storedPage2.sha256,
                thumbnailStorageKey: thumbnailKeyPage2,
                thumbnailSha256: storedThumbnailPage2.sha256,
                regions: [{
                  rawText: "சர்வே எண் 142/3A",
                  languageCode: "ta",
                  confidence: 0.98,
                  left: 0.1,
                  top: 0.1,
                  width: 0.35,
                  height: 0.06
                }]
              }
            ]
          };
        }
      },
      logger
    });
    assert.equal(ocrProcessed, true);

    const extracted = await pool.query(
      "SELECT ocr_processing_status FROM app.document_versions WHERE id = $1",
      [documentVersionId]
    );
    assert.equal(extracted.rows[0].ocr_processing_status, "succeeded");

    const extractionPath =
      `/api/v1/cases/${caseId}/documents/${documentVersionId}/extractions`;
    const extraction = await request(app).get(extractionPath);
    assert.equal(extraction.status, 200);
    assert.equal(extraction.body.data.runs.length, 1);
    assert.equal(extraction.body.data.runs[0].engineName, "synthetic-fixture");
    assert.equal(extraction.body.data.pages.length, 2);
    assert.deepEqual(
      extraction.body.data.pages.map((page) => page.pageNumber),
      [1, 2]
    );
    assert.deepEqual(
      extraction.body.data.pages.map((page) => page.hasThumbnail),
      [true, true]
    );
    assert.equal(extraction.body.data.pages[0].processingStatus, "rendered");
    assert.equal(extraction.body.data.fields.length, 1);
    assert.equal(extraction.body.data.fields[0].rawText, "சர்வே எண் 142/3A");
    assert.equal(extraction.body.data.fields[0].pageNumber, 2);
    assert.equal(extraction.body.data.fields[0].languageCode, "ta");
    assert.equal(Number(extraction.body.data.fields[0].confidence), 0.98);
    assert.deepEqual(
      await readFile(path.join(storageRoot, derivativeKey)),
      derivativeBytes
    );
    const preview = await request(app)
      .get(`/api/v1/cases/${caseId}/documents/${documentVersionId}/pages/1/preview`)
      .buffer(true)
      .parse((response, callback) => {
        const chunks = [];
        response.on("data", (chunk) => chunks.push(Buffer.from(chunk)));
        response.on("end", () => callback(null, Buffer.concat(chunks)));
      });
    assert.equal(preview.status, 200);
    assert.equal(preview.headers["content-type"], "image/jpeg");
    assert.equal(preview.headers["cache-control"], "private, no-store");
    assert.deepEqual(preview.body, derivativeBytes);
    const previewPage2 = await request(app)
      .get(`/api/v1/cases/${caseId}/documents/${documentVersionId}/pages/2/preview`)
      .buffer(true)
      .parse((response, callback) => {
        const chunks = [];
        response.on("data", (chunk) => chunks.push(Buffer.from(chunk)));
        response.on("end", () => callback(null, Buffer.concat(chunks)));
      });
    assert.equal(previewPage2.status, 200);
    assert.deepEqual(previewPage2.body, derivativeBytesPage2);
    const thumbnail = await request(app)
      .get(`/api/v1/cases/${caseId}/documents/${documentVersionId}/pages/1/thumbnail`)
      .buffer(true)
      .parse((response, callback) => {
        const chunks = [];
        response.on("data", (chunk) => chunks.push(Buffer.from(chunk)));
        response.on("end", () => callback(null, Buffer.concat(chunks)));
      });
    assert.equal(thumbnail.status, 200);
    assert.equal(thumbnail.headers["content-type"], "image/jpeg");
    assert.equal(thumbnail.headers["cache-control"], "private, no-store");
    assert.deepEqual(thumbnail.body, thumbnailBytesPage1);
    const inaccessiblePreview = await request(app)
      .get(`/api/v1/cases/${randomUUID()}/documents/${documentVersionId}/pages/1/preview`);
    assert.equal(inaccessiblePreview.status, 404);

    const fieldId = extraction.body.data.fields[0].id;
    const runId = extraction.body.data.runs[0].id;
    const review = await request(app)
      .post(`${extractionPath}/${runId}/fields/${fieldId}/reviews`)
      .send({
        action: "corrected",
        submittedValue: { value: "142/3A" },
        reason: "Confirmed against the synthetic source-page fixture."
      });

    assert.equal(review.status, 201);
    assert.equal(review.body.data.action, "corrected");
    assert.deepEqual(review.body.data.submittedValue, { value: "142/3A" });

    const reviewed = await request(app).get(extractionPath);
    assert.equal(reviewed.status, 200);
    assert.equal(reviewed.body.data.fields[0].rawText, "சர்வே எண் 142/3A");
    assert.equal(reviewed.body.data.fields[0].reviewEvents.length, 1);
    assert.equal(reviewed.body.data.fields[0].reviewEvents[0].action, "corrected");

    const unchanged = await pool.query(
      "SELECT raw_text FROM app.field_extractions WHERE id = $1",
      [fieldId]
    );
    assert.equal(unchanged.rows[0].raw_text, "சர்வே எண் 142/3A");

    const deletion = await request(app)
      .post(`/api/v1/cases/${caseId}/documents/${documentVersionId}/deletion-requests`);
    assert.equal(deletion.status, 202);
    const deletionAssets = await pool.query(
      "SELECT derivative_storage_keys FROM app.document_deletion_jobs WHERE document_version_id = $1",
      [documentVersionId]
    );
    assert.deepEqual(
      deletionAssets.rows[0].derivative_storage_keys.sort(),
      [
        derivativeKey,
        derivativeKeyPage2,
        thumbnailKeyPage1,
        thumbnailKeyPage2
      ].sort()
    );
  } finally {
    await pool.query("DELETE FROM app.cases WHERE id = $1", [caseId]).catch(() => {});
    await pool.query("DELETE FROM app.users WHERE id = $1", [userId]).catch(() => {});
    await pool.end();
    await rm(storageRoot, { recursive: true, force: true });
  }
});
