# Cross-System Land Evidence Graph

Status: architecture research, checked 2 December 2026. This is a product-side evidence model, not a claim that all Tamil Nadu government systems are currently integrated or accessible through public APIs.

## 1. Why an evidence graph

A land parcel appears in multiple administrative systems:
- Revenue textual records (Tamil Nilam)
- Spatial survey records and maps (CollabLand)
- Registration transactions and encumbrance indexes (STAR / TNREGINET)
- Urban local-body property-tax assessments
- Planning permission and land-use records
- Court case and order systems
- Government land inventory and litigation monitoring (TNGLMS / GLMS)

These systems describe different legal and administrative facts. They do not become one source of truth simply because a common survey number or address appears in each.

The product should connect source assertions while retaining the authority, purpose, time, locator, scope and limitations of each source.

## 2. What official system documentation establishes

### Tamil Nilam and CollabLand

NIC's 6 June 2025 report says:
- Tamil Nilam contains textual rural, Natham and urban land records.
- CollabLand manages spatial records.
- TNGIS georeferencing uses spatial maps from CollabLand and textual data from Tamil Nilam through API services.
- The Director of Survey and Settlement described Tamil Nilam as the state's authoritative land-record data source and said it is made available through APIs to multiple platforms.

A January 2025 NIC article describes CollabLand and web-based Tamil Nilam integration, including textual/spatial integration during mutation and public access to ownership details with cadastral maps.

Interpretation for this product: Tamil Nilam is the authoritative revenue-record source described by the state survey administration. That does not make it a conclusive civil title register. CollabLand supplies spatial survey evidence; map alignment and survey status remain separate facts.

### TN Government Land Management System (TNGLMS / GLMS)

The official portal describes a phased system. Its published first-phase scope lists data exchange with:
- Tamil Nilam (urban/rural)
- CollabLand
- STAR
- Property Tax Information System
- Court Case Monitoring System (CCMS)

It also lists government-land inventory, land information portal, analytics, court-case monitoring and external-system data sharing. The portal prioritises Tamil Nilam exchange and government-land inventory, and describes later phases for additional government-land processes.

The portal's stated objective includes linking RoR, cadastral maps, registered deeds/encumbrances, building records, property tax and land-related court cases. The portal page showed a 2 December 2026 update at research time.

Important limitation: a system scope page is not proof that every connector is operational, every record is populated, or every parcel is covered. The product must mark integration state as documented / announced / pilot / operationally verified / unavailable / unknown, with evidence and date.

### Registration and STAR

TNGLMS names STAR as an exchange system. TNREGINET is the public-facing Registration Department portal for citizen services such as EC and registration-related searches. These are not interchangeable data products:
- Registered instrument: record of an instrument registered by the Registration Department.
- EC: index/search result for registered transactions within specified parameters and period.
- Patta Transfer History: online revenue mutation events, reported for private lands from 2016 onwards.
- Current patta/chitta: current revenue registry entry.

A registered deed event does not automatically prove that the transferor had title. A patta mutation is not a registered conveyance. An EC is not a comprehensive list of every claim or dispute.

### Property tax and local-body records

The Commissionerate of Municipal Administration's TN Urban ePay portal supports property assessment search, old/current assessment numbers, owner name, address, tax calculation, assessment history, payments and grievances.

These records help establish a local body's tax assessment and payment history. They do not independently establish ownership, survey boundary, planning legality or title. Ward delimitation may change assessment numbers; the portal itself warns users to confirm owner name and assessment number before payment.

Planning permissions and land-use controls are another separate source family. Obtain them from the competent planning/local-body authority and preserve plan number, approval date, permitted use, conditions, expiry/status and parcel locator. Do not infer approval from tax assessment or a building's physical existence.

### Court records

The eCourts district portal permits case search by party name, case number and other case metadata, with party-name search requiring at least three characters and registration year. Madras High Court services expose case status and orders/judgments search options.

