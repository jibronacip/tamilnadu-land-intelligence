import test from "node:test";
import assert from "node:assert/strict";
import pino from "pino";
import request from "supertest";
import { createApp } from "../src/app.js";
import { buildNathamInvestigation } from "../src/domain/natham-investigation.js";

const caseId = "a6e8c3e1-04e6-49e0-9c4d-1d55d1a4a911";
const userId = "6b8c18c0-7b9e-4c1b-8f14-9d67a4d8a8a1";
const sourceFieldId = "e2f6b0d4-8c3a-4f7b-9d1e-6a2c5b8f3d7e";
const sourceReviewEventId = "f3a7c1e5-9d4b-4a8c-8e2f-7b3d6c9a1e5f";
const config = { corsOrigins: ["http://localhost:3000"], oidc: null };
const logger = pino({ level: "silent" });
const authenticate = (req, _res, next) => {
  req.auth = { userId, preferredLanguage: "en" };
  next();
};

function baseInput(overrides = {}) {
  return {
    district: "Villupuram",
    taluk: "Gingee",
    village: "Example Village",
    localityType: "village",
    classificationEntries: [{
      rawText: "Grama Natham",
      documentType: "natham_a_register",
      recordYear: 1987,
      columnOrRemark: "Classification",
      sourcePage: 2,
      sourceState: "original",
      issuingOffice: "Taluk Survey and Land Records Office"
    }],
    identifiers: [{
      source: "natham_a_register",
      system: "natham_survey",
      rawValue: "142/3A"
    }],
    recordsAvailable: ["natham_a_register"],
    issue: "record_access",
    onlineRecordResult: "found",
    aRegisterHolder: "unknown",
    chittaHolder: "unknown",
    pattaPresent: false,
    taxReceiptOnly: false,
    publicUseReference: false,
    governmentClassificationClaim: false,
    conditionalOrderPresent: false,
    officialCorrelationPresent: false,
    go221Cited: false,
    officialGoCopyPresent: false,
    go105AmendmentCited: false,
    officialGo105CopyPresent: false,
    chennaiAreaApplicability: "outside_chennai",
    competingClaim: false,
    courtCasePresent: false,
    stayPresent: false,
    ...overrides
  };
}

function appWith(pool) {
  return createApp({ config, pool, logger, authenticate });
}

function makeInvestigationPool({
  role = "owner",
  member = true,
  currentVersion = 1,
  exists = true,
  sourceFields = []
} = {}) {
  const statements = [];
  const investigationId = "d1e5a9c3-7b2f-4a6d-8c1e-5f9a3b7d2c6e";
  const client = {
    async query(sql, values = []) {
      statements.push({ sql, values });
      if (sql.includes("SELECT cm.role")) {
        return { rowCount: member ? 1 : 0, rows: member ? [{ role }] : [] };
      }
      if (sql.includes("FROM app.field_extractions field")) {
        return { rowCount: sourceFields.length, rows: sourceFields };
      }
      if (sql.includes("SELECT id, title, revision")) {
        return {
          rowCount: exists ? 1 : 0,
          rows: exists ? [{ id: investigationId, title: "Natham review", revision: currentVersion }] : []
        };
      }
      if (sql.includes("INSERT INTO app.natham_investigations")) {
        return {
          rowCount: 1,
          rows: [{
            id: investigationId,
            title: values[2],
            issue: values[3],
            status: values[4],
            revision: 1,
            input: JSON.parse(values[5]),
            result: JSON.parse(values[6]),
            createdAt: "2026-12-06T00:00:00.000Z",
            updatedAt: "2026-12-06T00:00:00.000Z"
          }]
        };
      }
      if (sql.includes("UPDATE app.natham_investigations")) {
        return {
          rowCount: 1,
          rows: [{
            id: investigationId,
            title: values[3],
            issue: values[4],
            status: values[5],
            revision: values[2] + 1,
            input: JSON.parse(values[6]),
            result: JSON.parse(values[7]),
            createdAt: "2026-12-06T00:00:00.000Z",
            updatedAt: "2026-12-06T00:01:00.000Z"
          }]
        };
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
        if (sql.includes("SELECT cm.role")) {
          return { rowCount: member ? 1 : 0, rows: member ? [{ role }] : [] };
        }
        if (
          sql.includes("FROM app.field_extractions field") ||
          sql.includes("FROM app.natham_investigation_field_sources source")
        ) {
          return { rowCount: sourceFields.length, rows: sourceFields };
        }
        if (sql.includes("FROM app.natham_investigations")) {
          return { rowCount: 1, rows: [{
            id: investigationId,
            title: "Natham review",
            issue: "record_access",
            status: "evidence_collection",
            revision: currentVersion,
            input: baseInput(),
            result: { schemaVersion: "natham-investigation-v1", status: "evidence_collection" },
            createdAt: "2026-12-06T00:00:00.000Z",
            updatedAt: "2026-12-06T00:01:00.000Z"
          }] };
        }
        if (sql.includes("FROM app.natham_investigation_revisions")) {
          return { rowCount: 1, rows: [{ revision: currentVersion, createdAt: "2026-12-06T00:01:00.000Z" }] };
        }
        return { rowCount: 0, rows: [] };
      }
    },
    client,
    statements,
    investigationId
  };
}

