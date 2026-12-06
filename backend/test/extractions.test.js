import test from "node:test";
import assert from "node:assert/strict";
import pino from "pino";
import request from "supertest";
import { createApp } from "../src/app.js";

const caseId = "a6e8c3e1-04e6-49e0-9c4d-1d55d1a4a911";
const versionId = "b7c1e5b6-9f4e-4e3a-9b83-fc13d5f0a8c1";
const runId = "b8c2e6b7-0f5e-4e3b-9c84-fd14e6d1a9c2";
const fieldId = "c9d3f7c8-1a6f-4f4c-ad95-0e25f7e2b0d3";
const userId = "6b8c18c0-7b9e-4c1b-8f14-9d67a4d8a8a1";
const config = { corsOrigins: ["http://localhost:3000"], oidc: null };
const logger = pino({ level: "silent" });
const authenticate = (req, _res, next) => {
  req.auth = { userId, preferredLanguage: "en" };
  next();
};

function appWith(pool) {
  return createApp({ config, pool, logger, authenticate });
}

function makeClient({ role = "owner", member = true, version = true, field = true } = {}) {
  const statements = [];
  const client = {
    async query(sql, values = []) {
      statements.push({ sql, values });
      if (sql.includes("SELECT cm.role")) {
        return { rowCount: member ? 1 : 0, rows: member ? [{ role }] : [] };
      }
      if (sql.includes("SELECT field.id")) {
        return {
          rowCount: field && version ? 1 : 0,
          rows: field && version ? [{
            id: fieldId,
            fieldKey: "survey_number",
            rawText: "142/3A",
            parsedValue: { value: "142/3A" }
          }] : []
        };
      }
      if (sql.includes("INSERT INTO app.field_review_events")) {
        return {
          rowCount: 1,
          rows: [{
            id: "review-event-1",
            fieldExtractionId: fieldId,
            action: values[2],
            previousValue: { value: "142/3A" },
            submittedValue: values[5] == null ? null : JSON.parse(values[5]),
            reason: values[6],
            fieldKey: values[7],
            reviewerUserId: userId,
            createdAt: "2026-12-06T00:00:00.000Z"
          }]
        };
      }
      return { rowCount: 1, rows: [] };
    },
    release() {}
  };
  return { client, statements };
}

test("case members can read extraction runs, field provenance and append-only review history", async () => {
  const statements = [];
  const pool = {
    async query(sql, values = []) {
      statements.push({ sql, values });
      if (sql.includes("SELECT cm.role")) return { rowCount: 1, rows: [{ role: "viewer" }] };
      if (sql.includes("SELECT dv.id")) return { rowCount: 1, rows: [{ id: versionId }] };
      if (sql.includes("FROM app.extraction_runs")) {
        return { rowCount: 1, rows: [{
          id: runId, engineName: "synthetic-fixture", engineVersion: "1.0",
          languages: ["ta", "en"], status: "succeeded"
        }] };
      }
      if (sql.includes("FROM app.field_extractions")) {
        return { rowCount: 1, rows: [{
          id: fieldId, fieldKey: "survey_number", rawText: "142/3A",
          pageNumber: 1, confidence: 0.97,
          reviewEvents: [{ id: "review-event-1", action: "confirmed" }]
        }] };
      }
      return { rowCount: 0, rows: [] };
    }
  };
  const response = await request(appWith(pool))
    .get(`/api/v1/cases/${caseId}/documents/${versionId}/extractions`);

  assert.equal(response.status, 200);
  assert.equal(response.body.data.runs[0].id, runId);
  assert.equal(response.body.data.fields[0].rawText, "142/3A");
  assert.equal(response.body.data.fields[0].pageNumber, 1);
  assert.equal(response.body.data.fields[0].reviewEvents[0].action, "confirmed");
  assert.deepEqual(statements[0].values, [caseId, userId]);
});

test("a non-member cannot read extraction details", async () => {
  const response = await request(appWith({
    query: async () => ({ rowCount: 0, rows: [] })
  })).get(`/api/v1/cases/${caseId}/documents/${versionId}/extractions`);

  assert.equal(response.status, 404);
  assert.equal(response.body.error.code, "NOT_FOUND");
});

test("quarantined or unavailable document versions expose no extraction results", async () => {
  const pool = {
    async query(sql) {
      if (sql.includes("SELECT cm.role")) return { rowCount: 1, rows: [{ role: "owner" }] };
      if (sql.includes("SELECT dv.id")) return { rowCount: 0, rows: [] };
      throw new Error("Extraction queries must not run for unavailable documents.");
    }
  };
  const response = await request(appWith(pool))
    .get(`/api/v1/cases/${caseId}/documents/${versionId}/extractions`);

  assert.equal(response.status, 404);
});

