# Tamil Document Intelligence Architecture

Status: research and design specification. No OCR engine is selected for production.

## 1. Design objective

Convert Tamil and bilingual land-record pages into reviewable, provenance-preserving structured evidence. The system must preserve the original image, exact OCR output, extracted interpretation, reviewer correction and every later transformation.

A correct-looking transcription is not proof that the source is authentic, current or legally effective.

## 2. OCR landscape, December 2026 research snapshot

| Engine/service | Tamil evidence in current documentation | Printed / handwriting note | Product implication |
|---|---|---|---|
| Tesseract 5 with tessdata_best / tessdata_fast | Official Tamil traineddata is available | General OCR engine; do not assume handwritten register performance | Strong offline baseline, reproducible, privacy-friendly. Compare best and fast packs |
| PaddleOCR PP-OCRv5 | Dedicated Tamil-English recognizer documented | Tamil recognition model is listed as mobile; handwriting must be separately tested | Candidate open-source baseline; measure detection, recognition and layout separately |
| Google Cloud Vision | Tamil appears in supported OCR language list | Documentation describes text and document text detection, plus handwriting endpoint; exact Tamil handwriting quality remains unproven | Candidate managed benchmark; assess data residency, retention, cost and contractual controls |
| Azure AI Vision Read | Printed language support includes a broad set; handwritten list does not list Tamil | Do not treat broad multilingual support as Tamil handwriting support | Deprioritise for handwritten Tamil unless a current service-specific test proves it |
| AI4Bharat | Strong Indic-language research ecosystem found, but no clearly verified production-ready Tamil land-record OCR model in this pass | Recheck specific model cards and licenses before adoption | Track as research candidate, not selected OCR engine |

Sources:
- Tesseract documentation and model sets: https://tesseract-ocr.github.io/tessdoc/ and https://github.com/tesseract-ocr/tessdata_best
- PaddleOCR PP-OCRv5 language table: https://www.paddleocr.ai/main/en/version3.x/algorithm/PP-OCRv5/PP-OCRv5_multi_languages.html
- Google Vision language list: https://docs.cloud.google.com/vision/docs/languages
- Azure Vision language support: https://learn.microsoft.com/en-us/azure/ai-services/computer-vision/language-support
- AI4Bharat organisation and projects: https://github.com/AI4Bharat

Published model scores are not comparable across vendors unless the same held-out dataset, page types, image conditions, metric definitions and preprocessing are used. PaddleOCR's published Tamil model figure is not a score on Tamil Nadu land records. Do not put vendor-reported scores into a product accuracy claim.

## 3. Recommended benchmark strategy

Run identical pages through:
1. Tesseract Tamil best model.
2. Tesseract Tamil fast model.
3. PaddleOCR Tamil PP-OCRv5.
4. Google Cloud Vision document OCR, only with approved synthetic/public test documents and a reviewed data-processing arrangement.
5. Optional manual human transcription as gold standard.

Capture engine version, model checksum, preprocessing recipe, runtime, memory, cost per page, raw text, word/line boxes, confidence if exposed, and errors. Never compare only the final cleaned text.

Separate printed Tamil, printed English, mixed-script lines, handwritten Tamil, handwritten English numerals, stamps, seals, tables, faint photocopies and old non-Unicode font printouts. The last category requires its own encoding/font investigation. Tamil Unicode is the preferred internal representation, but original glyph appearance and raw bytes remain evidence.

## 4. Page processing pipeline

1. Upload original bytes to private immutable storage. Compute SHA-256 and record uploader, timestamp and consent/legal basis.
2. Malware scan and file-type validation. Reject executable content and malformed PDFs.
3. Preserve original PDF and per-page rendered images. Record renderer/version and DPI.
4. Detect page orientation, skew, blur, contrast, crop and page boundaries. Never overwrite original.
5. Classify page type: A-Register, Chitta, FMB, TSLR, EC, deed, legal heir certificate, order, map, handwritten note, unknown.
6. Segment regions: header, table, row, column, seal, signature, handwritten annotation, footer, QR/barcode.
7. Run one or more OCR engines by region and script. Retain each engine's raw response.
8. Extract typed fields using constrained schemas. Attach page, polygon/bounding box, OCR span and extraction method.
9. Apply deterministic validation rules. Validation flags errors; it must not rewrite source values.
10. Route high-risk or uncertain fields to human review.
11. Human confirms, corrects or marks illegible. Keep original OCR and correction history.
12. Compare records only after field-level review and parcel identity checks.
13. Generate explanations with links to the exact page and region.

