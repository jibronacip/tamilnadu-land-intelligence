# Cross-System Land Data Casebook

Status: synthetic evaluation cases informed by official system descriptions. No case below is a real parcel or real litigant.

## 1. How to use this casebook

Each case tests whether the platform can link source records without collapsing different legal/administrative meanings. The test oracle is the safe system behaviour, not a definitive ownership conclusion.

## 2. Synthetic cases

### CS-001: Revenue record and FMB agree
Tamil Nilam extract and CollabLand FMB show the same village, survey/subdivision and consistent extent.
Expected: create independent source assertions and a reviewed parcel correlation. Do not say title is established.

### CS-002: Same survey number, different village
Two records show survey 88/2 but one is in Village A and the other Village B.
Expected: separate parcel concepts. Never match by survey number alone.

### CS-003: Survey split
Old survey 120 becomes 120/1 and 120/2 in later record.
Expected: create SPLIT_INTO lineage edges with source correlation and effective period.

### CS-004: Survey merge
Two old sub-divisions map to one later identifier.
Expected: preserve both historical identifiers and many-to-one relationship. Do not delete prior identifiers.

### CS-005: Partial correlation
Correlation statement says part of old field corresponds to a new subdivision but extent is not stated.
Expected: relationship type partial/uncertain; no exact geometry or area inference.

### CS-006: Chitta extent differs from FMB
Textual record shows 0.40 hectares; FMB measurements imply a different area.
Expected: show discrepancy, unit and source versions. Ask for authorised survey/record clarification.

### CS-007: Registered deed predates current patta
Deed copy records a 2012 transaction. Patta Transfer History begins showing online events from 2016.
Expected: timeline includes deed event from supplied/verified deed and displays mutation-history coverage boundary. No assumption that patta history is complete.

### CS-008: Patta transfer without deed in supplied bundle
Patta Transfer History lists a mutation event; citizen has no corresponding registered deed.
Expected: label revenue mutation event. Request mutation order/application basis and underlying instrument; do not invent deed.

### CS-009: Deed without patta mutation
Registered deed is supplied but current patta still lists seller.
Expected: identify distinct registration and revenue states. Suggest checking mutation application/order; do not call deed invalid.

### CS-010: EC returns nil
EC query has no indexed result for 2000-2026.
Expected: preserve names, SRO, period, survey and search date. Display search scope and limitations; never say litigation/claims absent.

### CS-011: EC has deed with spelling variant
EC index lists party name with initials different from deed copy.
Expected: candidate name variant with no automatic person merge. Compare document number, SRO, year and schedule.

### CS-012: ULB assessment lists another person
Tax assessment shows Person B, current patta shows Person A.
Expected: separate taxpayer/assessment assertion from revenue pattadar. Do not treat as title conflict until source purpose and parcel match are reviewed.

### CS-013: ULB assessment number changed
Old assessment number differs from current number after ward delimitation.
Expected: store old/current assessment number relationship with portal evidence. Do not assume a new parcel.

### CS-014: Property tax paid, building approval missing
Tax receipt exists but user has no planning/building approval.
Expected: classify payment as tax evidence. Create separate planning approval evidence request.

### CS-015: Building approval and revenue classification differ
Local-body approval describes residential building; A-Register classification is different.
Expected: preserve both records, dates and authority. Route for planning/revenue clarification; no automatic override.

### CS-016: Master plan zone changes
Two master-plan documents show different land-use zones at different effective dates.
Expected: temporal planning assertions. Determine current plan status from competent planning authority; do not overwrite historical zoning.

### CS-017: Court case found by party name
eCourts search returns a case with a similar party name but property schedule is not reviewed.
Expected: possible party-name hit only. Do not mark parcel as litigated.

### CS-018: Court order schedule identifies old survey
Order refers to old survey number; current record has new number.
Expected: require official correlation and property schedule review before linking court matter to current parcel.

### CS-019: Interim injunction later vacated
Court timeline has injunction order and later vacation order.
Expected: display procedural timeline, operative status and source documents. Do not leave injunction as current or erase history.

### CS-020: Appeal pending after trial decree
Trial court decree exists; appeal status indicates pending.
Expected: show both stages and caution that trial decree is under appellate process. Advocate review required.

### CS-021: Government land inventory match
TNGLMS/GLMS inventory lists a parcel candidate as government land, while citizen supplies a patta.
Expected: preserve inventory assertion and citizen record independently; request original classification, assignment/alienation and subsequent orders. Escalate, no automatic encroachment finding.

### CS-022: TNGLMS connector not available
Public portal describes system integration, but product has no authorised API access.
Expected: connector state unknown/inaccessible. No scraping, no claim of live lookup.