test("reviewers can append a correction while raw extraction data remains unchanged", async () => {
  const { client, statements } = makeClient({ role: "reviewer" });
  const response = await request(appWith({ connect: async () => client }))
    .post(`/api/v1/cases/${caseId}/documents/${versionId}/extractions/${runId}/fields/${fieldId}/reviews`)
    .send({
      action: "corrected",
      submittedValue: { value: "142/3B" },
      reason: "Checked against the source page.",
      fieldKey: "survey_number"
    });

  assert.equal(response.status, 201);
  assert.deepEqual(response.body.data.submittedValue, { value: "142/3B" });
  assert.equal(statements.some((entry) => entry.sql.includes("UPDATE app.field_extractions")), false);
  const insert = statements.find((entry) => entry.sql.includes("INSERT INTO app.field_review_events"));
  assert.deepEqual(insert.values.slice(0, 3), [fieldId, userId, "corrected"]);
  assert.equal(insert.values[4], "142/3A");
  assert.equal(insert.values[5], JSON.stringify({ value: "142/3B" }));
  assert.equal(insert.values[7], "survey_number");
  assert.equal(response.body.data.fieldKey, "survey_number");
  assert.ok(statements.some((entry) => entry.sql.includes("INSERT INTO app.audit_events")));
  assert.equal(statements.at(-1).sql, "COMMIT");
});

test("viewers can read extraction results but cannot submit field reviews", async () => {
  const { client, statements } = makeClient({ role: "viewer" });
  const response = await request(appWith({ connect: async () => client }))
    .post(`/api/v1/cases/${caseId}/documents/${versionId}/extractions/${runId}/fields/${fieldId}/reviews`)
    .send({ action: "confirmed" });

  assert.equal(response.status, 403);
  assert.equal(statements.at(-1).sql, "ROLLBACK");
  assert.equal(statements.some((entry) => entry.sql.includes("INSERT INTO app.field_review_events")), false);
});

test("corrected reviews require a replacement value, cap its size and reject unexpected fields", async () => {
  const pool = {
    connect: async () => { throw new Error("Invalid payloads must be rejected before database access."); }
  };
  const missingValue = await request(appWith(pool))
    .post(`/api/v1/cases/${caseId}/documents/${versionId}/extractions/${runId}/fields/${fieldId}/reviews`)
    .send({ action: "corrected" });
  assert.equal(missingValue.status, 400);

  const oversizedValue = await request(appWith(pool))
    .post(`/api/v1/cases/${caseId}/documents/${versionId}/extractions/${runId}/fields/${fieldId}/reviews`)
    .send({ action: "corrected", submittedValue: "x".repeat(8193) });
  assert.equal(oversizedValue.status, 400);

  const invalidClassification = await request(appWith(pool))
    .post(`/api/v1/cases/${caseId}/documents/${versionId}/extractions/${runId}/fields/${fieldId}/reviews`)
    .send({ action: "confirmed", fieldKey: "ownership_status" });
  assert.equal(invalidClassification.status, 400);

  const extraField = await request(appWith(pool))
    .post(`/api/v1/cases/${caseId}/documents/${versionId}/extractions/${runId}/fields/${fieldId}/reviews`)
    .send({ action: "confirmed", arbitrary: "not allowed" });
  assert.equal(extraField.status, 400);
});

test("a user outside the case cannot append a field review", async () => {
  const { client, statements } = makeClient({ member: false });
  const response = await request(appWith({ connect: async () => client }))
    .post(`/api/v1/cases/${caseId}/documents/${versionId}/extractions/${runId}/fields/${fieldId}/reviews`)
    .send({ action: "confirmed" });

  assert.equal(response.status, 404);
  assert.equal(statements.at(-1).sql, "ROLLBACK");
  assert.equal(statements.some((entry) => entry.sql.includes("INSERT INTO app.field_review_events")), false);
});

test("a field from another run or document version cannot be reviewed", async () => {
  const { client, statements } = makeClient({ field: false });
  const response = await request(appWith({ connect: async () => client }))
    .post(`/api/v1/cases/${caseId}/documents/${versionId}/extractions/${runId}/fields/${fieldId}/reviews`)
    .send({ action: "confirmed" });

  assert.equal(response.status, 404);
  assert.equal(statements.some((entry) => entry.sql.includes("INSERT INTO app.field_review_events")), false);
  assert.equal(statements.at(-1).sql, "ROLLBACK");
});

test("field extraction routes fail closed when OIDC is not configured", async () => {
  const response = await request(createApp({
    config, pool: { query: async () => ({ rows: [] }) }, logger
  })).get(`/api/v1/cases/${caseId}/documents/${versionId}/extractions`);

  assert.equal(response.status, 503);
  assert.equal(response.body.error.code, "AUTHENTICATION_NOT_CONFIGURED");
});
