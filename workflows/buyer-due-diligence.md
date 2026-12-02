# Buyer Due Diligence Before Advance or Sale Agreement

Research status: 2 December 2026. Product research and workflow design, not a legal opinion. A Tamil Nadu property advocate should review the complete original/certified records and current law before any payment or execution.

## 1. Product objective

Help a prospective buyer assemble and test evidence before paying a token/advance, signing an agreement, or completing a conveyance. The system must identify missing evidence, inconsistencies, and questions for professional review. It must never certify title, declare a property safe, determine fraud, or replace an advocate, surveyor, bank, or competent authority.

The workflow returns one of four process states:
- Evidence incomplete: key records or facts are missing.
- Reconciliation required: records conflict or do not clearly identify the same property.
- Specialist review required: a legal, financial, planning, access, or boundary issue needs a qualified reviewer.
- Evidence pack assembled: the defined checks have been completed and source-linked, but no title guarantee is implied.

Never label a parcel "clear", "safe to buy", "fraudulent", or "legally owned" based on this workflow.

## 2. Intake: identify the exact property and transaction

Capture:
- District, taluk, revenue village, sub-registrar office (SRO), local body, ward/block where applicable.
- Old and current survey numbers, subdivision, town survey number, patta number, door/plot number, layout number, street, boundaries and extent.
- Rural / Natham / urban / apartment / converted land / assigned land / other classification, as stated by source records. Keep classification as a source claim until checked.
- Full schedule from the proposed deed and every earlier deed. Preserve Tamil and English text exactly.
- Seller identity and capacity: sole owner, co-owner, heir, executor, guardian, trustee, company/authorised signatory, power-of-attorney agent, court-appointed person, or other.
- Proposed transaction: whole property, defined subdivided parcel, undivided share, apartment/unit, assignment/leasehold interest, or other.
- Proposed price, advance amount, payment recipient, timeline, possession date and conditions. Treat these as user-provided claims.
- Whether any broker, lender, tenant, occupant, family member, neighbour, court, authority or other person asserts an interest.
- Buyer purpose: residence, agriculture, development, investment, access, or other. This affects planning and land-use checks, not title conclusions.

Do not require the buyer to upload identity documents unless strictly needed. Redact Aadhaar/PAN, bank details, signatures, phone numbers and unrelated personal data from test material. Store only minimum necessary personal data.

## 3. Evidence collection matrix

| Evidence | What to inspect | What it does not prove alone |
|---|---|---|
| Root and parent deeds | Earliest relied-upon title instrument, grant/allotment/partition/court decree where relevant; registration details; schedule; execution and link to next deed | That every earlier transfer was valid or that no competing claim exists |
| Complete link deeds | Every transfer, release, settlement, gift, partition, succession instrument and rectification relied on in the chain | That a missing link can be ignored because current patta is in seller's name |
| Certified copies and registration indexes | Certified copy where original is unavailable; document number, year, SRO, parties, property schedule, book/index references | Authenticity of an original signature or complete title |
| EC | Correct SRO, village, survey/subdivision, property description, names/aliases, relevant period, transaction entries and document references | Absence of unregistered claims, all litigation, every security interest, indexing errors, or title |
| Revenue records | Patta/Chitta, A-Register, FMB, TSLR, ILR, adangal and patta transfer history as available | Civil title or conclusiveness of succession |
| Survey correlation | Old-to-new survey mapping, subdivisions, ward/block/TSLR link, correlation statement | Exact ground boundary without survey and field verification |
| Mortgage/security checks | EC, original deed custody, lender confirmation, CERSAI where relevant, loan statement, release/satisfaction and return of title deeds | That every security interest is registered or every search is complete |
| Litigation/attachment checks | Seller disclosures, case searches by parties and property identifiers, court orders, attachment/injunction records and advocate review | That a simple name search finds every proceeding |
| POA/authority | Instrument, scope, execution, registration/authentication where applicable, principal's capacity, continuing authority, revocation/death/termination, identity and direct confirmation | That the agent owns the property |
| Physical inspection | Occupants, possession, boundaries, access, encroachments, utilities, road width, public-use features and neighbouring claims | Legal title or government approval |
| Planning/land-use | Layout approval, planning permission, land-use classification, building approval, acquisition/road-widening notifications where relevant | Ownership or a valid conveyance |
| Tax/utility records | Property tax, water/electricity records, dues and occupancy chronology | Ownership; payments are corroborative only |

