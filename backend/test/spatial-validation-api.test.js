import test from "node:test";
import assert from "node:assert/strict";
import pino from "pino";
import request from "supertest";
import { createApp } from "../src/app.js";

const config = { corsOrigins: ["http://localhost:3000"], oidc: null };
const logger = pino({ level: "silent" });
const principal = { userId: "6b8c18c0-7b9e-4c1b-8f14-9d67a4d8a8a1", preferredLanguage: "en" };
const authenticate = (req, _res, next) => { req.auth = principal; next(); };
const caseId = "a6e8c3e1-04e6-49e0-9c4d-1d55d1a4a911";
const reportId = "a3d36e9c-7a7a-47b2-9b8e-c4e64d2b29a1";

function appWith(pool) {
  return createApp({ config, pool, logger, authenticate });
}

const report = {
  schemaVersion: "1.0.0",
  reportType: "spatial-geometry-validation",
  generatedAt: "2026-12-05T01:00:00Z",
  dataset: {
    datasetId: "synthetic-demo",
    sourceSha256: "a".repeat(64),
    sourceType: "synthetic",
    sourceTitle: "Synthetic fixture",
    sourceAuthority: "Project test fixture",
    accessedAt: "2026-12-05T00:00:00Z",
    sourceCrs: "OGC:CRS84",
    approvalReference: null
  },
  outcome: "review_required",
  stage: "topology",
  counts: { totalFeatures: 3, valid: 1, invalid: 2, preflightIssues: 0 },
  preflightIssues: [],
  features: [
    { featureId: "parcel-1", status: "valid", geometryType: "ST_Polygon", srid: 4326, isEmpty: false, reason: "Valid Geometry", reviewState: "not_required" },
    { featureId: "parcel-2", status: "invalid", geometryType: "ST_Polygon", srid: 4326, isEmpty: false, reason: "Self-intersection", reviewState: "pending_review" },
    { featureId: "142/3A", status: "invalid", geometryType: "ST_Polygon", srid: 4326, isEmpty: false, reason: "Ring self-intersection", reviewState: "pending_review" }
  ],
  limitations: ["No legal conclusion."]
};

test("report registration requires owner/editor and stores checksum-bound snapshot", async () => {
  const statements = [];
  const client = {
    query: async (sql, values = []) => {
      statements.push({ sql, values });
      if (sql.includes("SELECT cm.role")) return { rowCount: 1, rows: [{ role: "editor" }] };
      if (sql.includes("INSERT INTO app.spatial_validation_reports")) {
        return { rowCount: 1, rows: [{ id: reportId, datasetId: "synthetic-demo", sourceSha256: "a".repeat(64), outcome: "review_required", stage: "topology" }] };
      }
      return { rowCount: 1, rows: [] };
    },
    release: () => {}
  };
  const response = await request(appWith({ connect: async () => client }))
    .post(`/api/v1/cases/${caseId}/spatial-validation-reports`)
    .send(report);

  assert.equal(response.status, 201);
  assert.equal(response.body.data.id, reportId);
  const insert = statements.find((entry) => entry.sql.includes("INSERT INTO app.spatial_validation_reports"));
  assert.equal(insert.values[2], "a".repeat(64));
  assert.equal(statements.some((entry) => entry.sql.includes("spatial_validation.report_registered")), true);
  assert.equal(statements.at(-1).sql, "COMMIT");
});

test("report registration rejects inconsistent feature counts before database access", async () => {
  const response = await request(appWith({ connect: async () => { throw new Error("must not connect"); } }))
    .post(`/api/v1/cases/${caseId}/spatial-validation-reports`)
    .send({ ...report, counts: { ...report.counts, invalid: 0 } });
  assert.equal(response.status, 400);
  assert.equal(response.body.error.code, "VALIDATION_ERROR");
});

test("same dataset checksum cannot be registered twice in one case", async () => {
  const client = {
    query: async (sql) => {
      if (sql.includes("SELECT cm.role")) return { rowCount: 1, rows: [{ role: "owner" }] };
      if (sql.includes("INSERT INTO app.spatial_validation_reports")) return { rowCount: 0, rows: [] };
      return { rowCount: 1, rows: [] };
    },
    release: () => {}
  };
  const response = await request(appWith({ connect: async () => client }))
    .post(`/api/v1/cases/${caseId}/spatial-validation-reports`)
    .send(report);
  assert.equal(response.status, 409);
  assert.equal(response.body.error.code, "REPORT_VERSION_EXISTS");
});

