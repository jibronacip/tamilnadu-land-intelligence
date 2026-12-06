const URBAN_IDENTIFIER_SYSTEMS = new Set(["ward", "block", "town_survey"]);

function addRequest(requests, code, records, reason) {
  if (!requests.some((request) => request.code === code)) {
    requests.push({ code, records, reason });
  }
}

export function buildNathamInvestigation(input) {
  const findings = [];
  const evidenceRequests = [];
  const nextSteps = [];
  const missingLocator = ["district", "taluk", "village"].filter((key) => !input[key]);
  const hasPatta = input.pattaPresent || input.recordsAvailable.includes("natham_patta");
  const taxReceiptOnly = input.taxReceiptOnly ||
    (input.recordsAvailable.length === 1 && input.recordsAvailable[0] === "tax_receipt");
  const officialCorrelationPresent = input.officialCorrelationPresent ||
    input.recordsAvailable.includes("official_correlation_statement");
  const officialGoCopyPresent = input.officialGoCopyPresent ||
    input.recordsAvailable.includes("go221_copy");
  const officialGo105CopyPresent = input.officialGo105CopyPresent ||
    input.recordsAvailable.includes("go105_amendment_copy");
  const nathamOrderReferenced = input.go221Cited || input.go105AmendmentCited;
  const hasUrbanIdentifiers =
    ["town", "municipality", "corporation", "chennai_city"].includes(input.localityType) ||
    input.identifiers.some((identifier) => URBAN_IDENTIFIER_SYSTEMS.has(identifier.system));

  if (input.onlineRecordResult === "no_result") {
    findings.push({
      code: "ONLINE_SEARCH_NO_RESULT",
      severity: "information",
      message: input.onlineSearch
        ? "The supplied search details report no result within the stated service, date and identifiers. This does not establish that an underlying manual or departmental record is absent."
        : "The caller reports an online no-result, but the service, search date and identifiers have not been recorded. This does not establish that an underlying manual or departmental record is absent."
    });
    if (!input.onlineSearch) {
      addRequest(evidenceRequests, "RECORD_ONLINE_SEARCH_SCOPE",
        ["portal/service name", "search date", "exact identifiers and locality used", "search response or acknowledgement"],
        "Record the search scope before treating the no-result as evidence about portal coverage.");
    }
    addRequest(evidenceRequests, "CHECK_MANUAL_RECORD_CUSTODY",
      ["original/current Natham A-Register", "Natham Chitta, if maintained", "certified extract or record-search response"],
      "Confirm portal coverage for this land category and locality, then identify the office holding the underlying record.");
  }

  if (input.onlineRecordResult === "service_not_supported") {
    findings.push({
      code: "ONLINE_SERVICE_COVERAGE_UNCONFIRMED",
      severity: "information",
      message: "The selected online service does not confirm coverage for this parcel or record category."
    });
    addRequest(evidenceRequests, "CONFIRM_SERVICE_COVERAGE",
      ["portal search scope", "department response", "physical record-custody details"],
      "Record the service, search date, identifiers used and any response about coverage.");
  }

  if (input.aRegisterHolder === "present" && input.chittaHolder === "missing") {
    findings.push({
      code: "NATHAM_REGISTER_HOLDER_MISMATCH",
      severity: "warning",
      message: "The supplied A-Register information records a holder while the supplied Chitta information does not. This is a record inconsistency, not a finding about whether a person has rights."
    });
    addRequest(evidenceRequests, "VERIFY_NATHAM_HOLDER_ENTRY",
      ["original/manual A-Register entry", "digitised A-Register extract", "Chitta or equivalent record, if maintained", "underlying settlement/ownership entry"],
      "Compare the source records, record dates and exact survey/patta identifiers.");
  }

  if (input.publicUseReference) {
    findings.push({
      code: "PUBLIC_USE_REFERENCE_REQUIRES_REVIEW",
      severity: "critical",
      message: "A supplied record or description refers to possible public use. Verify the exact source, custodial department, current ground use, boundaries and applicable orders before drawing any conclusion."
    });
    addRequest(evidenceRequests, "VERIFY_PUBLIC_USE_RECORD",
      ["original classification/settlement record", "FMB or applicable sketch/map", "custodial department record", "current-use evidence", "relevant orders"],
      "A single portal label or private claim is not enough to resolve a public-use conflict.");
  }

  if (input.governmentClassificationClaim && hasPatta) {
    findings.push({
      code: "CLASSIFICATION_AND_PATTA_CONFLICT",
      severity: "critical",
      message: "A government-classification claim and a patta are both reported. Their dates, source records, issuing authority and legal basis need review. Neither label resolves the conflict by itself."
    });
    addRequest(evidenceRequests, "VERIFY_SETTLEMENT_AND_ASSIGNMENT_CHAIN",
      ["original settlement/classification entry", "assignment or alienation order, if any", "patta and its conditions", "subsequent correction or cancellation orders"],
      "Establish which authority issued each record and whether conditions or later orders apply.");
  }

  if (input.conditionalOrderPresent) {
    findings.push({
      code: "CONDITIONAL_ORDER_TERMS_UNREVIEWED",
      severity: "warning",
      message: "A conditional patta or assignment order is reported. Its exact conditions, dates, compliance and later orders must be checked."
    });
    addRequest(evidenceRequests, "REVIEW_CONDITIONAL_ORDER",
      ["complete signed order", "conditions and schedules", "compliance or release records", "later modification/cancellation orders"],
      "Do not infer transferability from the existence of a patta alone.");
  }

  if (hasUrbanIdentifiers && !officialCorrelationPresent) {
    findings.push({
      code: "URBAN_IDENTIFIER_CORRELATION_MISSING",
      severity: "warning",
      message: "Urban ward/block/town-survey identifiers appear alongside other land identifiers, but no official correlation evidence is reported. Do not assume the identifiers refer to the same parcel."
    });
    addRequest(evidenceRequests, "OBTAIN_OFFICIAL_IDENTIFIER_CORRELATION",
      ["official old-to-new survey correlation statement", "town-survey/ward/block record", "relevant FMB or town-survey sketch"],
      "Preserve each identifier as recorded and link them only through an official source.");
  }

  if (taxReceiptOnly) {
    findings.push({
      code: "TAX_RECEIPT_ONLY",
      severity: "warning",
      message: "The reported evidence is limited to a property-tax receipt. Tax assessment or payment is supporting local-body evidence, not proof of title or parcel identity."
    });
    addRequest(evidenceRequests, "OBTAIN_PRIMARY_PROPERTY_RECORDS",
      ["registered instrument and available parent documents", "revenue/settlement extract applicable to the land category", "survey record or official parcel correlation"],
      "Use the tax receipt to identify the assessment and local body, not to infer ownership.");
  }

  if (hasPatta && !input.recordsAvailable.includes("registered_deed") &&
      !input.recordsAvailable.includes("settlement_or_assignment_order")) {
    findings.push({
      code: "PATTA_WITHOUT_UNDERLYING_CHAIN",
      severity: "warning",
      message: "A patta is reported without a registered instrument or underlying settlement/assignment order in the supplied evidence inventory. A patta entry alone is not a conclusive civil-title determination."
    });
    addRequest(evidenceRequests, "TRACE_UNDERLYING_RIGHTS_RECORDS",
      ["registered instrument and available parent documents", "settlement/assignment order, if applicable", "patta issue and transfer history", "relevant correction or appeal orders"],
      "Identify the source and legal basis of the patta entry before interpreting it.");
  }

  if (nathamOrderReferenced && !officialGoCopyPresent) {
    findings.push({
      code: "GO221_OFFICIAL_COPY_MISSING",
      severity: "warning",
      message: "G.O.Ms.No.221 dated 4 May 2023 is referenced, but an authenticated government copy is not reported. Do not apply its classification table from an association or third-party reproduction."
    });
    addRequest(evidenceRequests, "VERIFY_GO221_OFFICIAL_SOURCE",
      ["authenticated Government Order", "effective date and applicability", "exact source classification entry and record year"],
      "Confirm the operative text and applicability with an official Tamil Nadu source before encoding or applying the order.");
  }

  if (input.go105AmendmentCited && !officialGo105CopyPresent) {
    findings.push({
      code: "GO105_AMENDMENT_COPY_MISSING",
      severity: "warning",
      message: "G.O.(Ms.)No.105 dated 13 March 2024 is cited as an amendment to G.O.Ms.No.221, but only a non-government reproduction was located in this research pass. Its amendment text and Annexure I must be authenticated before use."
    });
    addRequest(evidenceRequests, "VERIFY_GO105_AMENDMENT",
      ["authenticated G.O.(Ms.)No.105 dated 13 March 2024", "complete Annexure I", "official pre-2018 Chennai District boundary/locality reference"],
      "Verify the amendment's exact territorial scope and annexure from the issuing department before deciding whether G.O.Ms.No.221 applies.");
  }

  if (nathamOrderReferenced && input.chennaiAreaApplicability !== "outside_chennai" &&
      (input.chennaiAreaApplicability === "unknown" || !officialGo105CopyPresent)) {
    findings.push({
      code: "CHENNAI_NATHAM_ORDER_SCOPE_UNVERIFIED",
      severity: "warning",
      message: "The territorial scope of the Natham nomenclature order is not verified. A reproduced 2024 amendment appears to replace the broad 'except Chennai City' wording with an exclusion for the old Chennai District before 4 January 2018, listed in Annexure I as 10 taluks and 55 villages. Do not apply this boundary without an authenticated amendment and exact locality match."
    });
    addRequest(evidenceRequests, "VERIFY_CHENNAI_NATHAM_ORDER_SCOPE",
      ["authenticated G.O.(Ms.)No.105 dated 13 March 2024", "Annexure I with all 10 taluks and 55 villages", "official revenue-village/taluk identity and boundary record"],
      "Confirm whether the exact locality falls inside the old-Chennai exclusion or a later-added Chennai Revenue District area.");
  }

  if (input.competingClaim || input.courtCasePresent || input.stayPresent) {
    findings.push({
      code: "CONTESTED_RIGHTS_OR_LITIGATION",
      severity: "critical",
      message: "A competing claim, court case or stay is reported. Preserve the complete procedural record and obtain case-specific professional review. The platform does not determine title or the effect of an order."
    });
    addRequest(evidenceRequests, "VERIFY_COMPLETE_LITIGATION_STATUS",
      ["complete plaint/claim and property schedule, if available", "all interim and final orders", "appeal and stay/vacation status", "service and hearing dates"],
      "A case number or isolated order excerpt is not enough to establish the current procedural position.");
  }

  if (input.issue === "survey_boundary") {
    addRequest(evidenceRequests, "CHECK_SURVEY_EVIDENCE",
      ["FMB or applicable Natham/town-survey sketch", "subdivision proceedings", "official correlation statement, if identifiers changed"],
      "Separate record mismatch from a physical boundary dispute. Map overlays do not certify a boundary.");
  }

  if (input.issue === "patta_transfer") {
    addRequest(evidenceRequests, "CHECK_MUTATION_HISTORY",
      ["current patta/revenue extract", "underlying transfer or succession instrument", "prior application, notice and reasoned order"],
      "Identify the event and the office that issued the existing record before selecting a correction or mutation route.");
  }

  if (missingLocator.length > 0) {
    nextSteps.push("Complete the parcel locator. Confirm district, taluk, revenue village/locality and the identifiers shown on each source document.");
  }
  if (input.classificationEntries.length > 0) {
    nextSteps.push("Preserve each land-classification term exactly as written, with its document type, record year, column/remark, source page and source state. Do not convert a raw term into a legal classification automatically.");
  }
  if (input.identifiers.length > 0) {
    nextSteps.push("Compare identifiers source by source. Preserve raw spelling and punctuation; do not merge old survey, subdivision, ward, block or town-survey identifiers without official correlation.");
  }
  if (evidenceRequests.length > 0) {
    nextSteps.push("Collect only the records needed to resolve the listed gaps. Record the custodian, request date, acknowledgement and response for each departmental search.");
  }
  nextSteps.push("Keep extracted text, human-confirmed facts, official records and legal interpretation as separate evidence states.");
  nextSteps.push("Identify who maintains the original record, who issued the relevant patta/order and which authority has power over the specific record before routing a correction.");
  if (findings.some((finding) => finding.severity === "critical")) {
    nextSteps.push("Refer the public-use, assignment, competing-claim or litigation issue to a Tamil Nadu property advocate and the competent record-custody/revenue authority before advising a private transaction or occupation.");
  }

  const professionalReviewRequired = findings.some((finding) => finding.severity === "critical");
  const status = missingLocator.length > 0
    ? "intake_incomplete"
    : professionalReviewRequired
      ? "professional_review_required"
      : findings.length > 0
        ? "evidence_collection"
        : "ready_for_human_review";

  return {
    schemaVersion: "natham-investigation-v1",
    status,
    locator: {
      district: input.district ?? null,
      taluk: input.taluk ?? null,
      village: input.village ?? null,
      localityType: input.localityType,
      missing: missingLocator
    },
    issue: input.issue,
    onlineSearch: input.onlineSearch ?? null,
    classificationEntries: input.classificationEntries,
    nathamOrderScope: {
      reportedAreaCategory: input.chennaiAreaApplicability,
      verified: false
    },
    classificationRuleApplication: "disabled_pending_authenticated_order_and_scope_verification",
    findings,
    evidenceRequests,
    nextSteps,
    authorityQuestions: [
      "Who maintains the original record for this land category and locality?",
      "Who issued the relevant patta, assignment or settlement order?",
      "Which authority has statutory or delegated power to correct the specific record?",
      "Is the issue record accuracy, government assignment, survey boundary or civil title?"
    ],
    holdPrivateTransactionOrOccupationAdvice: professionalReviewRequired,
    safeguards: [
      "A missing online result does not establish that no manual or departmental record exists.",
      "A patta or tax receipt alone does not establish conclusive civil title.",
      "A raw classification term is not interpreted without the applicable authenticated source and record context.",
      "The 2024 amendment's old-Chennai territorial exclusion is not applied without its authenticated copy and exact Annexure I locality match.",
      "No title verdict, encroachment finding, fraud finding or purchase-safety score is produced."
    ],
    disclaimer: "This is an evidence-routing aid, not legal advice, title certification or a government determination. Verify current records and applicable rules with the competent authority and qualified professionals."
  };
}