function reviewedSourceField(overrides = {}) {
  return {
    fieldExtractionId: sourceFieldId,
    reviewEventId: sourceReviewEventId,
    documentId: "a1b2c3d4-e5f6-4789-8abc-def012345678",
    documentVersionId: "b2c3d4e5-f6a7-4890-9bcd-ef0123456789",
    documentName: "natham-a-register.pdf",
    pageNumber: 2,
    fieldKey: "survey_number",
    rawText: "142/3A",
    parsedValue: { value: "142/3A" },
    normalizedValue: { value: "142/3A" },
    confidence: 0.97,
    reviewAction: "confirmed",
    reviewedValue: { value: "142/3A" },
    reviewedAt: "2026-12-06T04:00:00.000Z",
    engineName: "synthetic-fixture",
    engineVersion: "1.0",
    ...overrides
  };
}

test("Natham online no-result does not become a finding that no record exists", () => {
  const result = buildNathamInvestigation(baseInput({ onlineRecordResult: "no_result" }));
  assert.equal(result.status, "evidence_collection");
  assert.ok(result.findings.some((item) => item.code === "ONLINE_SEARCH_NO_RESULT"));
  assert.ok(result.evidenceRequests.some((item) => item.code === "CHECK_MANUAL_RECORD_CUSTODY"));
  assert.ok(result.evidenceRequests.some((item) => item.code === "RECORD_ONLINE_SEARCH_SCOPE"));
  assert.match(result.findings[0].message, /does not establish/);

  const scoped = buildNathamInvestigation(baseInput({
    onlineRecordResult: "no_result",
    onlineSearch: {
      serviceName: "Tamil Nadu land records portal",
      searchedAt: "2026-12-06T02:00:00+05:30",
      identifiersUsed: ["142/3A"]
    }
  }));
  assert.deepEqual(scoped.onlineSearch.identifiersUsed, ["142/3A"]);
  assert.equal(scoped.evidenceRequests.some((item) => item.code === "RECORD_ONLINE_SEARCH_SCOPE"), false);
});

test("A-Register holder and missing Chitta holder are reported as a record inconsistency", () => {
  const result = buildNathamInvestigation(baseInput({
    aRegisterHolder: "present",
    chittaHolder: "missing"
  }));
  assert.ok(result.findings.some((item) => item.code === "NATHAM_REGISTER_HOLDER_MISMATCH"));
  assert.ok(result.evidenceRequests.some((item) => item.code === "VERIFY_NATHAM_HOLDER_ENTRY"));
  assert.equal(result.holdPrivateTransactionOrOccupationAdvice, false);
});

test("old survey and urban identifiers require official correlation evidence", () => {
  const result = buildNathamInvestigation(baseInput({
    localityType: "municipality",
    identifiers: [
      { source: "natham_a_register", system: "old_survey", rawValue: "142/3A" },
      { source: "tslr", system: "town_survey", rawValue: "Ward 4 Block 12 TS 88/2" }
    ],
    officialCorrelationPresent: false
  }));
  assert.ok(result.findings.some((item) => item.code === "URBAN_IDENTIFIER_CORRELATION_MISSING"));
  assert.ok(result.evidenceRequests.some((item) => item.code === "OBTAIN_OFFICIAL_IDENTIFIER_CORRELATION"));
});

test("a public-use reference requires professional review and holds transaction guidance", () => {
  const result = buildNathamInvestigation(baseInput({ publicUseReference: true }));
  assert.equal(result.status, "professional_review_required");
  assert.equal(result.holdPrivateTransactionOrOccupationAdvice, true);
  assert.ok(result.evidenceRequests.some((item) => item.code === "VERIFY_PUBLIC_USE_RECORD"));
});

