# Old Survey Number to Current Survey / TSLR Correlation

Status: Research and product workflow. Not legal advice.
Last reviewed: 2 December 2026.

## Why this needs its own workflow

A deed, parent document, old patta or EC may use a survey identifier that differs from the current revenue or town-survey identifier. The relationship must be established from the appropriate official record. It must not be guessed from matching village names, extents, nearby numbers or map appearance.

Tamil Nadu uses different record contexts:
- Rural revenue records, including A-Register, Chitta, FMB and village maps.
- Urban Town Survey records, including TSLR, town-survey block maps and ward/block identifiers.
- Historical settlement and resurvey records, which may be needed where current digital records do not preserve the full lineage.

The Chengalpattu District Administration publishes urban survey correlation statements for Tambaram and Pallavaram, split by ward. This is a practical example of an official district source for old survey to town-survey correlation. The exact ward/block PDF and its full entries must be inspected for a real case.

## First-principles intake

Before searching, identify the record system and the parcel's historical context.

1. District, taluk, revenue village or town, and current local-body jurisdiction.
2. Exact old survey number and subdivision as printed on the deed or old record. Preserve punctuation, letters, spaces and terms such as PART/PT.
3. Current survey number/subdivision, or T.S. number, ward and block if known.
4. Whether the property is rural revenue land, Natham, or urban town-survey land. Do not infer this from the current postal address alone.
5. Relevant dates: deed date, survey/resurvey/UDR date if known, patta mutation date, and date of current extract.
6. Whether the old number refers to a whole field, a portion, or a parent field from which later subdivisions were made.
7. Whether the deed schedule includes boundaries, four-side measurements, extent, access and neighbouring survey references.
8. What exact question needs answering: identifier conversion, subdivision lineage, boundary location, extent discrepancy, or ownership-chain review.

## Evidence hierarchy for identifier correlation

Prefer evidence in this order, while recording the issuing authority, date, record version and limitations:

1. Official survey department correlation statement for the relevant town/ward or village, with the matching row and page.
2. Official current TSLR or A-Register entry showing the old survey reference, together with the current identifier.
3. Official subdivision proceedings, resurvey/UDR records, settlement registers, or other signed proceedings that explain the change.
4. FMB / town-survey sketch / village map and field records, used to test spatial consistency.
5. Historical deed schedules and parent documents, used to identify the parcel claimed by the parties.
6. EC, tax receipts and other supporting records. These do not independently prove survey-number equivalence or title.

A portal result or OCR extraction is a discovery aid. For a contested or high-value matter, obtain a certified copy or written confirmation from the competent survey office.

## Correlation is a relationship, not always a one-to-one conversion

The data model must support:

- One old survey field mapping to multiple current subdivisions.
- Several old survey portions contributing to one current town-survey parcel.
- An old number marked PART/PT appearing against more than one current parcel.
- A parent survey number retained as a lineage reference rather than the exact immediately previous parcel identifier.
- Survey numbers clubbed, village boundaries changed, or villages split.
- Urbanisation and transition from village survey identifiers to T.S. number + ward + block.
- Missing, blank, illegible or inconsistent old-number fields.
- More than one plausible match requiring manual review.

Never force a single current parcel as the answer when the source statement returns multiple rows.

## Niche cases and how the product should respond

### A. Old number maps to several T.S. numbers

Display every matching row, including ward, block, T.S. number, part notation and source page. Explain that the old field may have been divided. Do not select one row based only on similar extent.

Next checks:
- Compare the deed's boundaries and extent with each candidate.
- Inspect the relevant FMB / town-survey sketch and correlation statement pages.
- Seek a licensed surveyor's field correlation where the parcel's physical identity remains uncertain.

### B. Multiple old numbers map to one T.S. number

Preserve all old-number references. This may reflect amalgamation, partial contribution or the way the correlation statement was prepared. Do not treat the current T.S. parcel as proof that every old parcel belonged to the same owner.

### C. Old number contains PART, PT or similar notation

Treat the marker as meaningful source data. A PART match means the old field may have been split. Keep the exact printed string and all matching rows. A search that strips PART is only a secondary discovery search, never the final match.

### D. Current A-Register / TSLR old-number field is blank

A blank field does not prove that the parcel was never renumbered. Search the official correlation statement and historical survey/settlement records. If no official linkage is found, label the relationship unresolved.

### E. Survey number appears to be missing or skipped

Do not infer that the land does not exist. The CAG audit recorded cases where survey-number gaps resulted from clubbing of survey numbers or splitting of villages, and where the reason recorded in manual A-Registers was not captured in the computerised version.

### F. Village name or boundary changed

Confirm the historical revenue village and its successor/current jurisdiction. A survey number is not globally unique. Do not search or match it without its village/town context.

### G. Special characters or subdivision notation differ

Store the raw identifier exactly as written. Generate a separate search-normalised form for discovery, preserving every transformation. Never overwrite the source value or silently remove '/', '-', '.', '=', spaces, letters or leading zeroes. The CAG audit recorded historical data-cleaning and notation issues in sampled rural and urban records.

