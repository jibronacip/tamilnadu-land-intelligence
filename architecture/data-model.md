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


## Cross-system evidence graph extensions

See [Cross-System Land Evidence Graph](cross-system-evidence-graph.md).

Add versioned entities:
- ParcelConcept: internal candidate parcel concept; never an official identifier.
- ParcelIdentifier: system-specific identifier with jurisdiction and valid-time range.
- AdministrativeUnit: district, taluk, revenue village, town, ward, block, SRO and ULB.
- SourceRecord: immutable portal response, certified copy, scanned record or physical inspection record.
- Assertion: one source-specific fact with raw value, typed value, authority, temporal scope and provenance.
- PartyMention: exact party name and role in a document; not a canonical person by default.
- TransactionEvent: typed registered deed event, kept separate from revenue mutation event.
- CourtMatter: case metadata, property schedule, orders and procedural events.
- TaxAssessment: ULB assessment, assessment number history, address and payment events.
- PlanningRecord: zoning, layout/building approval, conditions and effective dates.
- VerificationEvent: QR resolution, signature validation, certified copy issue, portal verification or physical inspection.
- RelationshipAssertion: provenance-bearing edge between graph nodes.

Every edge stores source_record_ids, match_method, valid_time, observed_time, confidence, reviewer state, reason, contradiction IDs and supersession history.

Rules:
- A survey number is not globally unique without its village/town and survey system.
- Deed, EC, patta mutation and current revenue entry are different record/event types.
- ULB tax assessment and planning permission never create a title edge.
- A court party-name hit is not a parcel litigation match until the property schedule and identifiers are reviewed.
- Store valid_time, observed_time and recorded_time separately.
- Preserve contradictions; never overwrite one system's assertion with another.
- Connector status must distinguish documented, announced, pilot, operationally verified, inaccessible and unknown.
- No private endpoint reverse engineering, CAPTCHA bypass, credential reuse or unauthorised scraping.


## Citizen evidence-review MVP entities

The first UI should be backed by explicit, versioned evidence states rather than a single mutable property record.

### Case and intake
- CaseGoal: selected citizen task, free-text description, language and created time.
- ParcelLocatorSubmission: exact user-entered district/taluk/village/town and identifier strings, including unknown/partial fields.
- ParcelResolutionCandidate: candidate parcel identity, matching evidence, confidence, reviewer state and rejected alternatives.

### Document processing
- DocumentVersion: immutable original file version, checksum, media type, byte size, upload actor/time and malware scan result.
- DocumentPage: page number, rendered-image reference, dimensions, rotation and processing state.
- DocumentClassification: candidate type, model/version, confidence, user confirmation and timestamp.
- ExtractionRun: OCR engine/version, configuration, language, run time and status.
- FieldExtraction: raw OCR text, parsed candidate, normalised candidate, field type, page, bounding box, confidence and extraction run.
- FieldReviewEvent: confirm/correct/reject/unreadable action, previous and new value, reviewer, reason and timestamp.

### Comparison and action
- ComparisonRun: rule-set version, inputs and execution time.
- ComparisonFinding: field/concept, source field IDs, values, comparison method, outcome, explanation and limitations.
- Issue: issue category, severity for workflow prioritisation (not legal risk score), supporting findings, open questions and review state.
- ActionPlan: goal, generated time, source set and version.
- ActionItem: next step, prerequisites, evidence IDs, suggested office/professional category, official source, source checked time and user status.
- ExportArtifact: generated file version, masking policy, included evidence IDs and expiry/deletion state.

### Source and audit
- SourceCheck: authority, URL, query scope, retrieval time, response state, result reference and reviewer.
- AuditEvent: actor, case/document/field, action, timestamp, result and safe metadata. Never store document text or secrets in audit payloads.

### Immutable review rule
Raw file bytes, rendered pages, raw OCR and every human correction are append-only versions. The current display value is a projection over those events. A correction must never erase what the OCR system originally read.

### Deletion graph
Case deletion must traverse originals, page renders, OCR, extracted fields, embeddings, comparison outputs, cached answers, exports and temporary files. Retain only legally required minimal audit metadata, subject to the published retention policy. Verify deletion with asynchronous job status and a final result.

### Data minimisation
- Do not collect Aadhaar or PAN for ordinary document understanding.
- Mask identity numbers in previews and exports.
- Avoid canonical person identity resolution in MVP. Keep document-specific party mentions.
- Do not send uploaded records to model training by default.

## Document viewer and evidence overlays

The mobile viewer uses a document artifact graph. Keep the original bytes, derivatives, extracted values and human review events separate.

- DocumentArtifact: immutable source file, opaque ID, exact filename, detected media type, byte length, SHA-256, source kind, private storage key, receipt time, integrity state and lifecycle state.
- DocumentDerivative: thumbnail, rendered page, OCR layer or preview. Every derivative references its parent artifact, generator/version, digest and coordinate-frame version.
- DocumentPage: 1-based page number, source dimensions, unit, intrinsic rotation and render state.
- ExtractedField: raw text, parsed candidate, optional search-normalised value, page, normalised bounding box, OCR/model versions, confidence and review state.
- FieldReviewEvent: append-only confirmation, correction, rejection or unreadable event. Never overwrite the original OCR result.
- EvidenceOverlay: non-destructive display overlay linked to an ExtractedField. Coordinates remain in the unrotated source page frame.

### Coordinate contract

- Domain page numbers are 1-based.
- Bounding boxes use normalized left/top/width/height fractions in the range [0,1].
- The origin is the top-left of the unrotated canonical page frame.
- PDF source dimensions use PDF page-space units; image source dimensions use pixels.
- Viewer rotation, fit, zoom and pan are display transforms. They never rewrite stored source coordinates.
- If source coordinates are missing or unreliable, do not draw a highlight.

### Integrity and lifecycle

- Compute SHA-256 while streaming a user-selected file into app-managed private storage.
- Validate file signatures and parser results. Do not trust filename extensions or declared MIME types.
- Store page renders and OCR derivatives separately from original bytes.
- Delete derivatives with the parent artifact according to the published retention policy.
- Keep document content and personal details out of logs, analytics and audit metadata.
- Never store document bytes or OCR content in shared_preferences.

