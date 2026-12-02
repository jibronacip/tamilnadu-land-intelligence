# Citizen-Facing MVP Journeys

Status: product specification draft, to validate with Tamil Nadu citizens and domain professionals.

## Product promise

Help a citizen organise property evidence, understand what the records say, identify gaps and choose a sensible next step. Do not promise ownership verification or title clearance.

## Primary persona

A citizen who has inherited, purchased, plans to purchase, or is trying to correct records for a parcel in Tamil Nadu. They may have paper scans, phone photographs, mixed Tamil/English records and limited knowledge of revenue terminology.

## Design principles

- Start with the citizen's goal, not a document taxonomy.
- Ask for the minimum information needed to locate and compare records.
- Allow a user to proceed with partial documents. Show what remains unknown.
- Use Tamil and English labels. Preserve source-language text.
- Explain every technical term in plain language.
- Keep original uploads unchanged. Show extracted values beside the source page.
- Distinguish uploaded, extracted, user-confirmed, portal-checked and professionally reviewed evidence.
- Make the next action explicit, including who handles it and what evidence is needed.
- Do not present a title score, safe-to-buy label or fraud verdict.

## Navigation model

1. Home / My property cases
2. Create case
3. Case overview
4. Add documents
5. Review extracted details
6. Compare evidence
7. Issues and missing evidence
8. Action plan
9. Export / share

## Journey A: Review my existing property documents

### A1. Start a case
Ask: "What are you trying to do?"
Options: understand my records; transfer patta after death; correct a record; survey or boundary issue; check before buying; resolve a government-record issue; other.

Capture a case nickname. Do not require a full postal address at this stage.

### A2. Locate the parcel
Collect only what the user knows:
- District
- Taluk
- Village or town
- Rural survey number and subdivision, or urban ward/block/T.S. number
- Optional patta number
- Optional map pin or address description

Show a reminder: survey numbers require their village/town context. Never treat a number alone as a unique parcel key.

If the user does not know an identifier, allow "I don't know" and guide them to find it from an existing record.

### A3. Add documents
Recommended starter set:
- Patta / Chitta or ILR
- A-Register extract, where relevant
- FMB sketch or TSLR/block map, depending on parcel type
- Registered deed or other instrument
- EC for a stated search period, if the user's goal requires transaction-history review

Do not make every document mandatory. Explain why each one is useful and what it cannot establish.

Upload options: camera, gallery, PDF, file picker. Before upload, show a short privacy notice describing processing purpose, retention controls and deletion route. Ask the user to confirm they have authority to upload the material.

### A4. Process and review
Show a processing checklist: received; pages detected; document type suggested; text extracted; critical fields ready for review. Never imply official verification merely because OCR succeeded.

For each extracted field show:
- Field label
- Exact raw text
- Parsed value, if safe
- Page thumbnail and highlighted region
- Extraction confidence
- Review state
- "Confirm", "Edit" and "Unable to read" actions

Critical fields include names, survey identifiers, subdivision, extent, village, dates, deed number, SRO and boundaries. Never auto-confirm these fields.

### A5. Evidence comparison
Group results into:
- Same across sources
- Different across sources
- Present in one source only
- Not readable / not available
- Needs a human or official check

Every comparison must show both source snippets, document/page references and the matching method. A spelling similarity is not proof that two names refer to the same person.

### A6. Action plan
Each action includes:
- What is unclear
- Why it matters
- Evidence already available
- Evidence still needed
- Suggested authority or professional
- Prerequisites and official link
- Deadline status: not assessed, verify urgently, or no deadline identified from available evidence
- Draft text, if useful, for user review

Never calculate a statutory deadline unless current authority, order type and relevant service/receipt dates are verified.

## Journey B: Inheritance and patta transfer

Ask whether all interested heirs agree and whether any court case, objection, will, partition or release instrument exists. Do not ask the user to identify religion or personal law unless legally necessary and with clear explanation.

If heirs disagree, a civil dispute exists, or succession/personal-law questions need adjudication, stop the routine mutation path and recommend advocate review. Do not suggest that a legal-heir/relationship certificate determines title or shares.

The app may explain the administrative process and help organise documents. It must not decide heirship or calculate disputed shares.

## Journey C: Buyer due diligence

Show a staged checklist, not a pass/fail result:
- Seller identity and authority to convey
- Current and prior title instruments
- Link documents / parent deed gaps
- EC search scope and period
- Revenue record and parcel identity
- Survey / boundary / access verification
- Court and attachment checks
- Government-land classification and assignment conditions
- Planning and local-body records
- Advocate and surveyor review

Clearly label checks as not started, evidence supplied, partially checked, verified from a named source, or requires professional review. A nil EC or current patta must never produce a green "clear title" state.

## Journey D: Survey or extent conflict

Show the textual record and spatial record separately. Ask whether the user has a recent survey notice, survey sketch, correlation statement or field measurement. Explain that map overlay and OCR comparison are preliminary indicators, not a boundary determination.

Recommend a formal survey / competent authority route where a field boundary or disputed measurement is involved.

## Empty, partial and failure states

- No documents: show a useful starter checklist.
- Partial upload: continue and mark gaps.
- Unreadable scan: request a clearer image or manual entry with source note.
- Conflicting records: preserve both values; do not select a winner automatically.
- Portal unavailable: say the check was not completed.
- Unsupported document: retain upload only if safe and explain manual review.
- Processing failed: keep original file and provide retry / delete controls.

## Language and accessibility

- Tamil and English from the first release.
- Use short sentences and explain terms inline.
- Do not rely on colour alone for status.
- Support screen readers, text scaling, keyboard navigation and high contrast.
- Keep touch targets large and forms short.
- Save progress between steps.
- Follow GIGW 3.0 / WCAG 2.1 AA as a design target; validate with accessibility testing.

## Success measures

- Percentage of users who complete a case with at least one document.
- Percentage of critical extracted fields reviewed by the user.
- Evidence provenance coverage.
- Time to understand a discrepancy.
- User comprehension of what is verified versus unknown.
- Action-plan usefulness rating.
- Critical false-negative rate for material discrepancies.
- Rate of unsupported title / fraud / legal certainty claims: target zero.

## Out of scope

- Legal title certification.
- Automated property valuation or investment recommendation.
- Automated fraud detection or accusation.
- Automatic mutation, RTI, grievance or court filing.
- Direct portal integration without authorised documented interfaces.
