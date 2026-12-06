import test from "node:test";
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { Readable } from "node:stream";
import pino from "pino";
import request from "supertest";
import { createApp } from "../src/app.js";

const config = { corsOrigins: ["http://localhost:3000"], oidc: null };
const logger = pino({ level: "silent" });

function appWith(pool, storage = null) {
  return createApp({
    config,
    pool,
    logger,
    storage,
    authenticate: (_request, _response, next) => next()
  });
}

const currentSource = {
  id: "esevai-service-list",
  canonicalUrl: "https://tnesevai.tn.gov.in/citizen/EsevaiServiceList.html",
  versionNumber: 1,
  sourceType: "service_catalogue",
  category: "citizen_services",
  authorityEn: "Tamil Nadu e-Governance Agency",
  authorityTa: "தமிழ்நாடு மின் ஆளுமை முகமை",
  titleEn: "e-Sevai land service catalogue",
  titleTa: "இ-சேவை நிலச் சேவை பட்டியல்",
  summaryEn: "Lists REV-501, REV-502, REV-503, REV-702 and REV-703.",
  summaryTa: "நிலச் சேவைகளை பட்டியலிடுகிறது.",
  cautionEn: "Recheck the live service before applying.",
  cautionTa: "விண்ணப்பிக்கும் முன் நேரடி சேவையைச் சரிபார்க்கவும்.",
  jurisdiction: "Tamil Nadu, India",
  publicationDate: null,
  checkedAt: "2026-12-06",
  searchTerms: ["rev-501", "rev-502"],
  contentStatus: "metadata_only",
  contentSha256: null,
  versionCreatedAt: "2026-12-06T00:00:00.000Z"
};

test("public source directory returns the latest active source versions", async () => {
  let queryText = "";
  const pool = {
    query: async (sql, values) => {
      queryText = sql;
      assert.deepEqual(values, [50, 0]);
      return { rowCount: 1, rows: [{ ...currentSource, totalCount: 1 }] };
    }
  };
  const response = await request(appWith(pool)).get("/api/v1/sources");
  assert.equal(response.status, 200);
  assert.equal(response.body.data[0].id, "esevai-service-list");
  assert.equal(response.body.data[0].versionNumber, 1);
  assert.equal(response.body.data[0].contentStatus, "metadata_only");
  assert.equal(response.body.page.total, 1);
  assert.match(queryText, /ORDER BY version\.version_number DESC/);
});

test("source directory supports bounded bilingual text search and category filters", async () => {
  let valuesSeen;
  const pool = {
    query: async (_sql, values) => {
      valuesSeen = values;
      return { rowCount: 1, rows: [{ ...currentSource, totalCount: 1 }] };
    }
  };
  const response = await request(appWith(pool))
    .get("/api/v1/sources?q=REV-501&category=citizen_services&limit=10&offset=5");
  assert.equal(response.status, 200);
  assert.deepEqual(valuesSeen, ["citizen_services", "rev-501", 10, 5]);
});

test("source directory rejects unsupported filters and oversized queries", async () => {
  const pool = { query: async () => { throw new Error("database must not be queried"); } };
  const invalidCategory = await request(appWith(pool))
    .get("/api/v1/sources?category=unknown");
  assert.equal(invalidCategory.status, 400);
  assert.equal(invalidCategory.body.error.code, "VALIDATION_ERROR");

  const oversizedQuery = await request(appWith(pool))
    .get(`/api/v1/sources?q=${"x".repeat(121)}`);
  assert.equal(oversizedQuery.status, 400);
});

test("source pagination preserves the filtered total when the requested page is empty", async () => {
  const pool = {
    query: async () => ({
      rowCount: 1,
      rows: [{ id: null, totalCount: 6 }]
    })
  };
  const response = await request(appWith(pool))
    .get("/api/v1/sources?limit=10&offset=100");
  assert.equal(response.status, 200);
  assert.deepEqual(response.body.data, []);
  assert.equal(response.body.page.total, 6);
});

