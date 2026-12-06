import test from "node:test";
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { Readable } from "node:stream";
import { readOfficialSourceEvidencePage } from "../src/official-sources/retrieval.js";

const sourceDocumentId = "b7c1e5b6-9f4e-4e3a-9b83-fc13d5f0a8c1";
const sourceVersionId = "c8d2f6c7-0a5f-4f4b-8c94-ad24e6f1b9d2";
const pageId = "d9e3a7d8-1b60-405c-9da5-be35f702cad3";
const regionId = "e0f4b8e9-2c71-416d-ae16-cf46a813bed4";
const text = "பட்டா எண் 123";
const textSha256 = createHash("sha256").update(text, "utf8").digest("hex");

const metadata = {
  sourceId: "tn-land-eservices",
  canonicalUrl: "https://eservices.tn.gov.in/eservicesnew/",
  sourceVersionId,
  sourceVersionNumber: 1,
  titleEn: "Tamil Nadu land e-Services",
  titleTa: "தமிழ்நாடு நிலம் மின் சேவைகள்",
  authorityEn: "Government of Tamil Nadu",
  authorityTa: "தமிழ்நாடு அரசு",
  publicationDate: null,
  checkedAt: "2026-12-06",
  sourceDocumentId,
  documentTitle: "Synthetic test source",
  sourceDocumentUrl: "https://eservices.tn.gov.in/test.pdf",
  documentSha256: "a".repeat(64),
  extractionRunId: "f1a4c8d2-3e75-4a69-8f10-2b5c7d9e0a13",
  textPayloadStorageKey: "sources/tn-land-eservices/00000000-0000-4000-8000-000000000001",
  textPayloadSha256: "",
  textPayloadByteSize: 0,
  engineName: "paddleocr-pp-ocrv5",
  engineVersion: "5.0.0",
  languages: ["ta", "en"],
  extractionStatus: "partial",
  pageCount: 2,
  regionCount: 1,
  pageId,
  pageNumber: 1,
  sourceWidth: 595,
  sourceHeight: 842,
  dimensionUnit: "pdf_point",
  intrinsicRotation: 0
};

function fixture({ purpose = "human_review", badPayloadHash = false, assistantAllowed = true, commercialAllowed = true, pageNumber = 1 } = {}) {
  const payload = {
    sourceDocumentId,
    sourceVersionId,
    documentSha256: metadata.documentSha256,
    engine: { name: metadata.engineName, version: metadata.engineVersion },
    languages: ["ta", "en"],
    pages: [
      { pageNumber: 1, regions: [{ regionIndex: 0, rawText: text, textSha256 }] },
      { pageNumber: 2, regions: [] }
    ]
  };
  const bytes = Buffer.from(JSON.stringify(payload));
  const storedMetadata = {
    ...metadata,
    pageNumber,
    textPayloadSha256: badPayloadHash ? "0".repeat(64) : createHash("sha256").update(bytes).digest("hex"),
    textPayloadByteSize: bytes.length
  };
  let opened = 0;
  const statements = [];
  const pool = {
    async query(sql, values = []) {
      statements.push(sql);
      if (["BEGIN", "COMMIT", "ROLLBACK"].includes(sql)) return { rowCount: 0, rows: [] };
      if (sql.includes("FROM app.official_source_documents document")) {
        if (purpose === "assistant" && (!assistantAllowed || !commercialAllowed)) return { rowCount: 0, rows: [] };
        return { rowCount: 1, rows: [storedMetadata] };
      }
      if (sql.includes("FROM app.official_source_text_regions")) {
        if (pageNumber === 2) return { rowCount: 0, rows: [] };
        return {
          rowCount: 1,
          rows: [{
            id: regionId, regionIndex: 0, textSha256,
            languageCode: "ta", confidence: 0.97,
            left: 0.1, top: 0.2, width: 0.4, height: 0.05,
            coordinateFrameVersion: "normalized-top-left-unrotated-v1"
          }]
        };
      }
      throw new Error("Unexpected query: " + sql);
    },
    async connect() {
      return { query: (sql, values) => pool.query(sql, values), release() {} };
    }
  };
  const storage = {
    async openReadStream(key) {
      opened += 1;
      assert.equal(statements.some((sql) => sql.includes("FOR SHARE OF source,version")), true);
      assert.equal(key, storedMetadata.textPayloadStorageKey);
      return Readable.from([bytes]);
    }
  };
  return { pool, storage, opened: () => opened, payload, storedMetadata, statements };
}