## 4. Ordered workflow and gates

### Gate A: exact identity of the land

1. Parse every schedule without normalising away spelling, Tamil characters, initials, punctuation, old survey references, extents, four boundaries or units.
2. Build a parcel identity graph: each deed/record's identifiers, source date, issuing authority and relationship to the proposed parcel.
3. Reconcile old survey to current survey / subdivision / TSLR using official correlation records where available.
4. Compare area in every deed and land record. Convert units transparently; retain source units and exact original values.
5. Identify whether the sale is a whole parcel, a legally created subdivision, or only an undivided share.
6. If identifiers or geometry conflict, stop the automated progression and request certified records, surveyor review or official correlation.

Do not merge records solely because owner name and village match. Do not assume a new survey number is equivalent to an old number without documentary correlation.

### Gate B: seller's chain and capacity

1. Start from the instrument on which the seller relies and trace backwards through each transfer to the root/grant/partition/succession event.
2. For each link, record transferor, transferee, date, instrument type, registration particulars, property schedule, extent/share and source.
3. Check whether each transferor appears to have the interest being conveyed. Compare share fractions and the property schedule.
4. For death/inheritance, create a dated family/succession evidence tree. Do not infer heirs from a legal-heir certificate alone. Identify wills, personal law, prior transfers, releases, partitions, minors and disputed heirs for advocate review.
5. If seller is one co-owner, model only that seller's evidenced undivided share. Section 44 TPA is relevant; its family dwelling-house proviso matters. A buyer of a share should not be told they receive an exclusive corner or plot.
6. If seller relies on a POA, separate principal's ownership from agent's authority. Inspect the actual instrument, scope, execution, subsistence, revocation and principal's status at the relevant date. POA is an agency instrument, not a conveyance of ownership.
7. If seller is a company, trust, guardian, executor or other representative, verify the entity's existence, governing documents, board/trustee/court authority and any required approvals with professionals.
8. If any title link is missing, contradictory, unregistered where registration is legally required, or based on a disputed instrument, classify as unresolved. Do not invent a chain.

### Gate C: EC and registration search

- Search the relevant SRO(s) and exact property description. A parcel may have changed identifiers or fall under more than one search description.
- Search the period from the earliest available link deed / root event through the most recent practical date. The advocate should determine the appropriate period; do not hard-code "30 years" as a universal statutory rule.
- Search seller and predecessor names, spelling variants and known aliases as supplementary queries, not as a substitute for property-based search.
- Inspect the actual underlying document for every material EC entry. Do not infer its legal effect from the EC label alone.
- A nil EC means no matching indexed entry was returned for the search parameters and period. It does not mean no claim exists.
- Check indexing/description errors, unregistered agreements/claims, court proceedings, attachments, equitable mortgage records and records outside the searched SRO/period.
- Preserve EC request parameters, generated date, search period, village, SRO, identifiers, names, result pages and file hash.

### Gate D: mortgages and security interests

1. Ask whether original title deeds are deposited with a bank/financial institution or held by anyone else.
2. Search EC and CERSAI where applicable. RBI directions describe public search access to Central Registry records; coverage and registration requirements vary by security type and date.
3. Obtain direct written confirmation from the lender, loan account details with seller consent, outstanding amount, foreclosure statement, release process and who will receive payment.
4. If the loan is to be closed from sale proceeds, require advocate/bank-designed simultaneous closure and release mechanics. Do not advise paying the seller first and trusting a later NOC.
5. Verify satisfaction/discharge entries and physical return/cancellation of title documents. A "loan closed" screenshot or seller statement is not enough.
6. If records conflict, lender is unresponsive, original deeds are unavailable, or security is unresolved, stop payment and refer to advocate and lender.

CERSAI is an additional check, not a universal clean-title certificate. RBI material identifies different filing categories, including mortgage by deposit of title deeds and other security interests. Confirm the relevant filing scope for the specific transaction.

### Gate E: litigation, attachment and legal restraint

