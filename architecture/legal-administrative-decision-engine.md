# Legal and Administrative Decision Engine

Status: product architecture and safety specification, 2 December 2026. This engine routes evidence and tasks. It does not adjudicate title, give a binding legal opinion, calculate deadlines without verified rules, or file applications automatically.

## 1. Purpose

Convert a citizen's question and available documents into:
1. A scoped issue.
2. Available facts and evidence.
3. Missing records and unresolved conflicts.
4. The next administrative or professional route.
5. A checklist or draft-support pack.
6. A clear statement of what the platform cannot determine.

Recommend evidence-gathering before appeal, litigation or transaction decisions.

## 2. Decision layers

### A. User intent
Classify: obtain record; correct record; patta transfer; inheritance/co-heir mutation; survey/subdivision; EC/deed search; buyer due diligence; government-land issue; boundary/access issue; court matter; RTI/grievance/appeal; other.

If unclear, ask one narrow question. Do not assume the user seeks a title verdict.

### B. Parcel and jurisdiction
Check district, taluk, revenue village/town, rural/Natham/urban category, survey/subdivision or ward/block, old/new identifiers, record period and competent custodian. An address alone is not a parcel identity.

### C. Evidence readiness
Use distinct states: supplied; official portal retrieved; certified copy; digitally signed and cryptographically verified; QR/issuer verified; physical register inspected; requested/pending; not available online; not held by authority; not searched; no result within stated scope; not applicable; disputed/unreadable.

Never collapse these into a boolean "verified".

### D. Issue classification
Allow multiple labels: administrative mutation; textual discrepancy; spatial/survey discrepancy; name/identity ambiguity; registration gap; succession/partition dispute; government-land classification; planning/local-body discrepancy; court/litigation issue; procedural fairness; unknown.

### E. Route selection
For every route state why it applies, supporting evidence, missing facts, authority candidate, source/date checked, professional review need and what not to do yet.

### F. Output
Produce a checklist, timeline and optional draft. User reviews every filing. No automatic submission.

## 3. Core routing rules

### Patta mutation after transfer
Section 10 of the Tamil Nadu Patta Pass Book Act provides for an application to the Tahsildar to modify entries following transfer or another change. The authority must follow prescribed procedure, provide reasonable opportunity to interested parties, give reasons and communicate its order. Collect the registered instrument/certified copy, current revenue extract, parcel locator, relevant notices and prior orders. Keep deed registration and revenue mutation as separate events. If deed validity or transferor title is disputed, refer to advocate/civil court.

### Inheritance and co-heirs
Collect death certificate, available relationship/legal-heir certificate, parent deed/title chain, current patta, family/relationship evidence, will/partition/release/settlement papers and objections. Apply personal succession law only when supported by user-provided facts and qualified review. Never infer religion, caste or succession law from name or location. If interested parties disagree or civil title/succession issues are raised, Rule 4(4) is a referral trigger. A relationship certificate does not determine title or shares. Contested shares, wills and partitions need advocate/civil-court review.

### Survey, subdivision and boundary
Separate textual correction, survey correlation, official subdivision, FMB error and physical boundary dispute. Collect current/historical FMB, A-Register/Chitta/TSLR, correlation statements, subdivision proceedings, notices and map metadata. Route measurement to the competent survey authority or qualified survey professional. Map overlays and OCR matches do not establish legal boundaries.

### EC and deed-chain gaps
Store SRO, period, parties/variants, document number/year, property schedule and retrieval date. A nil EC is no result within a defined search scope, not clear title. Obtain certified copies of relevant instruments. Deed validity, cancellation, competing conveyances or fraud allegations require advocate review. Never label a deed forged from OCR or indexing differences.

### Government land, waterbodies and assigned land
Do not classify from one portal field alone. Collect original settlement/A-Register, FMB/maps, classification history, assignment/alienation orders, conditions, acquisition records and court orders. Distinguish waterbody, watercourse, pathway, grazing ground, burial ground, government poramboke, Grama Natham and assigned land. Occupation, tax, electricity or building permission alone does not prove title. Notices/eviction require prompt legal review.