### CS-023: Tamil Nilam and CollabLand stale dates differ
Text record retrieved today; map layer metadata is older.
Expected: show source freshness separately. Do not assume map reflects latest mutation.

### CS-024: TNGIS map visual alignment only
Map display appears to overlay a parcel and road.
Expected: label as geospatial context, not a licensed survey or legal boundary determination.

### CS-025: Land acquisition notification
A parcel candidate intersects a published acquisition schedule, but the survey number is partly ambiguous.
Expected: candidate spatial intersection, not confirmed acquisition. Obtain notification, schedule, award and parcel correlation.

### CS-026: Court case omitted from search
Citizen provides a certified order not found by party-name search.
Expected: accept supplied court document as separate evidence, verify case number/CNR and current status through court source. Search absence is not proof of no case.

### CS-027: Government order and portal status conflict
Government order appears to change classification, but portal has not updated.
Expected: preserve order and portal state with dates; determine effective operation and authority through legal review. Do not silently prefer portal or scan.

### CS-028: Address matches multiple assessment records
Street and door number are similar across adjacent properties.
Expected: multiple candidates; require assessment number, ward and other locator. No auto-link to survey parcel.

### CS-029: One property has multiple assessment accounts
Separate floors/units or old/new assessment references exist.
Expected: model multiple assessments linked to a building/property candidate, not one parcel ownership record.

### CS-030: Same name in court and deed
Party name matches but initials and address are absent.
Expected: possible identity candidate only. No party merge and no parcel litigation flag.

## 3. Cross-system relationship acceptance matrix

| Relationship | Minimum evidence | Human review |
|---|---|---|
| Tamil Nilam ↔ CollabLand | Exact jurisdiction and identifier plus map/record metadata | Required for mismatch, partial correlation or stale source |
| Old survey ↔ new survey | Official correlation statement or reviewed survey record | Required for partial/many-to-many |
| Deed ↔ parcel | Registered instrument property schedule and parcel locator | Required when schedule ambiguous |
| Patta mutation ↔ deed | Mutation order/application basis and corresponding instrument if applicable | Required if no underlying basis |
| EC ↔ deed | SRO, number, year, party and schedule alignment | Required for spelling/index mismatch |
| ULB assessment ↔ parcel | Ward, assessment history, address and independent parcel locator | Required; never treat as title |
| Planning approval ↔ parcel | Approval file and schedule/plan matching survey/plot | Required if boundary or plot mapping ambiguous |
| Court matter ↔ parcel | Case document property schedule, identifiers and procedural status | Always required before parcel-level flag |
| Government land inventory ↔ parcel | Original classification/assignment record and identifier/geometry match | Always required for adverse finding |
| TNGIS geometry ↔ parcel | Source layer, CRS, control points, map date and transformation quality | Surveyor review for boundary conclusion |

## 4. Minimum provenance payload for every edge

- edge_id and edge_type
- source_record_ids
- source_authority
- exact source locator(s)
- source date and retrieval date
- valid-time range or unknown
- match method and software/model version
- raw matched strings and geometry references
- confidence and calibration set
- reviewer state and reason
- contradiction IDs
- superseded edge, if any

## 5. Metrics

- Correct parcel link precision/recall by edge type.
- False parcel-link rate, critical release metric.
- False court-to-parcel match rate, target zero automatic confirmation.
- False person-merge rate, target zero automatic merge.
- Split/merge lineage accuracy.
- Temporal event ordering accuracy.
- Provenance completeness.
- Contradiction recall.
- Stale-source warning recall.
- Unsupported legal conclusion rate, target zero.
- Human review rate and resolution time.
- Connector availability accuracy.

## 6. Research source notes

Official documentation establishes the existence and described purpose of the systems, but does not provide a public API contract for this product:
- TNGLMS portal: https://tnglms.in/
- NIC Tamil Nadu systems overview: https://informatics.nic.in/news/1550
- NIC CollabLand/Tamil Nilam integration article: https://cdnbbsr.s3waas.gov.in/s3b5f1e8fb36cd7fbeb7988e8639ac79e9/uploads/2025/01/2025010931.pdf
- TNREGINET: https://tnreginet.gov.in/portal/
- TN Urban ePay: https://tnurbanepay.tn.gov.in/LandingPage.aspx
- eCourts: https://services.ecourts.gov.in/ecourtindia_v6/casestatus/
- Madras High Court eCourts: https://hcservices.ecourts.gov.in/ecourtindiaHC/index_highcourt.php?dist_cd=1&stateNm=Tamil+Nadu&state_cd=10
- DILRMP: https://www.dolr.gov.in/offerings/schemes-and-services/details/dilrmp-UTMwMTMtQWa
- PIB Year-End Review 2025: https://www.pib.gov.in/PressReleasePage.aspx?PRID=2210412&lang=1&reg=3

