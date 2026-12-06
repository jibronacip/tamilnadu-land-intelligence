import test from "node:test";
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { processNextOfficialSourceExtractionJob } from "../src/workers/official-source-extraction-worker.js";

const job = {
  id: "a6e8c3e1-04e6-49e0-9c4d-1d55d1a4a911",
  source_document_id: "b7c1e5b6-9f4e-4e3a-9b83-fc13d5f0a8c1",
  source_id: "tn-land-eservices",
  source_version_id: "c8d2f6c7-0a5f-4f4b-8c94-ad24e6f1b9d2",
  private_storage_key: "sources/tn-land-eservices/00000000-0000-4000-8000-000000000002",
  detected_media_type: "application/pdf",
  byte_size: 100,
  sha256: "a".repeat(64),
  attempt_count: 0
};

const result = {
  status: "partial",
  engine: { name: "paddleocr-pp-ocrv5", version: "5.0.0" },
  configuration: { dpi: 200 },
  languages: ["ta", "en"],
  pages: [
    {
      pageNumber: 1, width: 595, height: 842, dimensionUnit: "pdf_point",
      intrinsicRotation: 0,
      derivativeStorageKey: "derivatives/source-doc/page-1-jpg",
      derivativeSha256: "b".repeat(64),
      thumbnailStorageKey: "derivatives/source-doc/page-1-thumb-jpg",
      thumbnailSha256: "c".repeat(64),
      regions: [{
        rawText: "பட்டா எண் 123",
        languageCode: "ta", confidence: 0.97,
        left: 0.1, top: 0.2, width: 0.4, height: 0.05
      }]
    },
    {
      pageNumber: 2, width: 595, height: 842, dimensionUnit: "pdf_point",
      intrinsicRotation: 0,
      derivativeStorageKey: "derivatives/source-doc/page-2-jpg",
      derivativeSha256: "d".repeat(64),
      thumbnailStorageKey: "derivatives/source-doc/page-2-thumb-jpg",
      thumbnailSha256: "e".repeat(64),
      regions: []
    }
  ]
};

function fakePool({ claimable = true, permitted = true, deletionRequested = false } = {}) {
  const statements = [];
  const client = {
    async query(sql, values = []) {
      statements.push({ sql, values });
      if (sql === "BEGIN" || sql === "COMMIT" || sql === "ROLLBACK") return { rowCount: 0, rows: [] };
      if (sql.includes("SELECT o.id, o.source_document_id")) {
        return claimable ? { rowCount: 1, rows: [job] } : { rowCount: 0, rows: [] };
      }
      if (sql.includes("RETURNING lease_token")) return { rowCount: 1, rows: [{ lease_token: "source-extract-lease" }] };
      if (sql.includes("SELECT status,lease_token")) return { rowCount: 1, rows: [{ status: "processing", lease_token: "source-extract-lease" }] };
      if (sql.includes("SELECT decision,allowed_store")) {
        return { rowCount: 1, rows: [{
          decision: permitted ? "approved" : "revoked",
          allowed_store: permitted, allowed_extract: permitted, allowed_derive: permitted,
          started: true, current: true
        }] };
      }
      if (sql.includes("SELECT 1 FROM app.official_source_deletion_jobs")) {
        return { rowCount: deletionRequested ? 1 : 0, rows: [] };
      }
      if (sql.includes("RETURNING id") && sql.includes("official_source_extraction_runs")) {
        return { rowCount: 1, rows: [{ id: "d9e3a7d8-1b60-405c-9da5-be35f702cad3" }] };
      }
      if (sql.includes("RETURNING id") && sql.includes("official_source_pages")) {
        return { rowCount: 1, rows: [{ id: "e0f4b8e9-2c71-416d-ae16-cf46a813bed4" }] };
      }
      return { rowCount: 1, rows: [] };
    },
    release() {}
  };
  return {
    pool: {
      connect: async () => client,
      async query(sql, values = []) {
        statements.push({ sql, values });
        if (sql.includes("AS referenced")) return { rowCount: 1, rows: [{ referenced: false }] };
        return { rowCount: 1, rows: [] };
      }
    },
    statements
  };
}

function fakeStorage() {
  const deleted = [];
  const uploaded = [];
  return {
    deleted, uploaded,
    storage: {
      deleteObject: async (key) => deleted.push(key),
      putStream: async (key, stream) => {
        const chunks = [];
        for await (const chunk of stream) chunks.push(Buffer.from(chunk));
        const bytes = Buffer.concat(chunks);
        uploaded.push({ key, content: bytes.toString("utf8") });
        return { byteSize: bytes.length, sha256: createHash("sha256").update(bytes).digest("hex") };
      }
    }
  };
}

