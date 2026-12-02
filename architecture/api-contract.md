# Initial API Contract

Draft for the first end-to-end citizen evidence-review MVP. All routes are versioned. Exact schemas and status enums must be validated during implementation.

## Case management
- POST /api/v1/cases
- GET /api/v1/cases
- GET /api/v1/cases/:caseId
- PATCH /api/v1/cases/:caseId
- DELETE /api/v1/cases/:caseId

Case fields: nickname, goal, language, status. Do not require full address at case creation.

## Parcel locator
- POST /api/v1/cases/:caseId/parcels
- GET /api/v1/parcels/:parcelId
- PATCH /api/v1/parcels/:parcelId
- GET /api/v1/parcels/:parcelId/identifiers

Store district, taluk, village/town, identifier system/type, survey number, subdivision, ward, block, T.S. number and patta number as separate optional fields. Preserve user-entered values and their source.

## Document intake
- POST /api/v1/cases/:caseId/documents/upload-intent
- POST /api/v1/documents/:documentId/complete-upload
- GET /api/v1/documents/:documentId
- GET /api/v1/documents/:documentId/pages
- POST /api/v1/documents/:documentId/reprocess
- DELETE /api/v1/documents/:documentId

Upload intent returns a short-lived upload target. Validate actual file type, size, checksum and malware status server-side. Never expose storage bucket keys.

## Extraction and human review
- GET /api/v1/documents/:documentId/extractions
- GET /api/v1/extractions/:extractionId/source-region
- PATCH /api/v1/extractions/:extractionId
- POST /api/v1/extractions/:extractionId/confirm
- POST /api/v1/extractions/:extractionId/reject

An extraction stores raw text, parsed candidate, normalisation separately, field key, page, bounding box, language/script, OCR engine/version, confidence and status. Confirmation creates an immutable review event. It does not overwrite raw OCR.

## Evidence comparison
- POST /api/v1/cases/:caseId/comparisons
- GET /api/v1/comparisons/:comparisonId
- GET /api/v1/cases/:caseId/issues

Comparison output must include compared field, source extraction IDs, raw values, parsed values, comparison method, result state, limitations and review state. Do not return a single title or risk score.

## Action plans
- POST /api/v1/cases/:caseId/action-plans
- GET /api/v1/action-plans/:actionPlanId
- PATCH /api/v1/actions/:actionId

Each action references the issue/evidence IDs, required evidence, suggested authority/professional category, official source URL, source checked date and deadline state. Draft documents require explicit user review.

## Questions and exports
- POST /api/v1/cases/:caseId/questions
- GET /api/v1/answers/:answerId
- POST /api/v1/cases/:caseId/exports
- GET /api/v1/exports/:exportId
- DELETE /api/v1/exports/:exportId

Answers cite source records and document page/field references. Exports mask personal identifiers by default and include scope/disclaimer.

## Source-check registry (future gated capability)
- POST /api/v1/cases/:caseId/source-checks
- GET /api/v1/source-checks/:sourceCheckId

Only implement connectors after authorised documented interfaces are available. Store query scope, retrieval time, result state and source version. Do not scrape private endpoints or bypass CAPTCHA.

## API requirements
- Authenticate and authorize every request.
- Derive tenant/case ownership from server-side identity, never client-supplied owner IDs alone.
- Validate payloads, file metadata and upload completion.
- Use idempotency keys for upload completion and expensive jobs.
- Return structured errors with safe messages.
- Never expose storage bucket keys or long-lived signed URLs.
- Apply rate limits and abuse protection.
- Record audit events for access, deletion, confirmation, correction and exports.
- Version APIs and extraction schemas.
- No document contents or personal identifiers in application logs.
- Enforce deletion across originals, page images, OCR, embeddings, caches and exports according to retention policy.
