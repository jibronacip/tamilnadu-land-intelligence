# Initial API Contract

Draft only. Final routes and schemas should follow the first tested end-to-end journey.

## Case management
- POST /api/v1/cases
- GET /api/v1/cases
- GET /api/v1/cases/:caseId
- PATCH /api/v1/cases/:caseId
- DELETE /api/v1/cases/:caseId

## Property and parties
- POST /api/v1/cases/:caseId/properties
- PATCH /api/v1/properties/:propertyId
- POST /api/v1/cases/:caseId/parties

## Documents
- POST /api/v1/cases/:caseId/documents/upload-intent
- POST /api/v1/documents/:documentId/complete-upload
- GET /api/v1/documents/:documentId
- GET /api/v1/documents/:documentId/pages
- POST /api/v1/documents/:documentId/reprocess
- DELETE /api/v1/documents/:documentId

## Extraction review
- GET /api/v1/documents/:documentId/extractions
- PATCH /api/v1/extractions/:extractionId
- POST /api/v1/extractions/:extractionId/confirm
- POST /api/v1/extractions/:extractionId/reject

## Comparison and Q&A
- POST /api/v1/cases/:caseId/comparisons
- GET /api/v1/comparisons/:comparisonId
- POST /api/v1/cases/:caseId/questions
- GET /api/v1/answers/:answerId

## API requirements
- Authenticate and authorize every request.
- Derive tenant/case ownership from server-side identity, never from client-supplied owner IDs alone.
- Validate payloads and file metadata.
- Use idempotency keys for upload completion and expensive jobs.
- Return structured errors with safe messages.
- Never expose storage bucket keys or long-lived signed URLs.
- Apply rate limits and abuse protection.
- Record audit events for access, deletion, confirmation, and exports.
- Version APIs and extraction schemas.