Court search is a discovery tool, not a complete litigation clearance:
- Names can be misspelled or abbreviated.
- A parcel may be described without modern survey identifiers.
- A dispute may be filed under a party name that differs from the current recorded name.
- Search coverage and indexing can be incomplete.
- An order's operative portion, subsequent appeal, stay, review or restoration status must be checked.

A search result must never be converted directly into a parcel-level litigation flag without reading the case record and matching parties, property schedule, survey identifiers, dates and procedural status.

## 3. System/source matrix

| System/source | Data domain | Primary locator | Evidence it contributes | Not proof of |
|---|---|---|---|---|
| Tamil Nilam | Revenue textual RoR | District/taluk/village/survey/subdivision or urban locator | Recorded revenue entry and mutation-related state | Conclusive civil title |
| CollabLand | Survey/spatial map | Survey/subdivision, village, map sheet | Cadastral geometry and survey representation | Current possession or title |
| TNGIS | Geospatial viewing / integration | Geospatial coordinates and linked land identifiers | Spatial context and georeferencing view | Survey certification or boundary demarcation |
| TNGLMS / GLMS | Government land inventory and cross-system land information | Government land parcel / administrative locator | Government land classification/inventory and linked information where populated | Final adjudication of disputed rights |
| STAR / TNREGINET | Registration | SRO, document number/year, parties, registration date, property schedule | Registered instrument and indexed transaction evidence | Transferor's title or all unregistered claims |
| Patta Transfer History | Revenue mutation history | Survey/subdivision | Online private-land patta transfer events from 2016 onwards, within service scope | Complete ownership chain |
| TN Urban ePay / ULB tax | Local-body tax assessment | ULB, assessment number, ward, street, door number | Tax assessment, dues and payments | Title, boundary or planning approval |
| Planning authority | Land use / planning permission | Planning application, plot/survey, local body | Zoning, layout/building approval and conditions | Ownership or lawful conveyance |
| eCourts district services | District/subordinate court cases | CNR, case number/year, party, court | Case metadata, orders and case history | Complete parcel litigation search |
| Madras High Court services | High Court cases/orders | Case number, party, neutral citation, date | Writ/appeal/order evidence | Complete lower-court or unindexed case coverage |
| Physical office / certified copy | Original/certified record | Record number, register, office, period | Custodian-confirmed record copy/inspection | Legal conclusion beyond record's scope |

## 4. Evidence graph: core objects

### Nodes
- ParcelConcept: product's evolving concept of a parcel, not an official identifier.
- ParcelIdentifier: exact identifier in a named system and time period.
- AdministrativeUnit: district, taluk, revenue village, town, ward, block, SRO, ULB.
- SourceRecord: immutable document, portal response or physical inspection.
- Assertion: one fact stated by a source, such as pattadar name, extent, classification or deed date.
- PartyMention: a name/role exactly as written in a source; not automatically a real-world identity.
- TransactionEvent: registered deed event or revenue mutation event, separately typed.
- SpatialArtifact: map, FMB, TSLR sketch, geometry, CRS and transformation metadata.
- CourtMatter: case metadata, parties, property schedule, orders and procedural events.
- TaxAssessment: ULB assessment, assessment number, owner-name field, property address and payment events.
- PlanningRecord: master-plan zone, land-use permission, layout/building approval and conditions.
- Authority: issuer, custodian or verifying authority.
- VerificationEvent: portal verification, digital-signature validation, QR resolution, certified-copy issue or physical inspection.
- RelationshipAssertion: typed, sourced relation between any two nodes.

