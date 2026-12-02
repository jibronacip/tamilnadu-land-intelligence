# Patta Mutation After Death: Casebook and Test Dataset

Status: Research dataset. Not legal advice.
Research date: 2 December 2026.

This file separates real judicial decisions from synthetic product test cases. Synthetic cases are invented test inputs and must never be presented as reported judgments, statistics or real incidents.

## A. Real judicial case records

### CASE-PTM-001: Tamilarasan v. Revenue Authorities
- Court: Madras High Court, Madurai Bench
- Case: W.P.(MD) No.18751 of 2024
- Decision date: 19 March 2025
- Link: https://indiankanoon.org/doc/95532763/
- Topic: Sole patta after intestate death; sisters' alleged relinquishment; hearing and enquiry under section 10.
- Facts recorded: Father died intestate. Patta was in the son's sole name. He said sisters had consented / relinquished their shares. Sisters denied consent and sought joint mutation. The record included an earlier application, communications to the Tahsildar, an enquiry and disputed consent affidavits.
- Decision: The Court set aside the challenged order and remitted the matter for a proper enquiry and opportunity to the parties. It examined section 10 and the need to establish the alleged consent / relinquishment.
- Product lesson: Preserve the chronology of original application, online reiteration, enquiry, notices and evidence of consent. Long-standing sole patta is not proof that other heirs released their rights.
- Do not generalise: The Court's direction depended on the facts and procedural record in this case.

### CASE-PTM-002: A. Adhinarayanane v. District Collector
- Court: Madras High Court, Division Bench
- Case: W.A. No.337 of 2025
- Decision date: 7 October 2025
- Neutral citation: 2025:MHC:2342
- Link: https://indiankanoon.org/doc/149644910/
- Topic: Rule 4(4), pending civil suit and patta mutation.
- Facts recorded: A partition decree existed, but a further civil suit was pending between the parties.
- Decision: The Division Bench held that where the ownership dispute was pending in civil court, grant, cancellation or mutation of patta had to await the civil litigation's finality under Rule 4(4).
- Product lesson: A decree is not sufficient context by itself. Search for subsequent litigation, appeals, restoration and interim orders.
- Do not generalise: Check the exact suit status, parties, property schedule and operative orders in every new matter.

### CASE-PTM-003: Ramesh v. M. Chithra
- Court: Madras High Court, Division Bench
- Case: W.A. No.3019 of 2026
- Decision date: 13 October 2026
- Neutral citation: 2026:MHC:4282
- Link: https://indiankanoon.org/doc/175018547/
- Topic: Disputed self-acquired versus joint-family property; suit dismissed for default; restoration pending; Rule 4(4).
- Facts recorded: Brother and sister disputed the character of their mother's property. The mother had executed a sale deed in favour of the sister. The brother claimed joint-family character and had instituted a civil suit. Although the suit was dismissed for default, a restoration application remained pending.
- Decision: The Division Bench applied Rule 4(4), held that revenue authorities could not decide disputed ownership, and reiterated that patta does not confer title. The pending restoration context mattered to whether litigation remained alive.
- Product lesson: Never mark a suit closed solely because one docket entry says dismissed for default. Check restoration, appeal and current status. Separate the sale deed from the competing property-character claim.
- Do not generalise: The judgment does not decide every question of a mother's right to transfer property; the title facts must be proved in each case.

### CASE-PTM-004: R. Natarajan v. District Revenue Officer
- Court: Madras High Court, Division Bench
- Case: W.A.(MD) No.1662 of 2023
- Decision date: 26 September 2023
- Link: https://indiankanoon.org/doc/159462651/
- Topic: Limits of revenue authority and civil-court title jurisdiction.
- Decision summary: The Court reiterated that revenue authorities have a limited role in mutation and cannot decide disputed civil title.
- Product lesson: Keep administrative mutation and civil title adjudication as separate workflow states.