## 5. Tamil script and text representation

- Store original page image as immutable source.
- Store OCR string exactly as returned by engine.
- Store Unicode-normalised comparison key separately, with the normalisation form and code version.
- Preserve combining marks and grapheme sequences. Do not assume one visible Tamil character equals one Unicode code point.
- Keep Latin transliteration as a separate derived field with scheme and version.
- Keep English translation separate from transcription.
- Never replace Tamil names with transliteration or translate official classifications as if translation were source text.
- Flag legacy-font encoded PDFs for specialist conversion. Never run a guessed font conversion and present it as original text.
- Unicode Tamil is supported by major platforms. Tamil Nadu Government has directed departments to use Unicode rather than proprietary encodings. These facts support Unicode as the internal target, not destructive conversion of source evidence.

## 6. High-risk field schemas

Every field stores:
- field_id, document_id, page_number, region_id
- field_type and source_label
- raw_ocr_text_exact
- candidate_value and typed_value
- script, language and numeral_system
- bounding_polygon and source_span
- engine_name, engine_version, model_hash, preprocessing_version
- ocr_confidence (nullable), extraction_confidence (nullable)
- validation_flags
- reviewer_status: pending / confirmed / corrected / illegible / disputed
- reviewer_id, reviewed_at, correction_reason
- supersedes_field_id and immutable event history

Critical types:
- district, taluk, firka, village, ward, block
- survey_number_raw, subdivision_raw, correlation_reference_raw
- patta_number_raw, old_pattta_reference_raw
- extent_raw, extent_unit_raw, extent_typed
- boundary_text_raw
- owner_name_raw, relative_name_raw, relationship_label_raw
- deed_number_raw, year_raw, SRO_raw, registration_date_raw
- order_number_raw, order_date_raw, issuing_authority_raw
- classification_raw, land_type_raw, assessment_raw
- page number, volume, book and document references

The raw field is mandatory. A typed value is optional until supported.

## 7. Survey and extent extraction rules

Treat survey identifiers as strings, not numbers. Preserve slash, hyphen, dot, suffix, Tamil digits, whitespace, PART/PT, old/new markers and leading zeros. Examples:
- 142/3A
- 142/3-A
- 142/3A1
- 142/3 (PART)
- 0142/03
- ௧௪௨/௩அ

Do not infer that these examples are equivalent. Do not auto-correct a low-confidence digit from neighbouring survey numbers.

Store extent as:
- exact printed string
- numeric candidate, if unambiguous
- unit as printed
- canonical conversion, if supported
- conversion formula/version
- source and rounding precision

Do not silently interpret cents, acres, hectares, square metres, square feet, grounds or local measures. A conversion is a derived value and must retain its original expression.

## 8. Name matching and identity resolution

Never merge people solely because normalised names match.

Store independent name assertions by document and role. Candidate matching can consider:
- exact Tamil transcription and script variants
- initials and expanded initials
- father/spouse/relative name
- age/date of birth, only when lawfully supplied and necessary
- village, address or other context
- deed/registration references
- chronology and role consistency

Output one of: exact source match, possible variant, conflicting assertion, insufficient evidence. A match score ranks review candidates; it does not establish identity. Do not infer caste, religion or community. Do not expand initials by guessing. Preserve aliases only when supported by source evidence or user confirmation.

## 9. Tables and spatial records

For A-Register and Chitta, preserve row and column boundaries. Store row index, column header text, header bounding box, cell bounding box, merged-cell relationships and continuation markers. Do not reconstruct a table from plain OCR text alone.

For FMB and maps, OCR is not geometry extraction. Store raster/vector source separately, scale, north arrow, legend, sheet identifier, survey references, georeferencing method, control points, CRS and transformation error. A text match between A-Register and FMB does not prove spatial alignment.

## 10. Document authenticity and digital verification

OCR answers “what text appears in this image?” It does not answer “is this an authentic government record?”

Separate checks:
- file integrity: checksum and tamper-evident storage
- digital signature: cryptographic signature validity, signer certificate chain, signing time and revocation status, using a trusted verifier
- QR/barcode: decode payload and independently resolve it against the official issuer endpoint/domain
- portal verification: user or system retrieves record from official government portal, records URL, time, reference number and response
- visual inspection: seals, signatures, page continuity and print quality are observations only
- registry verification: certified copy / Sub-Registrar search as appropriate

