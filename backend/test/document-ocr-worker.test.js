import test from "node:test";
import assert from "node:assert/strict";
import { processNextDocumentOcrJob } from "../src/workers/document-ocr-worker.js";

const job = {
  id: "e51c4c4d-8d0a-4f90-8ad7-8e5e3a6a4a11",
  case_id: "a6e8c3e1-04e6-49e0-9c4d-1d55d1a4a911",
  document_version_id: "b7c1e5b6-9f4e-4e3a-9b83-fc13d5f0a8c1",
  private_storage_key: "quarantine/test-file",
  detected_media_type: "application/pdf",
  byte_size: 512,
  sha256: "a".repeat(64),
  attempt_count: 0
};

function fakePool({ hasJob = true } = {}) {
  const statements = [];
  const client = {
    async query(sql, values = []) {
      statements.push({ sql, values });
      if (sql.includes("SELECT outbox.id")) {
        return hasJob ? { rowCount: 1, rows: [job] } : { rowCount: 0, rows: [] };
      }
      if (sql.includes("RETURNING lease_token")) {
        return { rowCount: 1, rows: [{ lease_token: "ocr-lease-1" }] };
      }
      if (sql.includes("SELECT status, lease_token FROM app.document_processing_outbox")) {
        return { rowCount: 1, rows: [{ status: "processing", lease_token: "ocr-lease-1" }] };
      }
      if (sql.includes("INSERT INTO app.extraction_runs")) {
        return { rowCount: 1, rows: [{ id: "run-1" }] };
      }
      if (sql.includes("INSERT INTO app.document_pages")) {
        return { rowCount: 1, rows: [{ id: "page-1" }] };
      }
      return { rowCount: 1, rows: [] };
    },
    release() {}
  };
  return { pool: { connect: async () => client }, statements };
}

const validResult = {
  status: "succeeded",
  engine: { name: "paddleocr", version: "3.7.0" },
  configuration: { pipeline: "PP-OCRv5", dpi: 200 },
  languages: ["ta", "en"],
  pages: [{
    pageNumber: 1,
    width: 612,
    height: 792,
    dimensionUnit: "pdf_point",
    intrinsicRotation: 0,
    derivativeStorageKey: "derivatives/test-page-1",
    derivativeSha256: "b".repeat(64),
    thumbnailStorageKey: "derivatives/test-page-1-thumb",
    thumbnailSha256: "c".repeat(64),
    regions: [{
      rawText: "சர்வே எண் 142/3A",
      languageCode: "ta",
      confidence: 0.94,
      left: 0.1,
      top: 0.2,
      width: 0.3,
      height: 0.05
    }]
  }]
};

test("OCR worker persists source-linked page regions and completes its outbox job", async () => {
  const { pool, statements } = fakePool();
  let receivedJob;
  const processed = await processNextDocumentOcrJob({
    pool,
    storage: {},
    processor: {
      processDocument: async ({ job: claimed }) => {
        receivedJob = claimed;
        return validResult;
      }
    },
    logger: { info() {}, warn() {} }
  });

  assert.equal(processed, true);
  assert.equal(receivedJob.document_version_id, job.document_version_id);
  const claim = statements.find((entry) => entry.sql.includes("SELECT outbox.id"));
  assert.match(claim.sql, /malware_scan_status = 'clean'/);
  assert.match(claim.sql, /lifecycle_status = 'available'/);
  assert.equal(statements.some((entry) => entry.sql.includes("INSERT INTO app.extraction_runs")), true);
  const page = statements.find((entry) => entry.sql.includes("INSERT INTO app.document_pages"));
  assert.ok(page);
  assert.equal(page.values[1], 1);
  assert.equal(page.values[6], "derivatives/test-page-1");
  const field = statements.find((entry) => entry.sql.includes("INSERT INTO app.field_extractions"));
  assert.ok(field);
  assert.equal(field.values[2], "சர்வே எண் 142/3A");
  assert.equal(field.values[3], "ta");
  assert.match(field.sql, /normalized-top-left-unrotated-v1/);
  assert.equal(statements.some((entry) => entry.sql.includes("ocr_processing_status = $1") && entry.values[0] === "succeeded"), true);
  assert.equal(statements.some((entry) => entry.sql.includes("SET status = 'completed'")), true);
});

test("OCR worker refuses to claim a document that has no queued work", async () => {
  const { pool, statements } = fakePool({ hasJob: false });
  const processed = await processNextDocumentOcrJob({
    pool,
    storage: {},
    processor: {},
    logger: { info() {}, warn() {} }
  });
  assert.equal(processed, false);
  assert.equal(statements.some((entry) => entry.sql.includes("INSERT INTO app.extraction_runs")), false);
});

test("OCR worker rejects out-of-page coordinates and schedules a bounded retry", async () => {
  const { pool, statements } = fakePool();
  const invalid = structuredClone(validResult);
  invalid.pages[0].regions[0].left = 0.9;
  invalid.pages[0].regions[0].width = 0.5;

  const processed = await processNextDocumentOcrJob({
    pool,
    storage: {},
    processor: { processDocument: async () => invalid },
    logger: { info() {}, warn() {} }
  });

  assert.equal(processed, true);
  const failure = statements.find((entry) => entry.sql.includes("SET ocr_processing_status = $1"));
  assert.equal(failure.values[0], "queued");
  assert.equal(failure.values[1], "OCR_INVALID_REGION");
  assert.equal(statements.some((entry) => entry.sql.includes("INSERT INTO app.extraction_runs")), false);
  assert.equal(statements.some((entry) => entry.sql.includes("SET status = 'failed'") && entry.values[1] === "OCR_INVALID_REGION"), true);
});