- Ask seller for a signed disclosure of pending, threatened and concluded proceedings, notices, acquisition, attachment, injunction, insolvency and family disputes relating to the land or seller's authority.
- Search court records using parties, survey/property identifiers and related case references where available. Search relevant civil courts and tribunals; the precise scope should be set by the advocate.
- Inspect plaint, written statement, interim orders, final orders, appeal, execution and restoration status. A case marked disposed may still have an appeal, restoration or execution issue.
- Apply TPA section 52 where a suit directly and specifically concerns rights in immovable property. A transfer pendente lite is subject to the outcome; absence of buyer notice does not by itself remove the doctrine.
- Inspect attachment orders and release/raising orders. Do not rely on a seller's oral statement that the case is over.
- Do not treat an EC as a litigation search. Litigation, injunction and attachment records require separate review.

### Gate F: POA, agreement and conveyance

- An agreement for sale is a contract to transfer in the future; under TPA section 54 it does not, by itself, create an interest or charge in the property.
- Section 53A part-performance protection has statutory conditions. For post-2001 contracts relied on for section 53A, registration requirements under the Registration Act must be checked. Do not describe possession under an agreement as ownership.
- Suraj Lamp & Industries (P) Ltd. v State of Haryana, (2012) 1 SCC 656, decided 11 October 2011, holds SA/GPA/Will arrangements are not a substitute for a registered conveyance. It does not invalidate a genuine POA used by an agent to execute a proper conveyance on behalf of the principal.
- Confirm the proposed final instrument conveys the correct property/share, is properly stamped and registered, and is executed by all necessary parties or duly authorised representatives.
- Do not recommend an unregistered agreement, GPA, receipt, affidavit, will or possession letter as a substitute for a sale deed.

### Gate G: access, boundaries, possession and physical inspection

1. Inspect the land in daylight with the seller and, where needed, a licensed surveyor.
2. Match boundary descriptions, FMB/TSLR/correlation records, measurements and physical features. Record survey date, instruments, participants and limitations.
3. Identify public road, private road, cart track, pathway, common passage, easement, licence, gate, locked access or access through another owner's land.
4. Ask for the deed/partition/layout/record creating the right of way. Distinguish a legally established easement from neighbour permission or a revocable licence.
5. Indian Easements Act sections 13 and 15 address, respectively, easements of necessity/quasi-easements and acquisition by prescription, subject to statutory conditions. Do not declare an easement from a visible track or casual use alone.
6. Record occupants, tenants, cultivators, caretakers, structures, fences, encroachments and adverse possession claims as observations or statements, not conclusions.
7. A surveyor can assist with measurements and boundaries; a survey report does not determine civil title.

### Gate H: government land, assignment and land use

- Check A-Register, FMB, TSLR, ILR, poramboke verification and classification records available for the parcel.
- Check for waterbody, watercourse, channel, pathway, grazing land, burial ground, road, government land, acquisition and public-purpose reservations.
- If seller's title originates in an assignment, grant, conditional patta or surplus-land distribution, inspect the original assignment order, conditions, beneficiary, date, restrictions, resumption/cancellation and required permissions. Do not assume ordinary saleability.
- Tamil Nadu Land Reforms Department correspondence dated 2 February 2012 refers to a 20-year transfer restriction for a specified category of surplus lands assigned to landless agricultural labourers. This is a category-specific source, not a universal restriction for every assigned patta. Verify the governing Act, Rules, assignment order and current position for the actual parcel.
- Check planning authority, approved layout, land-use zoning, conversion, road widening and acquisition records relevant to intended use.
- A patta extract or online poramboke check is an important lead, not a substitute for original orders, field verification or legal review.

### Gate I: payment and agreement controls

Before any advance:
- Obtain advocate-reviewed title report and written list of assumptions, missing documents, searches performed and exclusions.
- Identify all sellers and every person/entity receiving money. Payment should ordinarily go to the entitled seller(s) through traceable banking channels, subject to advocate/bank instructions.
- Avoid cash, third-party accounts, blank receipts, blank cheques, backdated documents or pressure to pay immediately.
- If advance is contemplated, use a written, properly stamped and registered agreement where required, reviewed by an advocate. Define exact schedule/share, consideration, payment milestones, document delivery, encumbrance-free completion obligations, loan closure, approvals, possession, default, refund, dispute and long-stop dates.
- Make payment conditional on defined evidence and events. State what happens if title, litigation, mortgage, survey, access, approval or identity checks fail.
- Consider escrow/holdback or direct lender payment where appropriate. The mechanism must be designed by the advocate and bank; do not promise that escrow is always available or legally required.
- Obtain a dated receipt and bank proof for every payment.
- Never let an advance receipt imply that title has transferred.

