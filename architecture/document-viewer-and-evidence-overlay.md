# Document Viewer and Evidence Overlay Architecture

Status: Proposed implementation baseline
Scope: Flutter Android and iOS application

## 1. Purpose

Provide a dependable way for a citizen to inspect an original property document, move between pages, zoom into small Tamil and English text, and navigate from an extracted field to the exact page region supporting it.

The viewer is an evidence-inspection surface. It is not a document editor, authenticity certificate, title checker, or legal decision engine.

## 2. Non-negotiable invariants

1. The uploaded original is immutable. Viewing, rotation, OCR, annotation and user correction never rewrite the original bytes.
2. Every derivative records the exact parent artifact and processing version.
3. OCR output is an observation, not a confirmed fact.
4. A user correction does not erase the original OCR output. Store it as a separate review event.
5. Every extracted field retains a source reference: document, 1-based page number, coordinate frame, bounding box and extraction provenance.
6. A field without a reliable page mapping must say that no source highlight is available. Never invent a location.
7. A source highlight is a UI overlay. It never burns into or changes the document.
8. File names, Tamil text, survey identifiers, extents, dates and source spellings are preserved exactly as extracted or supplied. Normalised search values live in separate fields.
9. Viewer status, OCR confidence, human review status and legal confidence are separate dimensions.
10. Local files and metadata must not leak into logs, analytics, crash reports or demo fixtures.

## 3. Domain model

### DocumentArtifact

Represents the original user-supplied or imported file.

Required metadata:
- artifact_id: opaque stable identifier
- case_id: owning workspace/case
- original_file_name: exact source name, escaped when displayed
- declared_mime_type: supplied by picker or source, not trusted
- detected_media_type: determined from file signature
- byte_length
- sha256
- storage_location: opaque private storage key or app-sandbox relative path, never a public URL
- source_kind: user_import, official_download, generated_copy, or migrated
- received_at
- integrity_state: pending, verified, mismatch, unreadable
- lifecycle_state: active, pending_delete, deleted
- original_is_immutable: true

The application must verify the file signature and compute the digest while streaming the file into managed storage. Extension and declared MIME type are hints only.

### DocumentDerivative

A derivative is any thumbnail, rendered page, OCR text layer, deskewed image or preview.

Required metadata:
- derivative_id
- parent_artifact_id
- derivative_kind
- page_number when page-scoped, 1-based
- content_sha256
- generator_name and generator_version
- created_at
- coordinate_frame_version
- lifecycle_state

A derivative must never replace the original. Reprocessing creates a new derivative version.

### DocumentPage

A logical page view:
- artifact_id
- page_number, 1-based
- page_width and page_height
- page_unit: pdf_point or image_pixel
- intrinsic_rotation_degrees
- render_state
- thumbnail_derivative_id, optional

PDF page dimensions use PDF page-space units. Image pages use decoded pixel dimensions. Store the source dimensions before applying viewer rotation.

### ExtractedField

An OCR or model extraction:
- field_id
- artifact_id
- page_number, 1-based
- field_key, e.g. survey_number, subdivision_number, extent, owner_name, document_date
- raw_text_exact
- parsed_value, optional
- normalised_search_value, optional and explicitly labelled
- language/script observations
- bounding_box_normalised: left, top, width, height in the unrotated page coordinate frame, each in [0,1]
- ocr_engine, ocr_engine_version, model_version
- character_confidence, optional
- field_confidence, optional
- extraction_timestamp
- review_state: unreviewed, confirmed, corrected, rejected, needs_professional_review
- source_derivative_id

Confidence is not proof of correctness. A low-confidence or ambiguous value remains visible for review and is not silently promoted.

### FieldReviewEvent

Append-only review history:
- review_event_id
- field_id
- previous_review_state
- new_review_state
- original_extracted_text
- user_entered_value, optional
- reviewer_actor_id
- reviewed_at
- reason, optional

Do not overwrite raw_text_exact. A corrected value is a separate assertion linked to the extraction it corrects.

### EvidenceOverlay

A presentation object derived from an ExtractedField:
- field_id
- page_number
- bounding_box_normalised
- overlay_style_key
- visible_state
- selected_state

Overlay geometry is mapped to the displayed page after accounting for fit mode, zoom, pan and rotation. The canonical box remains in the unrotated source coordinate frame. Rotation and viewport transforms are presentation calculations only.

## 4. Viewer interaction

Required first release:
- Open PDF and common image formats supported by the import policy.
- Continuous vertical PDF page scrolling.
- Current page indicator and page count.
- Page jump by page number.
- Thumbnail strip or page drawer for multi-page files.
- Pinch zoom and pan.
- Fit width and fit page.
- Rotate view clockwise and counter-clockwise without changing source bytes.
- Open a field from the evidence list and navigate to its source page.
- Draw a non-destructive highlight around a mapped field.
- Show the exact extracted text, field type, page number, confidence if available, and review state.
- Clear distinction between OCR text and user-confirmed value.
- Loading, empty, unsupported, corrupt, password-protected, unavailable and retry states.
- Accessible controls, screen-reader labels, dynamic text sizing and keyboard navigation where applicable.

Avoid custom editing, redaction, signatures, PDF form filling and PDF export in the first viewer release. These introduce different legal and security requirements.

## 5. Import and local file lifecycle

Use the operating system document picker. Do not request broad device storage access.

Import sequence:
1. User explicitly chooses a file.
2. Treat cancellation as a normal outcome.
3. Read from the platform-provided file handle or stream.
4. Enforce configurable size and format limits before expensive parsing.
5. Copy bytes into app-managed private storage using a streaming write.
6. Compute SHA-256 while copying.
7. Verify file signature and parseability.
8. Create the immutable DocumentArtifact record.
9. Create previews and OCR derivatives asynchronously.
10. Release any temporary picker file and platform URI access when no longer needed.

