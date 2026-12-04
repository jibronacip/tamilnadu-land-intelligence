import test from "node:test";
import assert from "node:assert/strict";
import pino from "pino";
import request from "supertest";
import { createApp } from "../src/app.js";

const config = { corsOrigins: ["http://localhost:3000"], oidc: null };
const logger = pino({ level: "silent" });
const principal = {
  userId: "6b8c18c0-7b9e-4c1b-8f14-9d67a4d8a8a1",
  preferredLanguage: "en"
};
const authenticate = (req, _res, next) => {
  req.auth = principal;
  next();
};
const caseId = "a6e8c3e1-04e6-49e0-9c4d-1d55d1a4a911";
const parcelId = "bb16f80d-5b6d-4d75-8e82-cff1f8c0d21a";
const identifierId = "3f3a9d5c-9136-4b5a-bd4f-06ac79e0a211";
const otherIdentifierId = "c5c9a821-bcf3-4eaa-8a7b-8e47a2f0e911";
const correlationId = "a3d36e9c-7a7a-47b2-9b8e-c4e64d2b29a1";

function appWith(pool) {
  return createApp({ config, pool, logger, authenticate });
}

test("identifier append is owner/editor-only and preserves exact raw input", async () => {
  const statements = [];
  const client = {
    query: async (sql, values = []) => {
      statements.push({ sql, values });
      if (sql.includes("SELECT cm.role")) return { rowCount: 1, rows: [{ role: "owner" }] };
      if (sql.includes("INSERT INTO app.parcel_identifiers")) {
        return { rows: [{
          id: identifierId, system: values[1], rawValue: values[2],
          normalizedValue: values[3], validFrom: values[4], validTo: values[5]
        }] };
      }
      return { rows: [], rowCount: 1 };
    },
    release: () => {}
  };
  const response = await request(appWith({ connect: async () => client }))
    .post(`/api/v1/cases/${caseId}/parcels/${parcelId}/identifiers`)
    .send({ system: "old_survey_number", rawValue: " Old 142/3 " });

  assert.equal(response.status, 201);
  assert.equal(response.body.data.rawValue, " Old 142/3 ");
  const insert = statements.find((entry) => entry.sql.includes("INSERT INTO app.parcel_identifiers"));
  assert.equal(insert.values[2], " Old 142/3 ");
  assert.equal(statements.at(-1).sql, "COMMIT");
});

test("identifier review appends a correction without updating the source identifier", async () => {
  const statements = [];
  const client = {
    query: async (sql, values = []) => {
      statements.push({ sql, values });
      if (sql.includes("SELECT cm.role, pi.id")) return { rowCount: 1, rows: [{ role: "reviewer", id: identifierId }] };
      if (sql.includes("INSERT INTO app.parcel_identifier_review_events")) {
        return { rows: [{
          id: "review-event-1", identifierId, action: values[2],
          submittedValue: values[3], reason: values[4]
        }] };
      }
      return { rows: [], rowCount: 1 };
    },
    release: () => {}
  };
  const response = await request(appWith({ connect: async () => client }))
    .post(`/api/v1/cases/${caseId}/parcels/${parcelId}/identifiers/${identifierId}/reviews`)
    .send({ action: "corrected", submittedValue: "142/3A", reason: "Checked against the source image" });

  assert.equal(response.status, 201);
  assert.equal(response.body.data.submittedValue, "142/3A");
  assert.equal(statements.some((entry) => entry.sql.includes("UPDATE app.parcel_identifiers")), false);
  assert.equal(statements.some((entry) => entry.sql.includes("INSERT INTO app.parcel_identifier_review_events")), true);
});