test("a patta without an underlying deed or settlement order is not treated as title proof", () => {
  const result = buildNathamInvestigation(baseInput({
    pattaPresent: false,
    recordsAvailable: ["natham_patta"]
  }));
  assert.ok(result.findings.some((item) => item.code === "PATTA_WITHOUT_UNDERLYING_CHAIN"));
  assert.ok(result.evidenceRequests.some((item) => item.code === "TRACE_UNDERLYING_RIGHTS_RECORDS"));
});

test("a tax receipt alone is treated as supporting evidence, not title", () => {
  const result = buildNathamInvestigation(baseInput({
    taxReceiptOnly: false,
    recordsAvailable: ["tax_receipt"]
  }));
  assert.ok(result.findings.some((item) => item.code === "TAX_RECEIPT_ONLY"));
  assert.match(result.safeguards.join(" "), /tax receipt alone/);
});

test("G.O.Ms.No.221 is not applied without an authenticated official copy", () => {
  const result = buildNathamInvestigation(baseInput({
    go221Cited: true,
    officialGoCopyPresent: false
  }));
  assert.ok(result.findings.some((item) => item.code === "GO221_OFFICIAL_COPY_MISSING"));
  assert.ok(result.evidenceRequests.some((item) => item.code === "VERIFY_GO221_OFFICIAL_SOURCE"));
});

test("official correlation and an official GO copy are inferred from the evidence inventory", () => {
  const correlated = buildNathamInvestigation(baseInput({
    localityType: "municipality",
    identifiers: [{ source: "tslr", system: "town_survey", rawValue: "TS 88/2" }],
    officialCorrelationPresent: false,
    recordsAvailable: ["official_correlation_statement"]
  }));
  assert.equal(correlated.findings.some((item) => item.code === "URBAN_IDENTIFIER_CORRELATION_MISSING"), false);

  const go = buildNathamInvestigation(baseInput({
    go221Cited: true,
    officialGoCopyPresent: false,
    recordsAvailable: ["go221_copy"]
  }));
  assert.equal(go.findings.some((item) => item.code === "GO221_OFFICIAL_COPY_MISSING"), false);
});

test("a Chennai-area G.O.221 reference requires the 2024 territorial amendment and exact locality verification", () => {
  const result = buildNathamInvestigation(baseInput({
    go221Cited: true,
    officialGoCopyPresent: true,
    chennaiAreaApplicability: "unknown"
  }));
  assert.ok(result.findings.some((item) => item.code === "CHENNAI_NATHAM_ORDER_SCOPE_UNVERIFIED"));
  assert.ok(result.evidenceRequests.some((item) => item.code === "VERIFY_CHENNAI_NATHAM_ORDER_SCOPE"));
  assert.equal(result.nathamOrderScope.verified, false);
  assert.equal(result.classificationRuleApplication, "disabled_pending_authenticated_order_and_scope_verification");
});

test("G.O.(Ms.)No.105 amendment citation remains blocked without its authenticated copy", () => {
  const result = buildNathamInvestigation(baseInput({
    go221Cited: true,
    officialGoCopyPresent: true,
    go105AmendmentCited: true,
    officialGo105CopyPresent: false,
    chennaiAreaApplicability: "post_2018_added_chennai_area"
  }));
  assert.ok(result.findings.some((item) => item.code === "GO105_AMENDMENT_COPY_MISSING"));
  assert.ok(result.findings.some((item) => item.code === "CHENNAI_NATHAM_ORDER_SCOPE_UNVERIFIED"));
  assert.ok(result.evidenceRequests.some((item) => item.code === "VERIFY_GO105_AMENDMENT"));
});

test("a reported old-Chennai exclusion is not treated as verified without an authenticated amendment", () => {
  const result = buildNathamInvestigation(baseInput({
    go221Cited: true,
    officialGoCopyPresent: true,
    chennaiAreaApplicability: "old_chennai_district_exempt_area",
    officialGo105CopyPresent: false
  }));
  assert.ok(result.findings.some((item) => item.code === "CHENNAI_NATHAM_ORDER_SCOPE_UNVERIFIED"));
  assert.equal(result.nathamOrderScope.verified, false);
});

test("an authenticated amendment copy still does not verify a parcel locality by itself", () => {
  const result = buildNathamInvestigation(baseInput({
    go221Cited: true,
    officialGoCopyPresent: true,
    officialGo105CopyPresent: true,
    chennaiAreaApplicability: "old_chennai_district_exempt_area"
  }));
  assert.equal(result.nathamOrderScope.verified, false);
  assert.equal(result.findings.some((item) => item.code === "CHENNAI_NATHAM_ORDER_SCOPE_UNVERIFIED"), false);
});