Do not assume the picker returns a durable filesystem path. iOS document providers and Android Storage Access Framework may expose temporary or content-backed access. Copy the selected bytes into managed storage before relying on them after the picker session.

Temporary files:
- Store in app-private cache or support directories, never a public shared folder by default.
- Use opaque random filenames, not the original property document name.
- Clean up abandoned import files on next launch.
- Define retention and deletion for thumbnails, rendered pages and OCR derivatives.
- On user deletion, remove original and derivatives according to the product's deletion policy and record an auditable deletion event where server sync exists.
- Never place file bytes, OCR text, owner names, addresses, survey numbers or document identifiers in logs.

Do not store document bytes, access tokens, OCR text or sensitive document metadata in shared_preferences.

## 6. Performance and reliability

- Stream large files. Do not load an unbounded document into a single Uint8List.
- Render pages on demand and release off-screen page images.
- Generate thumbnails at bounded dimensions.
- Use a bounded in-memory page cache with explicit eviction.
- Cancel obsolete rendering work after page changes or viewer disposal.
- Prevent duplicate concurrent renders of the same page and scale.
- Keep rendering and OCR work off the main UI path where supported.
- Handle low-memory conditions without losing the immutable original.
- Restore the last viewed page only if the document remains available and the user has not deleted it.
- Avoid storing passwords for encrypted PDFs. Ask the user for a password only in an explicit, transient prompt if encrypted PDFs are supported.

## 7. Security and privacy boundaries

- File type validation must inspect magic bytes and parser results, not only extension.
- Apply file-size, page-count, image-dimension and decompression-bomb limits.
- Treat document content as untrusted input. Do not execute embedded scripts, links or attachments.
- Disable automatic external link navigation by default. Confirm before opening an external URL.
- Do not automatically open embedded attachments.
- The backend upload pipeline, when implemented, must add malware scanning, private object storage, encryption, short-lived signed access, authorization checks and audit events.
- Local app sandboxing is not a substitute for device encryption or account-level access controls.
- Do not upload a document until the user has clear notice and gives an explicit action.

## 8. Coordinate and rotation contract

- Page numbers are 1-based in domain records and user-facing labels.
- Bounding boxes are stored as normalized fractions of the unrotated source page.
- Origin is top-left after converting the renderer's native coordinate system into the canonical viewer coordinate system.
- Rotation is stored separately from the source bounding box.
- A viewport transform combines page fit, zoom, pan and rotation at render time.
- Unit tests must verify all four corners and center points for 0, 90, 180 and 270 degree rotation.
- If the renderer cannot supply a stable page coordinate mapping, disable overlays for that document rather than showing approximate highlights.

## 9. Platform baseline

The PDF engine candidate is pdfrx 3.2.0:
- MIT package license.
- Android and iOS support.
- PDFium-based rendering.
- Package metadata specifies Flutter 3.50 / Dart 3.14 or later and iOS 15 or later.
- The package has a recent major release and native asset requirements. Pin and validate the exact dependency in CI before adopting it.

The native file selection candidate is Flutter's file_selector 1.1.0:
- Published by flutter.dev.
- BSD-3-Clause license.
- Native file selection on Android and iOS.
- Android SDK 21+ and iOS 12+ in its published support matrix.
- Use it for selection only. Copy the selected file into app-managed storage before relying on it.

Image viewing should initially use Flutter's built-in Image and InteractiveViewer primitives, with an explicit rotation transform and tested gesture behavior. Avoid an extra image-viewer dependency until a demonstrated requirement justifies it.

The app's iOS deployment target must be at least iOS 15 if pdfrx 3.2.0 is adopted. This must be reflected in generated Xcode project and CocoaPods configuration, not only documented.

## 10. Out of scope

- Legal authenticity certification.
- Title determination or a buy/sell recommendation.
- Automatic detection of forgery or fraud.
- Modifying, redacting, signing or annotating original PDF bytes.
- Automatic submission of uploaded documents to government portals.
- Public sharing links or public object storage.
- Treating OCR or AI extraction as official records.

## 11. Release gates

The viewer is not ready for release until:
- Android and iOS CI builds pass with the selected native PDF engine.
- A real Android device and iPhone/iPad matrix verifies import, rendering, gestures, rotation, Tamil text and lifecycle behavior.
- Accessibility and narrow-screen checks pass.
- Corrupt, encrypted, oversized and malformed documents fail safely.
- Source overlays remain aligned through zoom, pan, fit changes and all quarter-turn rotations.
- Privacy review confirms no sensitive content appears in logs or analytics.
- License and native dependency review is complete.


## 12. Implementation status

Implemented in the Flutter prototype:
- Native single-file selection through file_selector.
- App-private local copy under the application-support directory.
- Streaming SHA-256 calculation and a 50 MB import limit.
- Signature detection for PDF, JPEG, PNG and WebP. PDF header search covers the first 1,024 bytes.
- Opaque random artifact IDs and a recoverable JSON metadata index.
- Original-file lookup and deletion.
- PDF display through pdfrx 3.2.0.
- Image display with pinch zoom, pan and non-destructive quarter-turn view rotation.
- Android and iOS use the same Flutter import and viewer path.

Not implemented yet:
- OCR engine, page-level OCR derivatives or extraction pipeline.
- Evidence-field overlays and source-region navigation.
- PDF password prompt and encrypted-document support.
- Local application-level encryption, authenticated cloud sync, server malware scanning or remote audit.
- Physical Android/iOS device validation.

The import integrity state means the app copied the selected bytes, checked the supported file signature and recorded a digest. It does not establish document authenticity, official origin, legal validity or ownership.