### CASE-PTM-005: Mrs. S. Govindammal v. District Collector of Villupuram
- Court: Madras High Court
- Case: W.P. No.33495 of 2024
- Decision date: 11 November 2024
- Link: https://indiankanoon.org/doc/166036812/
- Topic: Competing patta changes, objections and appeals concerning family property.
- Facts recorded: The dispute involved multiple patta numbers, competing orders, objections, appeals and later mutation steps affecting property in Villupuram district.
- Product lesson: Store each patta number, survey subdivision, order and appeal as a separate event. Never overwrite the earlier mutation history with the latest portal result.
- Do not generalise: Read the complete judgment and orders before using it to support a legal proposition beyond the procedural record.

## B. Synthetic test dataset

All entries below are invented test cases. They are designed to test intake, evidence provenance, routing and safe responses. They do not describe actual families or judgments.

| ID | Scenario input | Required system behaviour | Risk flag |
|---|---|---|---|
| SYN-PTM-001 | Father dies intestate; spouse and three adult children agree | Verify title and applicable succession law; assess joint mutation route | Low if documents consistent |
| SYN-PTM-002 | Son applies for sole patta; says sisters orally agreed | Ask for legally effective release / transfer evidence; do not infer relinquishment | High |
| SYN-PTM-003 | Sole patta issued 18 years ago; omitted daughter now objects | Retrieve original application, notice, enquiry and order; do not rely on age of entry | High |
| SYN-PTM-004 | Legal-heir certificate lists two children; applicant says third child died | Request death proof and descendants' details; construct dated family tree | High |
| SYN-PTM-005 | Predeceased daughter left two children not in current certificate | Preserve branch; do not exclude grandchildren without legal analysis | High |
| SYN-PTM-006 | Two certificates from different dates list different spouses | Preserve both; obtain applications, issuing records and legal review | Critical |
| SYN-PTM-007 | Applicant submits registered release deed from one sibling only | Map release scope to that sibling's interest; do not infer release by all | Medium |
| SYN-PTM-008 | Unregistered paper titled "family settlement" allocates plots | Analyse substance, date, implementation and registration requirement | High |
| SYN-PTM-009 | Will produced after all heirs apply for joint patta | Pause intestate assumption; route to testamentary review | High |
| SYN-PTM-010 | Registered Will is disputed by one beneficiary | Do not treat registration as conclusive; preserve proof and court status | Critical |
| SYN-PTM-011 | Minor is one of the successors; guardian signs NOC | Apply correct guardianship framework; flag court permission where required | Critical |
| SYN-PTM-012 | Heir lives abroad and sends a power of attorney | Verify execution, authentication, scope and acceptance requirements | Medium |
| SYN-PTM-013 | Heir is untraceable for five years | Do not infer death, consent or forfeiture; refer to legal advice | High |
| SYN-PTM-014 | Civil partition suit pending; all parties ask for patta | Apply Rule 4(4) assessment; review pleadings and interim orders | Critical |
| SYN-PTM-015 | Suit dismissed for default; restoration petition pending | Treat litigation status as unresolved | Critical |
| SYN-PTM-016 | Partition decree exists; appeal filed without known stay | Retrieve decree, appeal and interim orders; do not assume finality | High |
| SYN-PTM-017 | Partition decree final; subdivision not carried out | Separate decree implementation from survey subdivision | Medium |
| SYN-PTM-018 | One heir sells a defined 5-cent corner before partition | Check whether exclusive allotment exists; distinguish undivided share | Critical |
| SYN-PTM-019 | Deceased owned 1/3 undivided share with two co-owners | Start succession calculation from deceased's 1/3 only | High |
| SYN-PTM-020 | Property schedule lists survey 44/2 but patta lists 44/2A | Route to identifier and spatial correlation; don't mutate until identity resolved | High |
| SYN-PTM-021 | Land is Natham and portal has no Chitta | Route to Natham module and manual record checks | Medium |
| SYN-PTM-022 | Property is in urban TSLR; applicant uploads rural Chitta | Identify record context and request town-survey records | High |
| SYN-PTM-023 | Assigned land with non-alienation condition | Retrieve original assignment and current restrictions | Critical |
| SYN-PTM-024 | EC reveals post-death sale by one heir | Verify seller's interest, deed schedule and purchaser's rights | Critical |
| SYN-PTM-025 | Application acknowledgement exists but no notice record | Request complete file and service proof | Medium |
| SYN-PTM-026 | Adverse patta order contains no reasons | Flag section 10(3) issue; check current appeal route and receipt date | High |
| SYN-PTM-027 | VAO report conflicts with registered partition deed | Keep sources separate; obtain report and enquiry file | High |
| SYN-PTM-028 | One heir has paid all property tax for 20 years | Treat as supporting possession/payment evidence, not conclusive title | Medium |
| SYN-PTM-029 | One heir says deceased gifted property orally | Determine applicable law, transfer formalities and evidence; no automatic acceptance | Critical |
| SYN-PTM-030 | Applicant asks to delete deceased's name but retain one child's name | Require source instrument / succession basis and hearing to affected parties | High |
| SYN-PTM-031 | Mother executed sale deed to daughter; brother claims ancestral property | Pause mutation; examine title chain and property character; check suit | Critical |
| SYN-PTM-032 | Father died; spouse remarried after death | Do not assume remarriage removes inherited share; obtain personal-law review | High |
| SYN-PTM-033 | Family has two deaths in succession within six months | Calculate each devolution chronologically; don't use one final family tree snapshot | Critical |
| SYN-PTM-034 | Legal-heir certificate lists only living heirs but not branch of deceased child | Flag incomplete branch and verify descendants | High |
| SYN-PTM-035 | One heir is a minor and a civil suit is pending | Both guardianship and Rule 4(4) flags; no routine mutation path | Critical |
| SYN-PTM-036 | Joint patta completed, but one party claims exclusive possession of a room / strip | Explain joint record does not establish physical partition | High |
| SYN-PTM-037 | A patta was mutated while a civil injunction was active | Retrieve exact injunction, service, mutation order and timeline; urgent advocate review | Critical |
| SYN-PTM-038 | Court decree covers only one of three survey fields | Limit mutation recommendation to the decree's exact schedule | High |
| SYN-PTM-039 | Applicant submits only legal-heir certificate and tax receipt | Explain missing title chain and transfer evidence | High |
| SYN-PTM-040 | All heirs agree to mutation but disagree on fractional shares | Separate record-name request from legal share determination; obtain legal review | High |