test("competing claims, court cases and stays trigger professional review", () => {
  const result = buildNathamInvestigation(baseInput({
    competingClaim: true,
    courtCasePresent: true,
    stayPresent: true
  }));
  assert.equal(result.status, "professional_review_required");
  assert.equal(result.holdPrivateTransactionOrOccupationAdvice, true);
  assert.ok(result.evidenceRequests.some((item) => item.code === "VERIFY_COMPLETE_LITIGATION_STATUS"));
});

test("incomplete parcel locator takes priority over downstream triage", () => {
  const result = buildNathamInvestigation(baseInput({
    district: undefined,
    village: undefined,
    publicUseReference: true
  }));
  assert.equal(result.status, "intake_incomplete");
  assert.deepEqual(result.locator.missing, ["district", "village"]);
});

test("raw classification text and source metadata are preserved without a title verdict", () => {
  const entry = {
    rawText: "நத்தம் புறம்போக்கு / Grama Natham",
    documentType: "natham_a_register",
    recordYear: 1987,
    columnOrRemark: "Classification",
    sourcePage: 2,
    sourceState: "original",
    issuingOffice: "Taluk Survey and Land Records Office"
  };
  const result = buildNathamInvestigation(baseInput({ classificationEntries: [entry] }));
  assert.deepEqual(result.classificationEntries, [entry]);
  assert.equal(Object.hasOwn(result, "titleVerdict"), false);
  assert.equal(Object.hasOwn(result, "purchaseSafetyScore"), false);
});

test("case owners and editors can save a Natham investigation with an immutable first revision", async () => {
  const { pool, statements, investigationId } = makeInvestigationPool({ role: "editor" });
  const response = await request(appWith(pool))
    .post(`/api/v1/cases/${caseId}/natham-investigation/`)
    .send({ title: "Gingee Natham review", input: baseInput() });

  assert.equal(response.status, 201);
  assert.equal(response.body.data.id, investigationId);
  assert.equal(response.body.data.revision, 1);
  assert.equal(response.body.data.title, "Gingee Natham review");
  assert.ok(statements.some((entry) => entry.sql.includes("INSERT INTO app.natham_investigation_revisions")));
  const audit = statements.find((entry) => entry.sql.includes("INSERT INTO app.audit_events"));
  assert.deepEqual(JSON.parse(audit.values[3]), {
    issue: "record_access",
    status: "ready_for_human_review",
    revision: 1,
    sourceFieldCount: 0
  });
  assert.equal(audit.values[3].includes("Grama Natham"), false);
  assert.equal(statements.at(-1).sql, "COMMIT");
});

test("Natham investigations link only the exact latest human-reviewed OCR field event", async () => {
  const sourceField = reviewedSourceField();
  const { pool, statements, investigationId } = makeInvestigationPool({
    role: "editor",
    sourceFields: [sourceField]
  });
  const response = await request(appWith(pool))
    .post(`/api/v1/cases/${caseId}/natham-investigation/`)
    .send({
      input: baseInput({ sourceFieldIds: [sourceFieldId] })
    });

  assert.equal(response.status, 201);
  const lookup = statements.find((entry) =>
    entry.sql.includes("FROM app.field_extractions field")
  );
  assert.deepEqual(lookup.values, [caseId, [sourceFieldId]]);
  assert.match(lookup.sql, /review.action IN \('confirmed', 'corrected'\)/);
  assert.match(lookup.sql, /version.malware_scan_status = 'clean'/);
  assert.match(lookup.sql, /version.lifecycle_status = 'available'/);

  const snapshot = statements.find((entry) =>
    entry.sql.includes("INSERT INTO app.natham_investigations")
  );
  assert.deepEqual(JSON.parse(snapshot.values[5]).sourceFieldIds, [sourceFieldId]);
  assert.equal(JSON.stringify(JSON.parse(snapshot.values[5])).includes("natham-a-register.pdf"), false);

  const link = statements.find((entry) =>
    entry.sql.includes("INSERT INTO app.natham_investigation_field_sources")
  );
  assert.deepEqual(link.values, [
    investigationId,
    1,
    sourceFieldId,
    sourceReviewEventId
  ]);
  assert.equal(statements.at(-1).sql, "COMMIT");
});