### RTI, grievance, appeal and revision
Identify the exact record, custodian, public authority, PIO, application, acknowledgement, reply/transfer, order and receipt dates. RTI seeks existing records, not a title decision or newly created legal opinion. RTI first appeal, patta statutory appeal, revision, grievance petition and civil appeal are different processes.

## 4. Patta appeal/revision: do not hard-code an unverified ladder

Research found different descriptions:
- Act section 12: appeal to the prescribed authority within the prescribed period.
- Act section 13: revision by an authorised Revenue Department officer not below DRO rank, subject to jurisdiction/notification and hearing safeguards.
- Rule 14 reproduction: 30-day appeal to the officer in charge of the Revenue Division.
- Rule 15 reproduction: 90-day revision to the DRO/authorised officer, with possible admission for sufficient cause.
- CLA Patta Transfer webpage describes an RSO 31.8(A) route with 30-day periods and says second revision powers to CLA were withdrawn by G.O.(Ms.)No.409 dated 2 July 2008.

The CLA page and Rules reproduction require reconciliation against authenticated current Rules, RSO, notifications and amendments. The Rules host notes the original publication was unavailable. Therefore:
- Never show a fixed deadline unless the authenticated current rule and order type are confirmed.
- Capture order date, communication date and actual receipt date.
- Show "urgent deadline verification required" where limitation might be running.
- Do not recommend a second revision to CLA as a routine step.
- Refer forum and limitation conflicts to an advocate or competent authority.
- Store the exact rule/order/notification version used.

## 5. Route output contract

Every result contains: user's goal; parcel locator; issue labels; evidence table and verification state; conflict register; recommended next step and reason; authority candidate and jurisdiction caveat; missing documents; urgency/deadline confidence; professional review trigger; limitations; sources and currentness date.

Do not output a single title score or "safe/unsafe" label.

## 6. State machine

INTAKE → LOCATOR_CHECK → EVIDENCE_INVENTORY → ISSUE_CLASSIFICATION → ROUTE_PROPOSAL → HUMAN_CONFIRMATION → TASK_PACK_READY

Hold states: NEED_LOCATOR; NEED_DOCUMENT; CONFLICT_REVIEW; AUTHORITY_UNCONFIRMED; LEGAL_REVIEW_REQUIRED; URGENT_DEADLINE_CHECK; USER_CONFIRMATION_REQUIRED.

A draft is not filed. No authority is contacted without explicit user permission and supported action capability.

## 7. Confidence dimensions

Keep locator confidence, source verification state, extraction confidence, parcel relationship confidence, procedural route confidence and legal interpretation confidence separate. High OCR confidence cannot raise legal confidence. Portal retrieval does not establish title.

## 8. Mandatory professional review

Competing heirs/co-owners; will or succession dispute; deed cancellation/forgery/fraud allegation; active suit/injunction/attachment/acquisition/eviction; government/waterbody/assigned-land dispute; possible expiring appeal; material boundary/extent dispute; material source conflict; or imminent advance/payment/registration/possession despite unresolved issues.

## 9. Sources

- Patta Pass Book Act, official India Code scan: https://www.indiacode.nic.in/bitstream/123456789/16934/1/4_of_1986.pdf
- Section 10: https://indiacode.ecourtsindia.com/tamil-nadu-patta-pass-book-act-1983/section/10/
- Section 12: https://indiacode.ecourtsindia.com/tamil-nadu-patta-pass-book-act-1983/section/12/
- Section 13: https://indiacode.ecourtsindia.com/tamil-nadu-patta-pass-book-act-1983/section/13/
- Rules 1987 reproduction, original publication unavailable on host: https://indiankanoon.org/doc/104657456/
- Rule 14/15 reproduction: https://indiankanoon.org/doc/167633218/
- CLA Patta Transfer: https://cla.tn.gov.in/patta_transfer.html
- Supreme Court official document discussing Rule 4(4): https://api.sci.gov.in/supremecourt/2017/1305/1305_2017_8_102_20263_Order_06-Feb-2020.pdf
- Related: [Patta mutation casebook](../research/patta-mutation-casebook.md), [Buyer due diligence](../research/buyer-due-diligence-casebook.md), [Government land casebook](../research/government-land-waterbody-casebook.md).
