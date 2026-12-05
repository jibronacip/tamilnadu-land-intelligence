# Natham investigation triage API

## Endpoint

`POST /api/v1/cases/:caseId/natham-investigation/triage`

Requires an authenticated user with active membership in the case. The endpoint
is stateless. It does not create a legal opinion, mutate parcel records, submit
a filing, or store the supplied evidence inventory.

## Input

The request captures:

- District, taluk, village and locality type.
- Exact land-classification text, document type, record year, column/remark,
  source page, source state, issuing office and source reference where known.
- Raw parcel identifiers with their source document and identifier system.
- Online search service, search timestamp and exact identifiers used, when a
  search result is supplied.
- Records reported as available.
- The issue being investigated and evidence states such as online no-result,
  missing holder, reported patta, possible public-use reference, conditional
  order, official correlation, G.O.Ms.No.221 citation and litigation.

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

## Guardrails

The rules are grounded in the Natham investigation research module. They do not
apply a classification table from G.O.Ms.No.221. The authenticated official
order is still required before implementing its operative table.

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
  documents or independently verify a portal search.
- It does not persist the triage result or evidence inventory.
- It does not select a specific officer or statutory appeal forum. It asks the
  product/user to identify the original record custodian and competent
  authority from the parcel's jurisdiction and the source order.
- The rule set is an initial deterministic implementation of the eight
  Natham acceptance scenarios. It needs review against more synthetic cases
  before any wider legal-administrative use.
