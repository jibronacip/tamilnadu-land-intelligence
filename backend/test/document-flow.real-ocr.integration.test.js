import test from "node:test";
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { mkdtemp, readFile, rm } from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import pg from "pg";
import pino from "pino";
import request from "supertest";
import { createApp } from "../src/app.js";
import { createLocalPrivateStorage } from "../src/storage/local-private-storage.js";
import { createPaddleOcrProcessor } from "../src/ocr/paddleocr-processor.js";
import { processNextDocumentScanJob } from "../src/workers/document-scan-worker.js";
import { processNextDocumentOcrJob } from "../src/workers/document-ocr-worker.js";

const databaseUrl = process.env.DOCUMENT_FLOW_REAL_OCR_TEST_DATABASE_URL;
const enabled = process.env.DOCUMENT_FLOW_REAL_OCR_TEST === "1";
const { Pool } = pg;
const here = path.dirname(fileURLToPath(import.meta.url));

test("real PaddleOCR Tamil-English inference persists source-linked fields for human review", {
  skip: !enabled || !databaseUrl
    ? "Set DOCUMENT_FLOW_REAL_OCR_TEST=1 and DOCUMENT_FLOW_REAL_OCR_TEST_DATABASE_URL to a separate disposable migrated database."
    : false
}, async () => {
  const toolsRoot = path.join(os.homedir(), ".local/share/tli-tools/tamilnadu-land-intelligence");
  const pythonExecutable = process.env.OCR_PYTHON_EXECUTABLE ??
    path.join(toolsRoot, "ocr-venv/bin/python");
  const modelCacheRoot = process.env.OCR_MODEL_CACHE_DIR ??
    path.join(toolsRoot, "ocr-model-cache");
  const pool = new Pool({ connectionString: databaseUrl });
  const storageRoot = await mkdtemp(path.join(os.tmpdir(), "tli-real-ocr-flow-"));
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
  const processor = createPaddleOcrProcessor({
    pythonExecutable,
    scriptPath: path.resolve(here, "../ocr_worker/process_document.py"),
    modelCacheRoot,
    timeoutMs: 300_000,
    cpuThreads: 4
  });

  try {
    await pool.query(
      `INSERT INTO app.users (id, auth_issuer, auth_subject, display_name)
       VALUES ($1, $2, $3, $4)`,
      [userId, "https://tli-real-ocr.invalid", randomUUID(), "Synthetic OCR test user"]
    );
    await pool.query(
      "INSERT INTO app.cases (id, owner_user_id, title) VALUES ($1, $2, $3)",
      [caseId, userId, "Real OCR synthetic fixture"]
    );
    await pool.query(
      "INSERT INTO app.case_members (case_id, user_id, role) VALUES ($1, $2, 'owner')",
      [caseId, userId]
    );

    const fixtureDirectory = path.join(here, "fixtures/documents");
    const gold = JSON.parse(await readFile(
      path.join(fixtureDirectory, "synthetic-tamil-record.gold.json"),
      "utf8"
    ));
    assert.equal(gold.schemaVersion, 1);
    const bytes = await readFile(path.join(fixtureDirectory, gold.source));
    const reservation = await request(app)
      .post(`/api/v1/cases/${caseId}/documents`)
      .set("Idempotency-Key", "real-ocr-synthetic-fixture-0001")
      .send({
        originalFilename: "synthetic-tamil-record.png",
        declaredMediaType: "image/png",
        expectedByteSize: bytes.length
      });
    assert.equal(reservation.status, 201);

    const upload = await request(app)
      .put(`/api/v1/cases/${caseId}/documents/${reservation.body.data.uploadId}/content`)
      .set("Content-Type", "application/octet-stream")
      .send(bytes);
    assert.equal(upload.status, 202);
    const documentVersionId = upload.body.data.documentVersionId;

    const scanProcessed = await processNextDocumentScanJob({
      pool,
      storage,
      scanner: { scanStream: async (stream) => {
        let total = 0;
        for await (const chunk of stream) total += chunk.length;
        assert.equal(total, bytes.length);
        return { status: "clean" };
      } },
      logger
    });
    assert.equal(scanProcessed, true);

    const ocrProcessed = await processNextDocumentOcrJob({
      pool, storage, processor, logger
    });
    assert.equal(ocrProcessed, true);

    const status = await pool.query(
      "SELECT ocr_processing_status FROM app.document_versions WHERE id = $1",
      [documentVersionId]
    );
    assert.equal(status.rows[0].ocr_processing_status, "succeeded");
    const thumbnail = await pool.query(
      `SELECT thumbnail_storage_key, thumbnail_sha256
       FROM app.document_pages WHERE document_version_id = $1`,
      [documentVersionId]
    );
    assert.equal(thumbnail.rowCount, 1);
    assert.ok(thumbnail.rows[0].thumbnail_storage_key.startsWith("derivatives/"));
    assert.match(thumbnail.rows[0].thumbnail_sha256.trim(), /^[a-f0-9]{64}$/);
    const thumbnailBytes = await readFile(
      path.join(storageRoot, thumbnail.rows[0].thumbnail_storage_key)
    );
    assert.ok(thumbnailBytes.length > 0 && thumbnailBytes.length <= 1024 * 1024);

    const extractionPath =
      `/api/v1/cases/${caseId}/documents/${documentVersionId}/extractions`;
    const extraction = await request(app).get(extractionPath);
    assert.equal(extraction.status, 200);
    const texts = extraction.body.data.fields.map((field) => field.rawText);
    for (const expectedRegion of gold.expectedRegions) {
      assert.ok(
        texts.some((text) => text.includes(expectedRegion)),
        `OCR output did not contain the gold fixture region: ${expectedRegion}`
      );
    }
    assert.ok(extraction.body.data.fields.some((field) => field.languageCode === "ta"));
    assert.ok(extraction.body.data.fields.some((field) => field.languageCode === "en"));
    assert.ok(extraction.body.data.fields.every((field) => Number(field.confidence) >= 0 && Number(field.confidence) <= 1));

    const englishField = extraction.body.data.fields.find((field) =>
      field.rawText.includes("Survey No")
    );
    assert.ok(englishField);
    const runId = extraction.body.data.runs[0].id;
    const review = await request(app)
      .post(`${extractionPath}/${runId}/fields/${englishField.id}/reviews`)
      .send({
        action: "corrected",
        submittedValue: { value: "142/3A" },
        reason: "Verified against the synthetic source image."
      });
    assert.equal(review.status, 201);

    const reviewed = await request(app).get(extractionPath);
    const reviewedField = reviewed.body.data.fields.find((field) => field.id === englishField.id);
    assert.ok(reviewedField.reviewEvents.some((event) => event.action === "corrected"));
    assert.equal(reviewedField.rawText, englishField.rawText);
  } finally {
    await pool.query("DELETE FROM app.cases WHERE id = $1", [caseId]).catch(() => {});
    await pool.query("DELETE FROM app.users WHERE id = $1", [userId]).catch(() => {});
    await pool.end();
    await rm(storageRoot, { recursive: true, force: true });
  }
});