### Edges
- IDENTIFIED_AS: alias/identifier relationship, not identity proof.
- CORRELATES_TO: old/new survey identifier correlation.
- SPLIT_INTO / MERGED_FROM: parcel lineage.
- RECORDED_IN: source record asserts a parcel/party/event.
- REGISTERED_BY: deed registered at SRO.
- MUTATED_BY: revenue transfer/mutation event.
- MAPS_TO: parcel identifier linked to a spatial feature.
- LOCATED_WITHIN: parcel to administrative unit.
- TAX_ASSESSED_AS: parcel/address association to ULB assessment, candidate unless independently verified.
- SUBJECT_OF: parcel/property schedule linked to court matter, only after evidence-based match.
- COVERED_BY: parcel associated with planning/zoning record, with date and source.
- VERIFIED_THROUGH: source record checked by verification event.
- CONTRADICTS: two assertions conflict under a defined comparison rule.
- SUPERSEDES: newer source/version supersedes earlier source for a specific administrative state, not all historical facts.

Every edge is itself an evidence-bearing object with provenance, temporal scope, match method, confidence and reviewer state. Do not store bare foreign-key links that erase why the relationship was accepted.

## 5. Time model

Use at least three times:
- valid_time: when the fact is stated to apply in the real/administrative world.
- observed_time: when the product retrieved or observed the source.
- recorded_time: when the issuing system recorded or published the fact, if known.

Do not substitute retrieval date for effective date. Preserve unknown and approximate dates. For a deed, registration date and execution date are separate. For patta, order date, mutation effective date and portal retrieval date are separate. For a court matter, filing, order, pronouncement, upload and subsequent stay dates are distinct.

## 6. Identity and matching

### Parcel matching
Candidate ranking may use:
- Exact survey/subdivision and village.
- Official correlation statement.
- Ward/block and town-survey identifiers.
- Extent and boundary descriptions.
- Map sheet and geometry.
- Historical village/taluk boundary changes.
- Document chronology.

No single fuzzy match is sufficient. A street address or approximate coordinate is not a parcel identity. A matching survey number without village context is unsafe.

### Party matching
Do not merge names solely on string similarity, transliteration, initials or same address. Store each source's party mention separately. A human reviewer can link mentions only with independent supporting evidence and an explicit reason. Do not infer caste, religion or family relationship.

### Court-property matching
Require a property schedule or other reliable case evidence that connects the matter to the candidate parcel. Similar party names alone are not enough. Store the match as candidate / reviewed / confirmed / rejected and make the reasoning visible.

## 7. Contradiction model

A contradiction is not a data-cleaning error. Preserve both assertions.

Examples:
- Chitta says extent A; FMB-derived measurement says extent B.
- Deed schedule identifies old survey number X; current revenue record lists Y.
- ULB assessment lists a person as taxpayer; registered deed lists a different purchaser.
- Court order records an injunction; current portal extract shows no litigation indicator.
- Master plan identifies a land-use zone that differs from a user's description.
- Patta Transfer History has no online event before its 2016 coverage boundary.

Classify:
- direct conflict
- temporal change
- scope mismatch
- identifier mismatch
- missing source
- likely transcription error
- unresolved

Never choose a winner automatically. Explain which authority maintains each record and what further evidence is needed.

## 8. Data ingestion and integration policy

1. Start with user-supplied certified copies, official public downloads and documented manual verification.
2. Use published official APIs only after obtaining their public documentation, access authorisation, terms, authentication method, rate limits and permitted purpose.
3. Do not reverse engineer private endpoints, bypass CAPTCHA, scrape authenticated portals, reuse user credentials or automate access contrary to portal terms.
4. Keep each source connector isolated. Store raw response and retrieval metadata.
5. Normalise into a canonical internal schema without changing source text.
6. Maintain source-specific identifiers and mapping versions.
7. Record connector state: documented / announced / pilot / operationally verified / inaccessible / unknown.
8. Do not present TNGLMS or DILRMP planned integration as an available public API for this product.
9. Do not copy government databases or sensitive personal information without legal authority and appropriate controls.
10. Build a human-assisted import path if direct integration is unavailable.

## 9. Suggested API boundary