test("retrieval returns checksum-verified text with an exact source/page/region citation", async () => {
  const value = fixture();
  const result = await readOfficialSourceEvidencePage({
    pool: value.pool, storage: value.storage, sourceDocumentId, pageNumber: 1
  });
  assert.equal(result.source.id, "tn-land-eservices");
  assert.equal(result.source.versionNumber, 1);
  assert.equal(result.document.sha256, metadata.documentSha256);
  assert.equal(result.page.number, 1);
  assert.equal(result.regions.length, 1);
  assert.equal(result.regions[0].text, text);
  assert.equal(result.regions[0].textSha256, textSha256);
  assert.equal(value.statements.at(-1), "COMMIT");
  assert.deepEqual(result.regions[0].citation, {
    sourceId: "tn-land-eservices",
    sourceVersionId,
    sourceVersionNumber: 1,
    sourceDocumentId,
    documentSha256: metadata.documentSha256,
    extractionRunId: metadata.extractionRunId,
    pageId,
    pageNumber: 1,
    regionId
  });
});

test("retrieval refuses an assistant purpose without automated-access permission", async () => {
  const value = fixture({ purpose: "assistant", assistantAllowed: false });
  await assert.rejects(
    readOfficialSourceEvidencePage({
      pool: value.pool, storage: value.storage, sourceDocumentId, pageNumber: 1, purpose: "assistant"
    }),
    (error) => error.code === "SOURCE_EVIDENCE_NOT_AVAILABLE"
  );
  assert.equal(value.opened(), 0);
  assert.match(value.statements.find((sql) => sql.includes("FROM app.official_source_documents document")), /ORDER BY event\.created_at DESC,event\.id DESC LIMIT 1\)='scan_clean'/);
});

test("retrieval refuses a text payload checksum mismatch", async () => {
  const value = fixture({ badPayloadHash: true });
  await assert.rejects(
    readOfficialSourceEvidencePage({
      pool: value.pool, storage: value.storage, sourceDocumentId, pageNumber: 1
    }),
    (error) => error.code === "SOURCE_TEXT_PAYLOAD_INTEGRITY_MISMATCH"
  );
});

test("retrieval refuses a region whose content does not match its immutable checksum", async () => {
  const value = fixture();
  const originalQuery = value.pool.query;
  value.pool.query = async (sql, values) => {
    if (sql.includes("FROM app.official_source_text_regions")) {
      return { rowCount: 1, rows: [{ id: regionId, regionIndex: 0, textSha256: "0".repeat(64), languageCode: "ta", confidence: 0.97, left: 0.1, top: 0.2, width: 0.4, height: 0.05, coordinateFrameVersion: "normalized-top-left-unrotated-v1" }] };
    }
    return originalQuery(sql, values);
  };
  await assert.rejects(
    readOfficialSourceEvidencePage({
      pool: value.pool, storage: value.storage, sourceDocumentId, pageNumber: 1
    }),
    (error) => error.code === "SOURCE_TEXT_REGION_INTEGRITY_MISMATCH"
  );
});

test("retrieval preserves an empty OCR page without inventing text", async () => {
  const value = fixture({ pageNumber: 2 });
  const result = await readOfficialSourceEvidencePage({
    pool: value.pool, storage: value.storage, sourceDocumentId, pageNumber: 2
  });
  assert.equal(result.page.number, 2);
  assert.deepEqual(result.regions, []);
});


