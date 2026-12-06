# Natham investigation triage API

## Endpoints

Preview without saving:

`POST /api/v1/cases/:caseId/natham-investigation/triage`

Save a new case investigation:

`POST /api/v1/cases/:caseId/natham-investigation/`

List saved investigations:

`GET /api/v1/cases/:caseId/natham-investigation/`

Read one investigation and its revision history:

`GET /api/v1/cases/:caseId/natham-investigation/:investigationId`

Update an investigation using optimistic concurrency:

`PATCH /api/v1/cases/:caseId/natham-investigation/:investigationId`

All endpoints require an authenticated user with active case membership.
All case members may preview and read. Only owners and editors may create or
update saved investigations. Reviewers and viewers are read-only for this
workspace.

The saved workflow stores a private input snapshot and generated evidence plan
in the case database. Each create/update appends an immutable revision. The
metadata-only audit event records issue, status, revision and source-field
count, not raw classification text, parcel identifiers or search details.
Investigation revisions and their source-field links are immutable. Direct
investigation deletion is blocked; approved parent-case deletion cascades
through investigation, revision and source-link records.

A revision may link up to 50 OCR fields using `sourceFieldIds`. The API
resolves each ID inside the same case and accepts it only when the document is
available, malware-clean, its extraction run succeeded or partially succeeded,
and its latest review event is `confirmed` or `corrected`. The link stores the
exact field and review-event IDs. The detail endpoint returns the linked field's
raw text, reviewed value, page, document version and OCR engine metadata.
Document deletion cascades remove the links. Natham snapshots retain only the
field IDs, not a second copy of document text.

Updates require `expectedVersion`. A stale version returns HTTP 409 with the
current version. The client must reload before retrying.

These endpoints do not create a legal opinion, mutate parcel records, submit a
filing, or independently verify supplied evidence.

## Input

The request captures:

- `sourceFieldIds` for up to 50 exact OCR field IDs already confirmed or corrected by a case reviewer.
- District, taluk, village and locality type.
- Exact land-classification text, document type, record year, column/remark,
  source page, source state, issuing office and source reference where known.
- Raw parcel identifiers with their source document and identifier system.
- Online search service, search timestamp and exact identifiers used, when a
  search result is supplied.
- Records reported as available.
- The issue being investigated and evidence states such as online no-result,
  missing holder, reported patta, possible public-use reference, conditional
  order, official correlation, G.O.Ms.No.221 citation, the reported 2024
  G.O.(Ms.)No.105 amendment and litigation.
- For a cited Natham nomenclature order, the reported Chennai applicability
  category: outside Chennai, old-Chennai exclusion area, post-2018-added
  Chennai Revenue District area, or unknown. The caller's category is not
  treated as verified.

Raw classification text and identifier values are preserved. Do not normalize
or translate the source text before sending it. Use `classificationEntries`
objects to retain the raw text and source metadata. Use `onlineSearch` to
capture `serviceName`, offset-aware `searchedAt`, and `identifiersUsed`.
A no-result without search metadata triggers a request to record the search
scope.

## Output

The endpoint returns:

- Intake status: `intake_incomplete`, `evidence_collection`,
  `professional_review_required` or `ready_for_human_review`.
- Parcel locator completeness.
- Findings with stable codes and severity.
- Conditional evidence requests and practical next steps.
- Questions to identify the correct record custodian and competent authority.
- A flag to hold private-transaction or occupation guidance when a critical
  public-use, assignment, competing-claim or litigation issue is reported.

The status is an evidence-routing state. It is not a title score or a finding
that a parcel is legally safe or unsafe. Reported patta, tax-receipt, official
correlation and official GO evidence are also inferred from the supplied
`recordsAvailable` inventory to reduce inconsistent flag combinations.
The response keeps `classificationRuleApplication` disabled until the
authenticated 2023 order, the 2024 amendment and exact locality applicability
are verified.

## Guardrails

The rules are grounded in the Natham investigation research module. They do not
apply a classification table from G.O.Ms.No.221. A reproduced copy of
G.O.Ms.No.221 dated 4 May 2023 was found on the Tamil Nadu Revenue Officers'
Association website, not on a government domain. A 2024 copy of
G.O.(Ms.)No.105 dated 13 March 2024 was found on Scribd, not on a government
domain. The authenticated copies and Annexure I are still required before
implementing the operative table or territorial scope.

The triage logic:

- Distinguishes an online no-result from absence of a manual record.
- Treats an A-Register/Chitta difference as a record inconsistency.
- Requires official correlation before linking old survey and urban
  ward/block/town-survey identifiers.
- Does not treat a patta or tax receipt alone as conclusive title.
- Escalates possible public-use land, assignment/classification conflicts,
  competing claims and court/stay matters for professional review.
- Preserves raw Tamil/English classification text and source metadata.
- Does not declare ownership, encroachment, fraud, transferability or
  purchase safety.

The endpoint returns suggested evidence requests, not a mandatory universal
document checklist. The relevant record set depends on the exact parcel,
record system, date and issue.

## Current limitations

- Triage input is supplied by the caller. The endpoint does not inspect uploaded
  documents, generate OCR, or independently verify a portal search.
- Selected reviewed OCR fields are linked to the saved investigation revision.
  Classification entries are still entered by the caller; the API does not
  automatically map extracted values into legal or administrative fields.
- It does not select a specific officer or statutory appeal forum. It asks the
  product/user to identify the original record custodian and competent
  authority from the parcel's jurisdiction and the source order.
- The reproduced G.O.(Ms.)No.105 text appears to replace the blanket "except
  Chennai City" wording in G.O.Ms.No.221 with an exclusion for the old Chennai
  District before 4 January 2018, identified as 10 taluks and 55 villages in
  Annexure I. The list has not been authenticated or encoded.
- The rule set is an initial deterministic implementation of the eight
  Natham acceptance scenarios. It needs review against more synthetic cases
  before any wider legal-administrative use.