test("source extraction persists run, every page and text region with exact provenance", async () => {
  const { pool, statements } = fakePool();
  const { storage, uploaded } = fakeStorage();
  let receivedJob;
  const completed = await processNextOfficialSourceExtractionJob({
    pool, storage,
    processor: { processDocument: async ({ job: value }) => { receivedJob = value; return result; } },
    logger: { info() {}, warn() {} }
  });
  assert.equal(completed, true);
  assert.equal(receivedJob.document_version_id, job.source_document_id);
  assert.equal(statements.some((entry) => entry.sql.includes("INSERT INTO app.official_source_extraction_runs")), true);
  assert.equal(uploaded.length, 1);
  assert.match(uploaded[0].key, /^sources\/tn-land-eservices\//);
  assert.match(uploaded[0].content, /பட்டா எண் 123/);
  assert.equal(statements.some((entry) => entry.sql.includes("raw_text")), false);
  assert.equal(statements.filter((entry) => entry.sql.includes("INSERT INTO app.official_source_pages")).length, 2);
  const region = statements.find((entry) => entry.sql.includes("INSERT INTO app.official_source_text_regions"));
  assert.ok(region);
  assert.equal(region.values[4], createHash("sha256").update("பட்டா எண் 123", "utf8").digest("hex"));
  assert.equal(uploaded[0].content.includes("பட்டா எண் 123"), true);
  assert.equal(statements.some((entry) => entry.sql.includes("'extraction_succeeded'")), true);
  assert.equal(statements.some((entry) => entry.sql.includes("status='completed'")), true);
});

test("extraction discards generated derivatives when permission was revoked during OCR", async () => {
  const { pool, statements } = fakePool({ permitted: false });
  const { storage, deleted, uploaded } = fakeStorage();
  await processNextOfficialSourceExtractionJob({
    pool, storage,
    processor: { processDocument: async () => result },
    logger: { info() {}, warn() {} }
  });
  assert.equal(statements.some((entry) => entry.sql.includes("INSERT INTO app.official_source_extraction_runs")), false);
  assert.equal(uploaded.length, 1);
  assert.equal(deleted.length, 5);
  assert.ok(deleted.includes(uploaded[0].key));
  assert.deepEqual(deleted.filter((key) => key.startsWith("derivatives/")), result.pages.flatMap((page) => [page.derivativeStorageKey, page.thumbnailStorageKey]));
  assert.equal(statements.some((entry) => entry.sql.includes("PERMISSION_REVOKED")), true);
});

test("extraction discards generated derivatives when deletion was requested", async () => {
  const { pool } = fakePool({ deletionRequested: true });
  const { storage, deleted } = fakeStorage();
  await processNextOfficialSourceExtractionJob({
    pool, storage,
    processor: { processDocument: async () => result },
    logger: { info() {}, warn() {} }
  });
  assert.equal(deleted.length, 5);
  assert.ok(deleted[0].startsWith("sources/tn-land-eservices/"));
  assert.deepEqual(deleted.slice(1), result.pages.flatMap((page) => [page.derivativeStorageKey, page.thumbnailStorageKey]));
});

test("invalid OCR region records a retry and removes uncommitted derivatives", async () => {
  const { pool, statements } = fakePool();
  const { storage, deleted } = fakeStorage();
  const invalid = structuredClone(result);
  invalid.pages[0].regions[0].left = -0.1;
  await processNextOfficialSourceExtractionJob({
    pool, storage,
    processor: { processDocument: async () => invalid },
    logger: { info() {}, warn() {} }
  });
  assert.equal(statements.some((entry) => entry.sql.includes("SET status='failed'")), true);
  assert.equal(statements.some((entry) => entry.sql.includes("'extraction_failed'")), true);
  assert.deepEqual(deleted, invalid.pages.flatMap((page) => [page.derivativeStorageKey, page.thumbnailStorageKey]));
});

test("extraction does not claim a job when no eligible approved source exists", async () => {
  const { pool } = fakePool({ claimable: false });
  let processed = false;
  const resultValue = await processNextOfficialSourceExtractionJob({
    pool, storage: {},
    processor: { processDocument: async () => { processed = true; return result; } },
    logger: { info() {}, warn() {} }
  });
  assert.equal(resultValue, false);
  assert.equal(processed, false);
});
