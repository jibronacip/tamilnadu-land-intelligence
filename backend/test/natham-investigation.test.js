import test from "node:test";
import assert from "node:assert/strict";
import pino from "pino";
import request from "supertest";
import { createApp } from "../src/app.js";
import { buildNathamInvestigation } from "../src/domain/natham-investigation.js";

const caseId = "a6e8c3e1-04e6-49e0-9c4d-1d55d1a4a911";
const userId = "6b8c18c0-7b9e-4c1b-8f14-9d67a4d8a8a1";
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