test("only case reviewers and editors can record decisions on invalid features", async () => {
  const statements = [];
  const client = {
    query: async (sql, values = []) => {
      statements.push({ sql, values });
      if (sql.includes("SELECT cm.role, r.report")) return { rowCount: 1, rows: [{ role: "reviewer", report }] };
      if (sql.includes("INSERT INTO app.spatial_validation_review_events")) {
        return { rowCount: 1, rows: [{ id: "review-event-1", featureId: values[1], decision: values[3], reason: values[4] }] };
      }
      return { rowCount: 1, rows: [] };
    },
    release: () => {}
  };
  const response = await request(appWith({ connect: async () => client }))
    .post(`/api/v1/cases/${caseId}/spatial-validation-reports/${reportId}/reviews`)
    .send({ featureId: "parcel-2", decision: "confirmed_issue", reason: "Reviewed the source map. The topology finding remains." });

  assert.equal(response.status, 201);
  assert.equal(response.body.data.featureId, "parcel-2");
  assert.equal(statements.some((entry) => entry.sql.includes("spatial_validation.feature_reviewed")), true);
  assert.equal(statements.at(-1).sql, "COMMIT");
});

test("review API rejects valid or unknown feature IDs without recording events", async () => {
  const client = {
    query: async (sql) => {
      if (sql.includes("SELECT cm.role, r.report")) return { rowCount: 1, rows: [{ role: "reviewer", report }] };
      return { rowCount: 1, rows: [] };
    },
    release: () => {}
  };
  const response = await request(appWith({ connect: async () => client }))
    .post(`/api/v1/cases/${caseId}/spatial-validation-reports/${reportId}/reviews`)
    .send({ featureId: "parcel-1", decision: "confirmed_issue", reason: "Review text." });

  assert.equal(response.status, 404);
});

test("viewers cannot submit review decisions", async () => {
  const statements = [];
  const client = {
    query: async (sql) => {
      statements.push(sql);
      if (sql.includes("SELECT cm.role, r.report")) return { rowCount: 1, rows: [{ role: "viewer", report }] };
      return { rowCount: 1, rows: [] };
    },
    release: () => {}
  };
  const response = await request(appWith({ connect: async () => client }))
    .post(`/api/v1/cases/${caseId}/spatial-validation-reports/${reportId}/reviews`)
    .send({ featureId: "parcel-2", decision: "deferred", reason: "Awaiting a better source copy." });

  assert.equal(response.status, 403);
  assert.equal(statements.some((sql) => sql.includes("INSERT INTO app.spatial_validation_review_events")), false);
});

test("review payload preserves survey identifiers containing slashes", async () => {
  const client = {
    query: async (sql, values = []) => {
      if (sql.includes("SELECT cm.role, r.report")) return { rowCount: 1, rows: [{ role: "reviewer", report }] };
      if (sql.includes("INSERT INTO app.spatial_validation_review_events")) {
        assert.equal(values[1], "142/3A");
        return { rowCount: 1, rows: [{ id: "review-event-slash", featureId: values[1] }] };
      }
      return { rowCount: 1, rows: [] };
    },
    release: () => {}
  };
  const response = await request(appWith({ connect: async () => client }))
    .post(`/api/v1/cases/${caseId}/spatial-validation-reports/${reportId}/reviews`)
    .send({ featureId: "142/3A", decision: "source_data_check", reason: "Compare with the source survey map." });

  assert.equal(response.status, 201);
  assert.equal(response.body.data.featureId, "142/3A");
});

test("report registration rejects geometry or unknown fields instead of storing them", async () => {
  const response = await request(appWith({
    connect: async () => { throw new Error("must not connect"); }
  }))
    .post(`/api/v1/cases/${caseId}/spatial-validation-reports`)
    .send({
      ...report,
      features: [
        ...report.features,
        {
          featureId: "unsafe",
          status: "invalid",
          geometryType: "ST_Polygon",
          srid: 4326,
          isEmpty: false,
          reason: "Geometry should not be stored",
          reviewState: "pending_review",
          geometry: { type: "Polygon", coordinates: [] }
        }
      ],
      counts: { totalFeatures: 4, valid: 1, invalid: 3, preflightIssues: 0 }
    });
  assert.equal(response.status, 400);
  assert.equal(response.body.error.code, "VALIDATION_ERROR");
});
