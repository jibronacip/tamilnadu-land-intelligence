# Initial Data Model

This is a conceptual model. Refine it after workflow interviews and schema validation.

## Core entities
- User: account identity and security settings.
- Case: user-owned investigation workspace.
- Property: location identifiers and user-provided description.
- Party: person or organisation referenced in a case, with minimum necessary attributes.
- Document: original file metadata, type, checksum, storage reference, upload status.
- DocumentPage: page count, OCR status, page image reference.
- ExtractedField: field key, candidate value, confidence, page reference, bounding box.
- ConfirmedFact: user-confirmed value, confirmation actor, timestamp, provenance.
- RecordReference: survey number, subdivision, village, taluk, district, registration identifiers.
- Transaction: instrument type, parties, dates, schedule, parent references.
- EvidenceLink: relationship between a claim and a document field or official source.
- Source: law, rule, GO, circular, official portal page, or judgment.
- Answer: generated response, source set, model version, timestamp.
- AuditEvent: actor, action, target, timestamp, outcome.

## Design rules
- Preserve original values. Store normalised values separately.
- Store dates with precision and uncertainty. Do not invent missing day or month values.
- Preserve units and original extent strings alongside parsed numeric values.
- Model old and new survey numbers as linked references, not string replacement.
- Track source provenance for every extracted or inferred value.
- Keep personal identifiers out of search indexes unless essential and explicitly approved.
- Avoid storing Aadhaar numbers or unnecessary identity-document data.


## Land-record ingestion extensions

See [Tamil Nadu Land-Record Data Dictionary and Ingestion Design](land-record-data-dictionary.md).

Add versioned entities:
- LandRecordArtifact: record type, issuing authority, issue/retrieval dates, land system, page/image, checksum and verification status.
- ExtractedField: raw text, parsed value, script/language, bounding box, OCR/model version, confidence, transformation and human review.
- ParcelIdentity: time-aware rural survey/subdivision or urban ward/block/T.S. identity.
- CorrelationEdge: split, merge, renumber, partial correspondence or uncertain relation with source and reviewer.
- RecordComponent: ILR component provenance for textual record, Chitta and FMB/map.
- PattaTransferEvent: revenue mutation event, separate from registered instrument/EC event.
- GeometryArtifact: source map, CRS, georeferencing method, accuracy and survey status.

Rules:
- Never overwrite raw extracted text with normalised values.
- Never merge old/new survey identifiers without an evidence-backed correlation edge.
- Keep EC, Patta Transfer History and registered deed events in separate registries.
- Keep A-Register columns distinct; do not collapse remarks into title/classification.
- Treat missing, not digitised, not requested, unavailable and no-result as separate states.