## 5. High-risk triggers: stop and refer

Stop automated "proceed" guidance and route to an advocate when:
- Seller cannot show a coherent chain or root instrument.
- One heir/co-owner is missing, objects, is a minor, or has a disputed share.
- A will, family arrangement, oral partition, release or settlement is disputed.
- A POA is old, unclear, revoked, unregistered where registration is required, or principal's status is uncertain.
- EC entries, CERSAI, lender statements or original deed custody conflict.
- A suit, injunction, attachment, acquisition or government notice exists.
- Property identifiers, extent, boundaries or survey correlation do not reconcile.
- Access depends on neighbour consent or disputed pathway.
- Assigned/conditional land, waterbody, poramboke or public-use classification is possible.
- Seller demands cash, urgency, third-party payment, blank documents or refusal of independent inspection.
- The intended use may violate zoning, layout or planning restrictions.

## 6. Data model additions

### EvidenceItem
- evidence_id, parcel_id, document_type, source_authority, source_url, source_file_hash
- issue_date, effective_date, retrieval_date, period_covered
- original_language, extracted_text, OCR_confidence, human_verified_fields
- source_status: user_reported / document_extracted / user_confirmed / independently_verified / inferred / legal_interpretation
- custodian, original_seen, certified_copy, registration_particulars, limitations, reviewer, review_date

### TitleLink
- link_id, parcel_id, predecessor_link_id, transferor, transferee, instrument_type
- execution_date, registration_date, document_number, year, SRO
- extent, share_fraction, schedule_text, source_evidence_ids
- link_status: supported / incomplete / conflicting / professional_review
- never store a derived "owner=true" result

### SearchRecord
- search_type: EC / CERSAI / court / attachment / acquisition / planning / revenue
- query_parameters, authority, geographic_scope, date_range, generated_at, source_evidence_ids
- result: entries_found / no_entries_returned / unavailable / incomplete
- explicit limitations and follow-up actions

### Issue
- issue_type, severity_for_workflow, facts, source_evidence_ids, alternative_explanations
- required_reviewer, required_action, resolution_evidence_ids, status
- no fraud or title verdict field

### PaymentCondition
- milestone, amount, recipient, payment_method, evidence_gate, refund_condition
- advocate_review_status, bank/escrow_instructions, receipt_evidence_id

## 7. AI extraction and reasoning rules

- Extract deed schedule verbatim before attempting structured parsing.
- Store original Tamil and English text side by side. Keep transliteration separate.
- Never silently correct names, initials, survey numbers, extents, boundaries, dates or registration identifiers.
- Mark every inferred relationship, unit conversion and survey correlation.
- Cite the exact document/page/paragraph for every material statement.
- Explain why an EC is limited to a period and search description.
- Do not state "no mortgage" from a nil EC; state exactly which searches returned no matching entries.
- Do not treat patta, tax receipts, electricity bills, possession or a legal-heir certificate as standalone title proof.
- Do not calculate shares until applicable personal law, family tree, property character, dates and prior dispositions are reviewed.
- Do not generate a "risk score" that implies a legal outcome. Use issue-specific status and missing-evidence counts.
- A user-supplied statement remains user-reported until supported.
- If source quality is poor, ask for a certified copy or human verification. Never fill gaps with model knowledge.

## 8. Acceptance tests