test("global evidence search rejects invalid or unbounded requests", async () => {
  const pool = { query: async () => { throw new Error("database must not be queried"); } };
  const response = await request(appWith(pool, {}))
    .post("/api/v1/sources/evidence/search-all")
    .send({ q: "land", maxPages: 26 });
  assert.equal(response.status, 400);
  assert.equal(response.body.error.code, "VALIDATION_ERROR");
});

test("global evidence search returns a bounded empty result when no source is approved", async () => {
  let querySeen = "";
  let valuesSeen;
  const pool = {
    query: async (sql, values) => {
      querySeen = sql;
      valuesSeen = values;
      return { rowCount: 0, rows: [] };
    }
  };
  const response = await request(appWith(pool, {}))
    .post("/api/v1/sources/evidence/search-all")
    .send({ q: "பட்டா", limit: 8, maxPages: 15 });
  assert.equal(response.status, 200);
  assert.deepEqual(response.body.data.matches, []);
  assert.equal(response.body.data.generatedAnswer, false);
  assert.equal(response.body.data.searchScope, "approved_corpus_bounded_scan");
  assert.deepEqual(response.body.data.coverage, {
    candidatePages: 0, pagesExamined: 0, maxPages: 15, truncated: false
  });
  assert.deepEqual(valuesSeen, [16]);
  assert.match(querySeen, /permission\.automated_access = TRUE/);
});

test("global evidence search requires authentication", async () => {
  const app = createApp({
    config, pool: { query: async () => { throw new Error("database must not be queried"); } },
    logger, storage: {},
    authenticate: (_request, response) => response.status(401).json({ error: { code: "UNAUTHENTICATED" } })
  });
  const response = await request(app)
    .post("/api/v1/sources/evidence/search-all")
    .send({ q: "patta" });
  assert.equal(response.status, 401);
});

test("source version history returns immutable metadata versions in descending order", async () => {
  const pool = {
    query: async (sql, values) => {
      assert.match(sql, /ORDER BY v\.version_number DESC/);
      assert.deepEqual(values, ["esevai-service-list"]);
      return {
        rowCount: 2,
        rows: [
          { ...currentSource, versionNumber: 2, metadata: { changeNote: "Updated description" } },
          { ...currentSource, versionNumber: 1, metadata: {} }
        ]
      };
    }
  };
  const response = await request(appWith(pool))
    .get("/api/v1/sources/esevai-service-list/versions");
  assert.equal(response.status, 200);
  assert.deepEqual(response.body.data.map((entry) => entry.versionNumber), [2, 1]);
});

test("source version history returns 404 for unknown source IDs", async () => {
  const pool = { query: async () => ({ rowCount: 0, rows: [] }) };
  const response = await request(appWith(pool))
    .get("/api/v1/sources/unknown-source/versions");
  assert.equal(response.status, 404);
  assert.equal(response.body.error.code, "NOT_FOUND");
});

test("protected evidence search rejects malformed requests before touching storage", async () => {
  const pool = { query: async () => { throw new Error("database must not be queried"); } };
  const response = await request(appWith(pool))
    .post("/api/v1/sources/evidence/search")
    .send({ sourceDocumentId: "not-a-uuid", pageNumber: 0, q: "  " });
  assert.equal(response.status, 400);
  assert.equal(response.body.error.code, "VALIDATION_ERROR");
});

test("protected evidence search fails closed when private storage is not configured", async () => {
  const pool = { query: async () => { throw new Error("database must not be queried"); } };
  const response = await request(appWith(pool))
    .post("/api/v1/sources/evidence/search")
    .send({
      sourceDocumentId: "b7c1e5b6-9f4e-4e3a-9b83-fc13d5f0a8c1",
      pageNumber: 1,
      q: "பட்டா"
    });
  assert.equal(response.status, 503);
  assert.equal(response.body.error.code, "SOURCE_EVIDENCE_UNAVAILABLE");
});