- POST /cases: create a user matter and parcel locator.
- POST /sources: register a source artifact and provenance.
- POST /assertions: add extracted or manually entered source assertion.
- POST /relationships: add evidence-backed relationship edge.
- POST /verification-events: add independent verification result.
- GET /parcels/{id}/evidence-graph: retrieve nodes and sourced edges.
- GET /parcels/{id}/contradictions: list unresolved conflicts.
- POST /relationships/{id}/review: accept/reject/hold candidate relationship with reason.
- GET /sources/{id}: retrieve source metadata and access-controlled file.
- GET /cases/{id}/timeline: timeline of deed, mutation, court and administrative events, kept separately typed.

All endpoints must be tenant-scoped, audited and permission-checked. Never expose a graph across users.

## 10. Safety and product language

Allowed:
- "The revenue extract records X as pattadar on the retrieval date."
- "The registered deed copy supplied by you describes survey number Y."
- "The available documents contain a survey-number mismatch."
- "The court portal search returned a possible case under this party name; the property schedule has not yet been matched."

Not allowed:
- "The owner is definitely X."
- "The property is litigation-free."
- "The patta proves title."
- "No EC means no encumbrance."
- "The property tax record confirms ownership."
- "This land is safe to buy."

## 11. Acceptance tests

1. Same survey number in two villages creates separate parcel candidates.
2. Old/new survey link requires official correlation evidence or reviewed supporting evidence.
3. Split and merge create lineage edges, never destructive identifier replacement.
4. Tamil Nilam and CollabLand assertions retain independent source provenance.
5. A deed and patta mutation are different event types.
6. Patta Transfer History shows its stated 2016-onwards/private-land coverage.
7. EC search scope is stored with the result.
8. ULB tax assessment does not create a title edge.
9. Building approval does not create ownership.
10. Planning zoning is time-bound and authority-specific.
11. Court party-name hit is not a parcel match.
12. Court property schedule supports a candidate relationship, with human review where ambiguous.
13. Later court stay/order changes matter status but does not erase earlier order.
14. Source retrieval date differs from valid/effective date.
15. Missing API access is represented as unavailable, not no data.
16. TNGLMS phase scope is not represented as all integrations live.
17. A contradiction preserves both source assertions.
18. Reviewer rejection is retained in audit history.
19. Graph export includes provenance for every edge.
20. Tenant isolation blocks cross-case graph access.

## 12. Sources

- NIC Tamil Nadu, Land Records systems and API overview, 6 June 2025: https://informatics.nic.in/news/1550
- NIC, Land Records Computerization in Tamil Nadu, January 2025: https://cdnbbsr.s3waas.gov.in/s3b5f1e8fb36cd7fbeb7988e8639ac79e9/uploads/2025/01/2025010931.pdf
- Tamil Nadu Government Land Management System (TNGLMS): https://tnglms.in/
- Tamil Nadu NIC, ILR and Patta Transfer History launch, 4 March 2026: https://tn.nic.in/news/additional-land-records-services-launch-by-honourable-minister-for-revenue-and-disaster-management-tamil-nadu/
- Tamil Nadu Registration Department / TNREGINET: https://tnreginet.gov.in/portal/
- Commissionerate of Municipal Administration, TN Urban ePay: https://tnurbanepay.tn.gov.in/LandingPage.aspx
- eCourts district case status: https://services.ecourts.gov.in/ecourtindia_v6/casestatus/
- Madras High Court eCourts services: https://hcservices.ecourts.gov.in/ecourtindiaHC/index_highcourt.php?dist_cd=1&stateNm=Tamil+Nadu&state_cd=10
- Department of Land Resources, DILRMP: https://www.dolr.gov.in/offerings/schemes-and-services/details/dilrmp-UTMwMTMtQWa
- PIB, Year-End Review 2025, Department of Land Resources, 1 January 2026: https://www.pib.gov.in/PressReleasePage.aspx?PRID=2210412&lang=1&reg=3