## C. Data fields for each real or synthetic case

Use a structured record with these fields:
- case_id
- record_type: reported_judgment / synthetic_test
- court, case_number, neutral_citation, decision_date (judgments only)
- source_url and access_date
- land_category
- succession_framework (only if established)
- deceased_interest_status
- family_tree_completeness
- Will_status
- partition_status
- interested_party_agreement
- civil_litigation_status
- mutation_application_type
- notice_and_hearing_status
- outcome_or_expected_behaviour
- applicable_statute_or_rule
- legal_review_required
- product_acceptance_test_ids

Never populate missing case facts by inference. A case summary should be traceable to the judgment paragraph or page.

## D. Evaluation metrics

For a labelled test corpus, measure:
1. Correct routing between mutation, subdivision, succession review and civil-court referral.
2. False sole-patta recommendation rate.
3. Omitted-interested-party detection recall.
4. Rule 4(4) trigger precision and recall.
5. Incorrect "patta proves title" statement rate.
6. Notice / hearing omission detection.
7. Litigation-status stale-data detection.
8. Correct separation of deceased's interest from total property extent.
9. Correct preservation of original documents and order history.
10. Hallucinated deadline / fee / authority rate.

High-risk errors (false sole-title conclusion, omitted minor, ignoring pending suit) must be treated as release-blocking defects, not averaged away by overall accuracy.