test("Natham refuses OCR fields that are not currently confirmed or corrected", async () => {
  const { pool, statements } = makeInvestigationPool({ sourceFields: [] });
  const response = await request(appWith(pool))
    .post(`/api/v1/cases/${caseId}/natham-investigation/`)
    .send({ input: baseInput({ sourceFieldIds: [sourceFieldId] }) });

  assert.equal(response.status, 422);
  assert.equal(response.body.error.code, "SOURCE_FIELD_REVIEW_REQUIRED");
  assert.equal(
    statements.some((entry) => entry.sql.includes("INSERT INTO app.natham_investigations")),
    false
  );
  assert.equal(statements.at(-1).sql, "ROLLBACK");
});

test("Natham source field identifiers must be unique", async () => {
  const pool = {
    connect: async () => {
      throw new Error("Duplicate source identifiers must be rejected before database access.");
    }
  };
  const response = await request(appWith(pool))
    .post(`/api/v1/cases/${caseId}/natham-investigation/`)
    .send({
      input: baseInput({ sourceFieldIds: [sourceFieldId, sourceFieldId] })
    });

  assert.equal(response.status, 400);
  assert.equal(response.body.error.code, "VALIDATION_ERROR");
});

test("viewers and non-members cannot create a Natham investigation", async () => {
  const viewer = makeInvestigationPool({ role: "viewer" });
  const denied = await request(appWith(viewer.pool))
    .post(`/api/v1/cases/${caseId}/natham-investigation/`)
    .send({ input: baseInput() });
  assert.equal(denied.status, 403);
  assert.equal(viewer.statements.some((entry) => entry.sql.includes("INSERT INTO app.natham_investigations")), false);

  const outsider = makeInvestigationPool({ member: false });
  const hidden = await request(appWith(outsider.pool))
    .post(`/api/v1/cases/${caseId}/natham-investigation/`)
    .send({ input: baseInput() });
  assert.equal(hidden.status, 404);
  assert.equal(outsider.statements.some((entry) => entry.sql.includes("INSERT INTO app.natham_investigations")), false);
});

test("case members can list and read saved Natham investigation revisions and source fields", async () => {
  const { pool, investigationId } = makeInvestigationPool({
    role: "viewer",
    currentVersion: 3,
    sourceFields: [reviewedSourceField()]
  });
  const list = await request(appWith(pool))
    .get(`/api/v1/cases/${caseId}/natham-investigation/`);
  assert.equal(list.status, 200);
  assert.equal(list.body.data[0].revision, 3);

  const detail = await request(appWith(pool))
    .get(`/api/v1/cases/${caseId}/natham-investigation/${investigationId}`);
  assert.equal(detail.status, 200);
  assert.equal(detail.body.data.input.district, "Villupuram");
  assert.equal(detail.body.data.result.schemaVersion, "natham-investigation-v1");
  assert.equal(detail.body.data.history[0].revision, 3);
  assert.equal(detail.body.data.sourceFields[0].fieldExtractionId, sourceFieldId);
  assert.equal(detail.body.data.sourceFields[0].reviewEventId, sourceReviewEventId);
  assert.equal(detail.body.data.sourceFields[0].reviewedValue.value, "142/3A");
});

test("owner/editor updates append a new Natham revision using optimistic concurrency", async () => {
  const { pool, statements, investigationId } = makeInvestigationPool({ role: "owner", currentVersion: 1 });
  const response = await request(appWith(pool))
    .patch(`/api/v1/cases/${caseId}/natham-investigation/${investigationId}`)
    .send({
      expectedVersion: 1,
      title: "Updated Natham review",
      input: baseInput({ onlineRecordResult: "no_result" })
    });

  assert.equal(response.status, 200);
  assert.equal(response.body.data.revision, 2);
  assert.equal(response.body.data.title, "Updated Natham review");
  const revision = statements.find((entry) => entry.sql.includes("INSERT INTO app.natham_investigation_revisions"));
  assert.equal(revision.values[1], 2);
  assert.ok(statements.some((entry) => entry.sql.includes("UPDATE app.natham_investigations")));
  assert.equal(statements.at(-1).sql, "COMMIT");
});