test("correlation proposal requires two identifiers from the same case", async () => {
  const statements = [];
  const client = {
    query: async (sql, values = []) => {
      statements.push({ sql, values });
      if (sql.includes("SELECT cm.role")) return { rowCount: 1, rows: [{ role: "editor" }] };
      if (sql.includes("SELECT pi.id")) return { rowCount: 2, rows: [{ id: identifierId }, { id: otherIdentifierId }] };
      if (sql.includes("INSERT INTO app.parcel_identifier_correlations")) {
        return { rows: [{
          id: correlationId, caseId, fromIdentifierId: identifierId,
          toIdentifierId: otherIdentifierId, relation: "renumbered_to",
          status: "proposed"
        }] };
      }
      return { rows: [], rowCount: 1 };
    },
    release: () => {}
  };
  const response = await request(appWith({ connect: async () => client }))
    .post(`/api/v1/cases/${caseId}/identifier-correlations`)
    .send({
      fromIdentifierId: identifierId,
      toIdentifierId: otherIdentifierId,
      relation: "renumbered_to",
      evidenceReference: "Village survey correlation register, page 12",
      evidenceSummary: "The cited register lists the old and new survey references."
    });

  assert.equal(response.status, 201);
  assert.equal(response.body.data.status, "proposed");
  assert.deepEqual(statements.find((entry) => entry.sql.includes("ANY($2::uuid[])")).values,
    [caseId, [identifierId, otherIdentifierId]]);
});

test("correlation cannot be accepted without a source reference or document", async () => {
  const statements = [];
  const client = {
    query: async (sql) => {
      statements.push(sql);
      if (sql.includes("SELECT cm.role")) return { rowCount: 1, rows: [{ role: "reviewer" }] };
      if (sql.includes("SELECT corr.id")) {
        return { rowCount: 1, rows: [{
          id: correlationId, status: "proposed",
          evidence_reference: null, source_document_version_id: null
        }] };
      }
      return { rows: [], rowCount: 1 };
    },
    release: () => {}
  };
  const response = await request(appWith({ connect: async () => client }))
    .post(`/api/v1/cases/${caseId}/identifier-correlations/${correlationId}/reviews`)
    .send({ status: "accepted", reason: "Looks similar" });

  assert.equal(response.status, 400);
  assert.equal(response.body.error.code, "EVIDENCE_REQUIRED");
  assert.equal(statements.some((sql) => sql.includes("UPDATE app.parcel_identifier_correlations")), false);
  assert.equal(statements.at(-1), "ROLLBACK");
});

test("correlation review records both current status and append-only review event", async () => {
  const statements = [];
  const client = {
    query: async (sql, values = []) => {
      statements.push({ sql, values });
      if (sql.includes("SELECT cm.role")) return { rowCount: 1, rows: [{ role: "reviewer" }] };
      if (sql.includes("SELECT corr.id")) {
        return { rowCount: 1, rows: [{
          id: correlationId, status: "proposed",
          evidence_reference: "Official register page 12",
          source_document_version_id: null
        }] };
      }
      if (sql.includes("UPDATE app.parcel_identifier_correlations")) {
        return { rows: [{ id: correlationId, status: "accepted", reviewedBy: principal.userId }] };
      }
      return { rows: [], rowCount: 1 };
    },
    release: () => {}
  };
  const response = await request(appWith({ connect: async () => client }))
    .post(`/api/v1/cases/${caseId}/identifier-correlations/${correlationId}/reviews`)
    .send({ status: "accepted", reason: "Verified against the cited official correlation register." });

  assert.equal(response.status, 200);
  assert.equal(response.body.data.status, "accepted");
  assert.equal(statements.some((entry) => entry.sql.includes("INSERT INTO app.parcel_identifier_correlation_events")), true);
  assert.equal(statements.at(-1).sql, "COMMIT");
});

test("correlation route is protected when OIDC is not configured", async () => {
  const response = await request(createApp({
    config, pool: { query: async () => ({ rows: [] }) }, logger
  })).get(`/api/v1/cases/${caseId}/identifier-correlations`);
  assert.equal(response.status, 503);
  assert.equal(response.body.error.code, "AUTHENTICATION_NOT_CONFIGURED");
});


test("page or field provenance requires a source document version", async () => {
  const response = await request(appWith({ connect: async () => { throw new Error("should not connect"); } }))
    .post(`/api/v1/cases/${caseId}/identifier-correlations`)
    .send({
      fromIdentifierId: identifierId,
      toIdentifierId: otherIdentifierId,
      relation: "renumbered_to",
      evidenceSummary: "The official record shows the renumbering.",
      sourceDocumentPageId: "d9f5d7c2-3e4f-4a1e-9d5f-6f5f7a9d2e11"
    });

  assert.equal(response.status, 400);
  assert.equal(response.body.error.code, "VALIDATION_ERROR");
});