test("retrieval refuses assistant use without explicit commercial-use permission", async () => {
  const value = fixture({ purpose: "assistant", commercialAllowed: false });
  await assert.rejects(
    readOfficialSourceEvidencePage({
      pool: value.pool, storage: value.storage, sourceDocumentId, pageNumber: 1, purpose: "assistant"
    }),
    (error) => error.code === "SOURCE_EVIDENCE_NOT_AVAILABLE"
  );
  assert.equal(value.opened(), 0);
});

test("global evidence search bounds candidate pages and requires every assistant permission scope", async () => {
  const { searchOfficialSourceEvidence } = await import("../src/official-sources/retrieval.js");
  let sqlSeen = "";
  let valuesSeen;
  const result = await searchOfficialSourceEvidence({
    pool: {
      query: async (sql, values) => {
        sqlSeen = sql;
        valuesSeen = values;
        return { rowCount: 0, rows: [] };
      }
    },
    storage: {},
    query: "பட்டா",
    limit: 5,
    maxPages: 12
  });
  assert.deepEqual(valuesSeen, [13]);
  assert.match(sqlSeen, /permission\.allowed_store = TRUE/);
  assert.match(sqlSeen, /permission\.allowed_extract = TRUE/);
  assert.match(sqlSeen, /permission\.allowed_display = TRUE/);
  assert.match(sqlSeen, /permission\.automated_access = TRUE/);
  assert.match(sqlSeen, /permission\.commercial_use = TRUE/);
  assert.match(sqlSeen, /event\.event_code IN \('scan_clean', 'scan_rejected', 'scan_error'\)/);
  assert.match(sqlSeen, /ORDER BY event\.created_at DESC, event\.id DESC/);
  assert.match(sqlSeen, /= 'scan_clean'/);
  assert.match(sqlSeen, /official_source_deletion_jobs/);
  assert.match(sqlSeen, /LIMIT \$1/);
  assert.deepEqual(result.matches, []);
  assert.equal(result.generatedAnswer, false);
  assert.equal(result.searchScope, "approved_corpus_bounded_scan");
  assert.deepEqual(result.coverage, {
    candidatePages: 0, pagesExamined: 0, maxPages: 12, truncated: false
  });
});

test("global evidence search rejects unbounded or empty requests before querying", async () => {
  const { searchOfficialSourceEvidence } = await import("../src/official-sources/retrieval.js");
  const pool = { query: async () => { throw new Error("database must not be queried"); } };
  await assert.rejects(
    searchOfficialSourceEvidence({ pool, storage: {}, query: " ", maxPages: 20 }),
    (error) => error.code === "INVALID_SOURCE_EVIDENCE_SEARCH"
  );
  await assert.rejects(
    searchOfficialSourceEvidence({ pool, storage: {}, query: "patta", maxPages: 26 }),
    (error) => error.code === "INVALID_SOURCE_EVIDENCE_SEARCH"
  );
});

test("global evidence search returns only verified text with exact citations", async () => {
  const { searchOfficialSourceEvidence } = await import("../src/official-sources/retrieval.js");
  const value = fixture();
  const originalQuery = value.pool.query.bind(value.pool);
  value.pool.query = async (sql, values) => {
    if (sql.includes('SELECT document.id AS "sourceDocumentId"')) {
      assert.deepEqual(values, [6]);
      return { rowCount: 1, rows: [{ sourceDocumentId, pageNumber: 1 }] };
    }
    return originalQuery(sql, values);
  };
  const result = await searchOfficialSourceEvidence({
    pool: value.pool, storage: value.storage, query: "பட்டா", limit: 5, maxPages: 5
  });
  assert.equal(result.matches.length, 1);
  assert.equal(result.matches[0].text, text);
  assert.equal(result.matches[0].citation.sourceDocumentId, sourceDocumentId);
  assert.equal(result.matches[0].citation.pageNumber, 1);
  assert.equal(result.matches[0].citation.regionId, regionId);
  assert.equal(result.pagesExamined, undefined);
  assert.deepEqual(result.coverage, {
    candidatePages: 1, pagesExamined: 1, maxPages: 5, truncated: false
  });
  assert.equal(result.generatedAnswer, false);
});