test("Natham updates append source links to the exact new revision", async () => {
  const { pool, statements, investigationId } = makeInvestigationPool({
    role: "owner",
    currentVersion: 1,
    sourceFields: [reviewedSourceField()]
  });
  const response = await request(appWith(pool))
    .patch(`/api/v1/cases/${caseId}/natham-investigation/${investigationId}`)
    .send({
      expectedVersion: 1,
      input: baseInput({ sourceFieldIds: [sourceFieldId] })
    });

  assert.equal(response.status, 200);
  assert.equal(response.body.data.revision, 2);
  const link = statements.find((entry) =>
    entry.sql.includes("INSERT INTO app.natham_investigation_field_sources")
  );
  assert.deepEqual(link.values, [
    investigationId,
    2,
    sourceFieldId,
    sourceReviewEventId
  ]);
});

test("stale Natham investigation updates return a version conflict without writing", async () => {
  const { pool, statements, investigationId } = makeInvestigationPool({ currentVersion: 2 });
  const response = await request(appWith(pool))
    .patch(`/api/v1/cases/${caseId}/natham-investigation/${investigationId}`)
    .send({ expectedVersion: 1, input: baseInput() });

  assert.equal(response.status, 409);
  assert.equal(response.body.error.code, "VERSION_CONFLICT");
  assert.equal(response.body.error.currentVersion, 2);
  assert.equal(statements.some((entry) => entry.sql.includes("UPDATE app.natham_investigations")), false);
  assert.equal(statements.at(-1).sql, "ROLLBACK");
});

test("reviewers cannot change a saved Natham investigation input", async () => {
  const { pool, statements, investigationId } = makeInvestigationPool({ role: "reviewer" });
  const response = await request(appWith(pool))
    .patch(`/api/v1/cases/${caseId}/natham-investigation/${investigationId}`)
    .send({ expectedVersion: 1, input: baseInput() });

  assert.equal(response.status, 403);
  assert.equal(statements.some((entry) => entry.sql.includes("UPDATE app.natham_investigations")), false);
  assert.equal(statements.at(-1).sql, "ROLLBACK");
});

test("Natham triage endpoint requires active case membership and returns a stateless evidence plan", async () => {
  const pool = {
    query: async (_sql, values) => {
      assert.deepEqual(values, [caseId, userId]);
      return { rowCount: 1, rows: [{ "?column?": 1 }] };
    }
  };
  const response = await request(appWith(pool))
    .post(`/api/v1/cases/${caseId}/natham-investigation/triage`)
    .send(baseInput({ onlineRecordResult: "no_result" }));

  assert.equal(response.status, 200);
  assert.equal(response.body.data.schemaVersion, "natham-investigation-v1");
  assert.equal(response.body.data.status, "evidence_collection");
  assert.ok(response.body.data.findings.some((item) => item.code === "ONLINE_SEARCH_NO_RESULT"));
});

test("Natham preview returns the exact reviewed OCR sources selected for the evidence plan", async () => {
  const sourceField = reviewedSourceField({ reviewAction: "corrected" });
  const { pool } = makeInvestigationPool({
    role: "reviewer",
    sourceFields: [sourceField]
  });
  const response = await request(appWith(pool))
    .post(`/api/v1/cases/${caseId}/natham-investigation/triage`)
    .send(baseInput({ sourceFieldIds: [sourceFieldId] }));

  assert.equal(response.status, 200);
  assert.equal(response.body.data.sourceFields.length, 1);
  assert.equal(response.body.data.sourceFields[0].fieldExtractionId, sourceFieldId);
  assert.equal(response.body.data.sourceFields[0].reviewAction, "corrected");
});

test("non-members cannot run Natham triage for another case", async () => {
  const response = await request(appWith({
    query: async () => ({ rowCount: 0, rows: [] })
  })).post(`/api/v1/cases/${caseId}/natham-investigation/triage`).send(baseInput());

  assert.equal(response.status, 404);
  assert.equal(response.body.error.code, "NOT_FOUND");
});

test("Natham triage rejects unknown input fields", async () => {
  const pool = { query: async () => { throw new Error("Invalid input must not query membership."); } };
  const response = await request(appWith(pool))
    .post(`/api/v1/cases/${caseId}/natham-investigation/triage`)
    .send({ ...baseInput(), titleVerdict: "safe" });

  assert.equal(response.status, 400);
  assert.equal(response.body.error.code, "VALIDATION_ERROR");
});

test("Natham triage fails closed when OIDC is not configured", async () => {
  const response = await request(createApp({
    config, pool: { query: async () => ({ rows: [] }) }, logger
  })).post(`/api/v1/cases/${caseId}/natham-investigation/triage`).send(baseInput());

  assert.equal(response.status, 503);
  assert.equal(response.body.error.code, "AUTHENTICATION_NOT_CONFIGURED");
});