test("protected evidence search is behind the configured authentication middleware", async () => {
  const pool = { query: async () => { throw new Error("database must not be queried"); } };
  const app = createApp({
    config,
    pool,
    logger,
    storage: {},
    authenticate: (_request, response) => response.status(401).json({ error: { code: "UNAUTHENTICATED" } })
  });
  const response = await request(app)
    .post("/api/v1/sources/evidence/search")
    .send({
      sourceDocumentId: "b7c1e5b6-9f4e-4e3a-9b83-fc13d5f0a8c1",
      pageNumber: 1,
      q: "பட்டா"
    });
  assert.equal(response.status, 401);
  assert.equal(response.body.error.code, "UNAUTHENTICATED");
});


test("protected exact-page search returns only checksum-verified matching regions and citations", async () => {
  const sourceDocumentId = "b7c1e5b6-9f4e-4e3a-9b83-fc13d5f0a8c1";
  const sourceVersionId = "c8d2f6c7-0a5f-4f4b-8c94-ad24e6f1b9d2";
  const pageId = "d9e3a7d8-1b60-405c-9da5-be35f702cad3";
  const regionId = "e0f4b8e9-2c71-416d-ae16-cf46a813bed4";
  const rawText = "பட்டா எண் 123";
  const textSha256 = createHash("sha256").update(rawText, "utf8").digest("hex");
  const payload = {
    sourceDocumentId,
    sourceVersionId,
    documentSha256: "a".repeat(64),
    engine: { name: "paddleocr-pp-ocrv5", version: "5.0.0" },
    languages: ["ta", "en"],
    pages: [{ pageNumber: 1, regions: [{ regionIndex: 0, rawText, textSha256 }] }]
  };
  const bytes = Buffer.from(JSON.stringify(payload));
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
    textPayloadSha256: createHash("sha256").update(bytes).digest("hex"),
    textPayloadByteSize: bytes.length,
    engineName: "paddleocr-pp-ocrv5",
    engineVersion: "5.0.0",
    languages: ["ta", "en"],
    extractionStatus: "succeeded",
    pageCount: 1,
    regionCount: 1,
    pageId,
    pageNumber: 1,
    sourceWidth: 595,
    sourceHeight: 842,
    dimensionUnit: "pdf_point",
    intrinsicRotation: 0
  };
  const pool = {
    async connect() {
      return {
        async query(sql) {
          if (["BEGIN", "COMMIT", "ROLLBACK"].includes(sql)) return { rowCount: 0, rows: [] };
          if (sql.includes("FROM app.official_source_documents document")) return { rowCount: 1, rows: [metadata] };
          if (sql.includes("FROM app.official_source_text_regions")) return {
            rowCount: 1,
            rows: [{ id: regionId, regionIndex: 0, textSha256, languageCode: "ta", confidence: 0.97, left: 0.1, top: 0.2, width: 0.4, height: 0.05, coordinateFrameVersion: "normalized-top-left-unrotated-v1" }]
          };
          throw new Error("Unexpected query: " + sql);
        },
        release() {}
      };
    }
  };
  const storage = {
    async openReadStream(key) {
      assert.equal(key, metadata.textPayloadStorageKey);
      return Readable.from([bytes]);
    }
  };
  const response = await request(appWith(pool, storage))
    .post("/api/v1/sources/evidence/search")
    .send({ sourceDocumentId, pageNumber: 1, q: "பட்டா" });
  assert.equal(response.status, 200);
  assert.equal(response.headers["cache-control"], "private, no-store");
  assert.equal(response.body.data.searchScope, "exact_page");
  assert.equal(response.body.data.generatedAnswer, false);
  assert.equal(response.body.data.matches[0].text, rawText);
  assert.equal(response.body.data.matches[0].citation.regionId, regionId);
});