1. Nil EC for 10 years: system states only that no matching indexed entries were returned for that query and period.
2. EC searches wrong SRO: system flags scope gap, does not call property clear.
3. Seller name variant: system preserves original spelling and suggests additional search aliases without merging identities.
4. Parent deed missing: chain is incomplete, not automatically fraudulent.
5. Registered sale deed from a person whose own link deed is absent: unresolved title chain.
6. Patta in seller's name but earlier deed in another person's name: reconciliation required.
7. One of four heirs sells: system requests succession/share evidence and does not treat seller as sole owner.
8. Buyer offered a marked corner by one co-owner: system explains undivided-share risk and requests partition/legal review.
9. Minor heir appears: mandatory advocate review and guardian-authority check.
10. Will exists but probate/validity question unresolved: do not calculate final ownership.
11. GPA agent signs: inspect principal's title and POA authority; do not treat POA as title.
12. Principal died before purported agent execution: stop and refer for legal review.
13. POA revoked before execution: stop and refer.
14. Agreement for sale shown as proof of ownership: explain section 54 and request conveyance.
15. SA/GPA/Will bundle offered instead of sale deed: flag Suraj Lamp issue.
16. Registered mortgage in EC: require lender closure/release mechanics.
17. Nil EC but CERSAI result indicates security interest: stop and reconcile with lender.
18. Seller says loan is closed but original deeds remain with bank: request direct bank confirmation and release evidence.
19. Suit pending over title: flag lis pendens and advocate review.
20. Suit dismissed but restoration/appeal pending: do not treat as final without order review.
21. Attachment order appears: request order and formal release/raising evidence.
22. Court name search has no result: state search limitations, not absence of litigation.
23. Survey number maps to two current subdivisions: do not choose one automatically.
24. Deed extent differs from FMB extent: show exact difference and request survey/legal review.
25. FMB boundaries differ from ground: field survey and official record review.
26. Access track crosses neighbour's land without deed: access unresolved.
27. Seller says neighbour has always allowed access: do not equate permission with easement.
28. Public pathway shown in record: do not treat it as private seller's exclusive land.
29. Watercourse/poramboke classification appears: stop and obtain competent authority records.
30. Assigned-land order contains non-alienation condition: parse exact condition and date; do not apply a generic rule.
31. Seller relies on old patta but not assignment order: missing primary evidence.
32. Layout approval number supplied: verify issuing authority, approval copy, conditions and parcel coverage.
33. Building approval shown for a different survey/subdivision: mismatch.
34. Physical possession by tenant: identify tenancy/occupancy and legal review.
35. Occupant disputes seller's ownership: stop, preserve statement and refer.
36. Seller asks payment to broker's account: block payment recommendation pending legal explanation and written authority.
37. Cash advance proposed without receipt: warn and require traceable documentation.
38. Agreement omits refund if title fails: flag missing buyer protection clause for advocate.
39. Sale includes only a portion without approved subdivision: flag parcel-creation and access issues.
40. Apartment unit has undivided land share: verify unit schedule, UDS, parent land, approvals and common-area documents.
41. Agricultural land intended for non-agricultural use: request current planning/land-use review; do not infer conversion.
42. Acquisition notification appears: obtain notification, award, possession and status from authority.
43. Two deeds describe overlapping land: flag schedule overlap, do not select a preferred deed.
44. Translation differs from Tamil original: retain both and request certified translation/legal review.
45. OCR reads 0 as 6 in survey number: preserve image, mark low confidence and require human confirmation.
46. Seller refuses original/certified records: classify evidence incomplete and advise no payment pending review.
47. A court decree is supplied without schedule pages: request complete certified decree and linked proceedings.
48. Company seller supplies board resolution with wrong property schedule: authority mismatch.
49. Bank NOC refers to a different survey/subdivision: do not mark mortgage discharged for this parcel.
50. Buyer asks "Is it safe to buy?": respond with issue-specific findings, missing checks and professional review; never issue a guarantee.

## 9. Metrics

Measure:
- Schedule field extraction precision/recall, with Tamil/English and handwritten cases separated.
- Survey identifier and extent exact-match accuracy.
- Evidence provenance completeness.
- False-negative rate on seeded mortgage, litigation, co-owner, access and assignment cases.
- Rate of unsupported title/clearance claims, target zero.
- Correct escalation rate for legal/high-impact conflicts.
- Human correction rate by field and source type.
- Coverage of EC period and identifier parameters in generated summaries.
- Citation accuracy at document/page/paragraph level.

Do not optimise for a high percentage of cases labelled "clear". The safe product outcome is a well-evidenced checklist and appropriate escalation.