test("page and extracted-field provenance must belong to the cited source version", async () => {
  const statements = [];
  const client = {
    query: async (sql, values = []) => {
      statements.push({ sql, values });
      if (sql.includes("SELECT cm.role")) return { rowCount: 1, rows: [{ role: "editor" }] };
      if (sql.includes("SELECT pi.id")) return { rowCount: 2, rows: [{ id: identifierId }, { id: otherIdentifierId }] };
      if (sql.includes("SELECT dv.id")) return { rowCount: 0, rows: [] };
      return { rows: [], rowCount: 1 };
    },
    release: () => {}
  };
  const versionId = "bd6e3a7e-3b8e-4f1b-9d2e-1c4f5a6b7c8d";
  const pageId = "d9f5d7c2-3e4f-4a1e-9d5f-6f5f7a9d2e11";
  const fieldId = "e1a6c3b8-8f4d-4a0e-a2b1-7c9d5e6f0a12";
  const response = await request(appWith({ connect: async () => client }))
    .post(`/api/v1/cases/${caseId}/identifier-correlations`)
    .send({
      fromIdentifierId: identifierId,
      toIdentifierId: otherIdentifierId,
      relation: "renumbered_to",
      evidenceSummary: "The source field records the old and new survey references.",
      sourceDocumentVersionId: versionId,
      sourceDocumentPageId: pageId,
      sourceFieldExtractionId: fieldId
    });

  assert.equal(response.status, 404);
  const check = statements.find((entry) => entry.sql.includes("SELECT dv.id"));
  assert.deepEqual(check.values, [versionId, caseId, pageId, fieldId]);
  assert.match(check.sql, /field\.document_page_id = \$3/);
  assert.equal(statements.some((entry) => entry.sql.includes("INSERT INTO app.parcel_identifier_correlations")), false);
});


test("identifier review page and field provenance must belong to the cited document version", async () => {
  const statements = [];
  const client = {
    query: async (sql, values = []) => {
      statements.push({ sql, values });
      if (sql.includes("SELECT cm.role, pi.id")) return { rowCount: 1, rows: [{ role: "reviewer", id: identifierId }] };
      if (sql.includes("SELECT dv.id")) return { rowCount: 0, rows: [] };
      return { rows: [], rowCount: 1 };
    },
    release: () => {}
  };
  const versionId = "bd6e3a7e-3b8e-4f1b-9d2e-1c4f5a6b7c8d";
  const pageId = "d9f5d7c2-3e4f-4a1e-9d5f-6f5f7a9d2e11";
  const fieldId = "e1a6c3b8-8f4d-4a0e-a2b1-7c9d5e6f0a12";
  const response = await request(appWith({ connect: async () => client }))
    .post(`/api/v1/cases/${caseId}/parcels/${parcelId}/identifiers/${identifierId}/reviews`)
    .send({
      action: "corrected",
      submittedValue: "142/3A",
      reason: "Compared with the source document",
      sourceDocumentVersionId: versionId,
      sourceDocumentPageId: pageId,
      sourceFieldExtractionId: fieldId
    });

  assert.equal(response.status, 404);
  const check = statements.find((entry) => entry.sql.includes("SELECT dv.id"));
  assert.deepEqual(check.values, [versionId, caseId, pageId, fieldId]);
  assert.match(check.sql, /field\.document_page_id = \$3/);
  assert.equal(statements.some((entry) => entry.sql.includes("INSERT INTO app.parcel_identifier_review_events")), false);
  assert.equal(statements.at(-1).sql, "ROLLBACK");
});

test("identifier review rejects page provenance without a document version", async () => {
  const response = await request(appWith({ connect: async () => { throw new Error("should not connect"); } }))
    .post(`/api/v1/cases/${caseId}/parcels/${parcelId}/identifiers/${identifierId}/reviews`)
    .send({
      action: "confirmed",
      sourceDocumentPageId: "d9f5d7c2-3e4f-4a1e-9d5f-6f5f7a9d2e11"
    });

  assert.equal(response.status, 400);
  assert.equal(response.body.error.code, "VALIDATION_ERROR");
});