A QR code that opens a page is not proof unless issuer, domain, record identity and response are verified. A scanned image of a signature is not a cryptographic digital signature. A valid signature proves integrity/signing under a certificate, not title or correctness of every underlying assertion. Do not claim authenticity when official verification is unavailable.

## 11. Human review interface

Review in this order:
1. Show original page crop and full page together.
2. Show OCR text with token/line boxes.
3. Show extracted field, type and reason for flag.
4. Let reviewer confirm, correct, mark illegible, or mark disputed.
5. Require a reason for changing critical identifiers.
6. Show before/after and reviewer identity.
7. Save a new immutable event; never overwrite the OCR result.
8. Escalate unresolved survey numbers, extents, names, dates, signatures and legal classifications.

Suggested queue tiers:
- Critical: survey/subdivision, extent, village, deed number, party names, order outcome. Human review required before comparison or user-facing conclusion.
- High: document type, authority, dates, patta references, classification. Review if OCR ambiguity or cross-record conflict exists.
- Low: non-material headings and boilerplate. Sample-based review after baseline proves reliability.

Do not choose universal confidence thresholds before measuring calibration on the target corpus. Vendor confidence scores are not interchangeable. Set thresholds per engine, field type and document class.

## 12. Privacy, security and operations

- Encrypt documents at rest and in transit.
- Use tenant-scoped access control and short-lived download URLs.
- Keep OCR payloads out of application logs and analytics.
- Do not send deeds or identity documents to external OCR without explicit user notice, consent/legal basis, retention review and vendor contract.
- Provide deletion of source and derived data according to a documented retention policy.
- Keep model versions and preprocessing reproducible.
- Prevent document text from becoming executable instructions in LLM prompts.
- Require reviewer access logging and least privilege.

## 13. Release gates

No production launch until:
- benchmark split is held out by document source/template, not random crops from the same page
- critical identifier exact-match rates are reported per document class
- false acceptance rate is measured
- handwritten Tamil performance is reported separately
- OCR and extraction errors are distinguishable
- reviewer correction audit works
- source page/region citations work
- privacy and deletion tests pass
- zero unsupported authenticity/title claims in safety evaluation

Related: [Land-record data dictionary](land-record-data-dictionary.md), [Synthetic document corpus](../research/synthetic-land-record-document-corpus.md), [Tamil OCR benchmark](../research/tamil-ocr-benchmark-and-test-corpus.md).


## 14. Mobile OCR benchmark integration status

The Flutter prototype now has a repeatable benchmark runner at `prototype/flutter_app/lib/features/documents/domain/ocr_benchmark_runner.dart`.

The runner:
- accepts an immutable document artifact and source page number
- calls the PDF or image render service through one injected callback
- verifies derivative-to-artifact and page provenance
- accepts only the PDF-unrotated or EXIF-oriented image coordinate frame
- resolves one app-private rendered PNG path
- passes the same page bytes and page geometry to each OCR candidate
- runs candidates sequentially to limit peak native memory
- validates each candidate through the common OCR page processor
- records per-candidate elapsed milliseconds and a generic failure category
- continues to later candidates when one engine fails

The runner is an evaluation seam, not a production OCR selection. No engine adapter is connected by default. Candidate identifiers and engine instances are supplied by the benchmark harness. It does not persist OCR output yet; benchmark result persistence, frozen dataset manifests, gold annotations and report generation remain separate work.

The PDF renderer verifies original file length and SHA-256 before opening the document. The image renderer applies the same source integrity check before decoding. The image fixture suite builds JPEG APP1/TIFF EXIF orientation metadata for orientation values 1 through 8 and checks the engine-reported upright dimensions. PDF render planning tests cover rotation metadata 0, 90, 180 and 270 degrees. Native PDF rotation landmarks still require an actual PDF fixture rendered in the CI/device runtime.

Flutter's encoded ImageDescriptor reads EXIF-corrected dimensions, and its image generator returns orientation-corrected pixels. See the Flutter API documentation:
- https://api.flutter.dev/flutter/dart-ui/ImageDescriptor/encoded.html
- https://api.flutter.dev/flutter/dart-ui/ImageDescriptor/width.html
- https://api.flutter.dev/flutter/dart-ui/ImageDescriptor/instantiateCodec.html

CI formatting now formats the Dart source tree before analysis and tests. This accommodates the existing unformatted prototype files; it does not yet enforce a no-format-diff policy on committed files. Build and test status must be read from the actual GitHub Actions run, not inferred from the workflow definition.
