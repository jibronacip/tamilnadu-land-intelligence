# Record Types: Purpose, Fields, Limits, and Cross-Checks

This is a product research specification. Exact formats, availability, and legal effect must be verified for the relevant land type, location, and date.

## Registered instruments

### Sale deed
Capture document number/year, Sub-Registrar Office, execution and registration dates, seller and buyer names, capacity/authority, consideration, schedule, survey/subdivision references, extent, boundaries, prior title references, recitals, and endorsements.

Cross-check against prior deeds, EC search results, revenue records, survey records, and the physical property description. A registered instrument is important evidence, but the platform must not independently declare title good or bad.

### Parent or link deeds
Build a chronological chain of instruments and identify how each transfer claims to derive from the previous one. Flag gaps, inconsistent schedules, missing referenced instruments, and changes in survey identifiers. A missing document is a research gap, not automatic proof of invalidity.

### Gift, settlement, partition, release, exchange, and rectification deeds
Classify the instrument and extract parties, relationship or capacity where stated, subject property, shares, conditions, acceptance/possession recitals where relevant, and registration particulars. Do not assume the legal effect from the document label alone.

### Will, legal-heir records, and court orders
Capture dates, issuing forum/authority, parties, case number, operative directions, schedules, and final/interim status. Flag the need to verify authenticity, probate requirements where applicable, appeal/stay status, and the complete order/decree.

### Encumbrance Certificate (EC)
Capture search period, village, survey references, party-name search parameters, SRO, returned entries, document references, and whether the certificate is nil or contains entries. A nil EC is not a universal guarantee that no claim, interest, unregistered arrangement, indexing issue, or out-of-scope transaction exists.

## Revenue records

### Patta / Patta Passbook
Capture patta number, holder names, survey/subdivision, extent, land classification fields if present, issue/update date, issuing office, digital signature/verification metadata, and transfer history where available.

Treat it as a revenue record. Do not equate the holder field alone with conclusive civil title.

### Chitta and Adangal
Research their current availability, scope, and whether the portal combines or supersedes particular extracts. Capture the record's period, village, survey number, classification/cultivation/possession-related entries as shown, and issuing/source metadata. Do not infer ownership solely from these records.

### A-Register
Capture village and survey identifiers, subdivision, classification, extent, assessment and other fields exactly as displayed. Keep original Tamil terms and a reviewed translation. Do not assume identical field meanings across all land categories.

### TSLR
For urban town-survey records, capture town, ward, block, town survey number/subdivision, extent, classification, and recorded holder details. Confirm whether the parcel falls under town-survey or rural survey records before choosing a workflow.

### FMB sketch
Capture scale, dimensions, survey/subdivision, adjoining survey references, orientation, measurement labels, and source date if shown. Preserve the original image. Any geometry extraction must retain scale and uncertainty. FMB is not a substitute for a current on-ground licensed survey.

### Integrated Land Record (ILR)
Tamil Nadu government information published in March 2026 describes ILR as a digitised document combining Record of Rights textual information, FMB/maps, and Chitta information. Treat this as a newly introduced service/document representation; verify the live portal, coverage, data freshness, and exact included fields before relying on it.

### Patta transfer history
Tamil Nadu government information published in March 2026 describes a Patta Transfer History service for online transfers from 2016 onwards for private lands. Do not infer that it captures every historical mutation or every land category.

## Common comparison dimensions
- Identity: exact name, initials, spelling, alias, party role.
- Geography: district, taluk, village, town, ward, block, SRO.
- Parcel identity: old/new survey number, subdivision, town survey number.
- Area: original text, unit, parsed value, conversion method, rounding.
- Boundaries: each side separately, direction, adjoining owner/parcel, road/path.
- Time: execution, registration, record issue, mutation, effective period.
- Chain: document references and parent instrument links.
- Status: draft, submitted, pending, rejected, approved, appealed, stayed, unknown.

## Conflict handling
A difference must be shown with both source values, source dates, page/field references, and possible explanations. Do not silently choose one value. Ask for a certified/current record or professional review when needed.
