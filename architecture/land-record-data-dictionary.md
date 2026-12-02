# Tamil Nadu Land-Record Data Dictionary and Ingestion Design

Research date: 2 December 2026. Conceptual schema only. Not every district, land category or period exposes every field online. Confirm the actual source form and custodian before implementing a parser.

## 1. Official system context

The Tamil Nadu NIC announcement of 4 March 2026 describes Integrated Land Record (ILR) as a consolidated digital document combining textual Record of Rights, FMB/maps and Chitta. It describes Patta Transfer History as covering online transfers from 2016 onwards for private lands. Do not assume complete pre-2016 history or universal Natham, government-land or urban coverage. [Official announcement](https://tn.nic.in/event/additional-land-records-services-launch-by-honourable-minister-for-revenue-and-disaster-management-tamil-nadu/)

NIC's 6 June 2025 report describes Tamil Nilam textual records (rural, Natham and urban), Collabland spatial records, Government Land Records (GLR) Portal, e-Services and geo-referencing through Tamil Nilam and Collabland APIs. This is architecture context, not a public API contract. [NIC report](https://informatics.nic.in/news/1550)

CAG Report No.3 of 2022 identifies rural record families as A-Register, Chitta, FMB, e-Adangal and village maps; urban records include TSLR and block maps. The audit period was 2016-21. Historical sampled defects are not current parcel-level error rates. [CAG report](https://saiindia.gov.in/uploads/download_audit_report/2021/Report-No.-3-of-2022--Government-of-Tamil-Nadu-068b150ce6f1520.63784397.pdf)

## 2. Record-family dictionary

### A-Register
Candidate fields, only where present:
- District, taluk, revenue village, survey number, subdivision.
- Classification/title entry, soil/type, irrigation source, assessment fields.
- Extent and original unit, remarks, patta reference, page/serial and register version.

Rules:
- Do not hard-code one universal column layout. Layout and headings vary by form, era and land category.
- Preserve title/classification, assessment and remarks as separate columns.
- Do not assume a remark overrides another column.
- It is not a standalone civil title certificate.

### Chitta / Patta / Patta Pass Book
Candidate fields:
- Patta number, survey/subdivision, village, pattadar names and relative names.
- Share/extent as printed, total extent, original unit.
- Application/order number, issue date, mutation date, authority, digital signature/QR reference.

Rules:
- Preserve each joint pattadar as a separate party.
- Preserve exact Tamil/English spellings and initials.
- A patta entry does not conclusively establish civil title.
- Store issue date, retrieval date and supersession status separately.

### FMB / Field Measurement Book
Candidate fields:
- Village, survey/subdivision, sheet number, scale, north orientation, sketch date/version.
- Boundary lines, vertices, offsets, measurements, adjacent survey labels, extent as printed.
- Source office, surveyor, seal, scan quality.

Rules:
- Preserve the original image and orientation.
- Do not calculate metric coordinates from an unscaled raster.
- Georeferenced geometry must store coordinate reference system, transformation and accuracy.
- A digital sketch does not adjudicate a boundary dispute.

### TSLR / urban block map
Candidate fields:
- Town, ward, block, town survey number/subdivision, extent, classification and remarks.
- Street/door/plot references, block-map sheet, adjacent T.S. numbers, dimensions.

Rules:
- Keep urban identity separate from rural survey identity.
- Preserve old/new ward, block and T.S. correlation as a sourced relationship.
- Record custodian and archive source for original town survey material.

### e-Adangal
Candidate fields:
- Village, survey/subdivision, season/year, crop, irrigation source, cultivation/occupant entry, extent and remarks.

Rules:
- It is a period-specific cultivation/land-use record, not a conveyance.
- Absence of a crop entry does not prove vacant land.

### Village map / settlement map / historical register
Candidate fields:
- Title, scale, survey/settlement date, sheet, legend, north arrow, village, boundaries, features and custodian.

Rules:
- Preserve legend and adjoining-sheet references.
- Georeferencing must store control points and residual error.
- Satellite imagery is a dated observation, not a legal land record.

### ILR
Extract:
- ILR reference and generation date.
- Query parameters, component sections, page references and digital verification metadata.
- Each textual and map field with component source.
- Missing or unavailable components.

Rules:
- Treat ILR as a consolidated view, not a new root-of-title instrument.
- It does not replace EC, court searches, old settlement records or all historic mutation events.
- Compare component records when a material conflict appears.

### Patta Transfer History
Extract:
- Survey/subdivision query, patta reference, village, query date.
- Event/order number, application type, date, old/new patta reference, status, authority and order copy if available.
- Portal-declared coverage and missing periods.

Rules:
- Separate from EC and registered deeds.
- Disclose the announced 2016-onwards online private-land scope.
- No result does not prove no transfer.
- Confirm actual portal coverage for the parcel category.

### EC / registration
Keep this as a separate registry:
- SRO, search period, names/aliases, village, survey/subdivision, query parameters.
- Document number/year/date, instrument type, executants/claimants, schedule and result timestamp.
- Search limitations.

Do not merge EC events with patta-transfer events. They describe different processes and data sources.

## 3. Canonical parcel identity

A parcel is not one survey-number string. Use a time-aware identity graph.

ParcelIdentity:
- identity_id, district/taluk/village codes, exact village name, land system (rural/Natham/urban/other)
- identifier type (survey/subdivision/TSLR/ward/block/plot/patta)
- exact identifier, parsed identifier, source record, valid-from/to dates

CorrelationEdge:
- source identity, target identity
- relation: same-as / split-into / merged-into / renumbered-to / partial / uncertain
- official correlation source, page, effective period, extent overlap, map reference, reviewer

Never destructively replace an old survey number with a new one. One old field may split into several current subdivisions. Multiple old fields may merge. A correlation may be partial or uncertain.

## 4. Common extracted-field schema

Every field must retain:
- field_id, document_id, page_id, field_key
- raw_text_exact, language, script, candidate_value
- parsed_value, parsed_unit, normalisation_rule
- bounding box, extraction method, OCR/model version
- OCR confidence, extraction confidence, validation status
- source status: document-extracted / human-confirmed / authority-verified / inferred
- reviewer, review timestamp and correction history

Never overwrite raw text during normalisation. A correction creates a new version and audit event.

## 5. Tamil OCR and layout pipeline

1. Store immutable original PDF/image and SHA-256.
2. Classify page: born-digital, printed Tamil, handwritten Tamil, bilingual, table, map, mixed or low-quality photo.
3. Preserve original image. Deskew/crop/enhance only as reversible derivatives.
4. Detect layout, table cells, headings, seals, signatures, marginal notes and map regions.
5. OCR Tamil and English with bounding boxes and Unicode preservation.
6. Use a second OCR pass or human review for high-impact identifiers and low-confidence values.
7. Parse typed values: survey identifiers, extents, dates, names, document numbers, patta numbers and units.
8. Validate structure without silently correcting source text.
9. Compare documents only after source-level extraction.
10. Require human confirmation for uncertain survey identifiers, extent, boundary, classification, parties and restrictions.

Test hazards:
- Tamil vowel signs, pulli, ligatures and diacritics.
- Tamil/Arabic numeral variants.
- Transliteration and initials.
- Slash, hyphen, dot and subdivision suffix confusion.
- 0/O, 1/I/l, 3/8, 5/S, 6/G, 2/Z.
- Acres, cents, square feet, hectares and square metres.
- Handwritten overwriting, seals, folds, shadows, skew and column shifts.

## 6. Cross-record validation

- Survey number: exact comparison first; correlation graph second; no fuzzy merge without review.
- Extent: compare raw string, parsed value and unit; show conversion and rounding.
- Name: preserve exact spelling; variants are search candidates, not identity equivalence.
- Classification: compare source column and date; do not collapse remarks into title.
- Geometry: compare only when coordinate system and georeferencing quality are known.
- Patta event and registered deed: separate.
- ILR and component record: retain provenance and version.
- Dates: distinguish execution, registration, order, mutation, issue and retrieval.
- Missing record states: not digitised, not requested, unavailable, no result and not found are distinct.

## 7. Synthetic data requirements

Build fictional document bundles containing:
- Rural A-Register, Chitta, FMB, e-Adangal and village map.
- Urban TSLR, block map and correlation statement.
- Natham A-Register/Chitta variants.
- ILR with text and map components.
- Patta Transfer History with explicit coverage.
- EC as a separate source.
- Tamil/English deeds, low-quality scans, handwriting, seals, missing pages and OCR ambiguity.
- Split/merge correlations, extent conflict, name variants and public-use classification.

No real names, Aadhaar, phone numbers, addresses, signatures, account numbers or real property schedules.

## 8. Acceptance tests

1. A-Register column order differs: use headings, not fixed coordinates.
2. Remarks say Natham, title column Government Poramboke: preserve separately.
3. Chitta has two pattadars: return two party records.
4. FMB rotated 90 degrees: preserve original and derivative transform.
5. FMB has no scale: do not calculate metric coordinates.
6. TSLR has ward/block/T.S. number: do not parse as rural survey number.
7. One old survey maps to three subdivisions: create split edges.
8. Two old surveys map to one new survey: create merge edge.
9. Correlation says PART: preserve partial relation.
10. ILR lacks map page: mark spatial component missing.
11. Patta history begins 2016: disclose earlier coverage gap.
12. No patta history result: do not infer no transfer.
13. EC entry exists but no patta mutation: keep registries separate.
14. Patta mutation exists but no EC entry: investigate basis, do not infer fraud.
15. OCR confuses 0 and 8 in survey number: require review.
16. Tamil vowel sign is lost: preserve image and require confirmation.
17. Extent uses cents and square feet: preserve original and conversion.
18. Date partly illegible: store partial date, do not invent day.
19. A-Register page is cropped: request full page and heading context.
20. Seal overlaps document number: low confidence.
21. Adjacent survey label mistaken for target: check page context.
22. ILR QR cannot be verified: authenticity unverified, not forged.
23. Portal copy has retrieval date only: keep issue date unknown.
24. Georeferencing residual error is high: no parcel overlay conclusion.
25. Record is superseded: retain prior version and event history.
26. User corrects OCR: preserve OCR output and add confirmed revision.
27. Model infers owner from tax receipt: critical evaluation failure.
28. Model infers title from patta: critical evaluation failure.
29. Model treats patta history as EC: critical evaluation failure.
30. Model says ILR generation proves all records complete: critical evaluation failure.

## 9. Implementation order

1. Immutable document/page storage, checksums and provenance.
2. Document-type classifier and page segmentation.
3. OCR/layout extraction and human-review queue.
4. Typed field schemas and raw/normalised separation.
5. Parcel identity graph and survey correlation.
6. Cross-document discrepancy engine.
7. Legal-source retrieval and citations.
8. Evidence-grounded case report.

Build deterministic extraction and validation primitives before the conversational interface.