### H. Extent matches but boundaries do not

Extent is not a unique parcel key. A matching area does not prove identity. Compare all four boundaries, adjoining parcels, shape, FMB dimensions and physical survey evidence.

### I. Urban records conflict with older rural records

Keep both source records and their dates. Seek the relevant correlation statement, original town-survey records, UDR records and FMB/maps. Do not automatically treat the newest online extract as proof that earlier records are irrelevant.

## Suggested investigation workflow

1. Capture the exact identifier from each source document, including Tamil text and punctuation.
2. Identify rural versus urban record context and confirm the correct village/town.
3. Search the official correlation statement for the exact old identifier.
4. Record every matching row, page, ward, block and T.S. number. Preserve PART/PT markers.
5. Cross-check the current A-Register or TSLR old-number field.
6. Retrieve relevant FMB / town-survey sketch / village map and subdivision or resurvey proceedings.
7. Compare extent and boundaries against the deed schedule. Record discrepancies without auto-resolving them.
8. If no complete link is available, create a request checklist for the Taluk / District Survey and Land Records office or other confirmed record custodian.
9. Escalate physical boundary uncertainty to a licensed surveyor. Escalate competing title claims to a property advocate.

## Data model requirements

Each correlation edge should store:

- Source identifier exactly as printed.
- Normalised search key, plus the transformation log.
- Source record type, issuing office, district, taluk, village/town, ward and block.
- Target identifier exactly as printed.
- Relationship type: one-to-one, one-to-many, many-to-one, part-of, parent-lineage, possible-match, or unresolved.
- Source file/page/row and extraction method.
- Record date, access date and source version.
- Confidence in extraction separately from confidence in legal/parcel interpretation.
- Human reviewer, review date and verification status.

Do not collapse relationship confidence into a single AI confidence score. OCR confidence, exact row match, spatial consistency and legal interpretation are different questions.

## Product outcomes

Use bounded statuses:
- Official correlation row located.
- Multiple official correlation rows located.
- Current register contains old-number reference.
- Candidate match only; official linkage not established.
- Source record unavailable or illegible.
- Conflicting official records require manual review.
- Spatial identity requires licensed survey.

Never output "same property confirmed", "clear title", or "safe to buy" from a number conversion alone.

## Acceptance tests

1. An old survey number appears against three T.S. numbers. The assistant lists all three and requests deed-boundary comparison.
2. A row includes PART. The assistant preserves it and does not choose one T.S. number.
3. The A-Register old-number field is blank. The assistant checks the correlation statement rather than declaring no match exists.
4. A survey number is absent from the current online register but present in a manual record. The assistant preserves both and flags a digitisation gap.
5. The village name changed. The assistant asks for historical village context before matching.
6. The old and current extents match but boundaries differ. The assistant does not treat extent as proof.
7. Several old numbers map to one T.S. number. The assistant preserves each lineage and does not infer common ownership.
8. OCR reads 89/1 as 89/7. The assistant flags low extraction confidence and asks for image/manual confirmation.
9. A correlation PDF is from a different ward. The assistant rejects it as evidence for the target parcel.
10. A user supplies only an old survey number without village/town. The assistant asks for the missing location context.

## Sources and limits

- Chengalpattu District Administration, Survey Correlation Statement of Urban Land Records: https://chengalpattu.nic.in/survey-correlation-statement-of-urban-land-records/
  - Lists ward-wise correlation statements for Tambaram and Pallavaram, among other areas. Use the exact applicable ward document and verify the row/page. Do not assume every part of the district or every rural village is covered by these urban statements.
- CAG, Report No. 3 of 2022, Performance Audit on Land Records Management in Tamil Nadu, paragraph 2.2.2 and Appendices 2.2-2.3: https://saiindia.gov.in/uploads/download_audit_report/2021/Report-No.-3-of-2022--Government-of-Tamil-Nadu-068b150ce6f1520.63784397.pdf
  - Audit period 2016-21. The report identified historical gaps in survey-number lineage capture and data quality in sampled records. Its percentages must not be presented as current statewide rates.
- Madurai District Administration, Survey and Settlement Records custodians: https://madurai.nic.in/survey/
  - The page lists different custodians for old settlement, UDR, original town-survey, TSLR, FMB and Natham records. It was last updated 12 July 2018, so treat it as an illustration of record separation, not a current statewide contact directory.
- TNPSC Survey Department Test, May 2025 answer key: https://tnpsc.gov.in/static_pdf/anskeys/Deptl/May2025/013.pdf
  - Identifies the Correlation Statement as the register specifying current field numbers and subdivisions corresponding to old field numbers. This is an official examination source, useful as terminology support, not a substitute for the underlying survey record.
- Tamil Nadu e-Services: https://eservices.tn.gov.in/
  - Use for current available land-record extracts; confirm parcel coverage and record date.
