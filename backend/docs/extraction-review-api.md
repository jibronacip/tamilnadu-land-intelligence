# Document extraction and field review API

## Scope

This API exposes OCR/extraction runs and their page-level field provenance to
authorized case members. It records human confirmation, correction, rejection
and unreadable decisions as append-only events. It does not run OCR, create
extraction runs, certify document authenticity or interpret legal effect.

Only document versions that have passed malware scanning and are available to
the case can expose extraction results or accept reviews.

## Read extraction results

`GET /api/v1/cases/:caseId/documents/:documentVersionId/extractions`

Requires a valid OIDC access token and active case membership. All active
members, including viewers, may read extraction results.

The response contains:

- `runs`: engine name/version, languages, run status and times. Internal
  engine configuration is not exposed.
- `fields`: exact raw text, parsed and normalized values, language, confidence,
  page number and dimensions, normalized page bounding box, coordinate-frame
  version, engine provenance and ordered review-event history.

The API preserves raw extracted text. A parsed or normalized value is not a
human-confirmed fact. The client must show extraction and review states
separately.

## Append a field review

`POST /api/v1/cases/:caseId/documents/:documentVersionId/extractions/:extractionRunId/fields/:fieldExtractionId/reviews`

Allowed roles: owner, editor and reviewer. Viewers are read-only.

Example confirmation:

```json
{ "action": "confirmed", "reason": "Compared with the source page." }
```

Example correction:

```json
{
  "action": "corrected",
  "submittedValue": { "value": "142/3A" },
  "reason": "The source image shows the final subdivision character."
}
```

Actions are `confirmed`, `corrected`, `rejected` and `unreadable`.
A correction requires a JSON replacement value. Replacement values are limited
to 8 KiB. Other actions do not accept a replacement value.

Each review appends an `app.field_review_events` row containing the previous
parsed value (or the original raw text when no parsed value exists), submitted
value, action, reviewer and optional reason. It never updates
`app.field_extractions`. The audit event stores only the action and field key,
not document text, parsed values or the review reason.

The route verifies that the extraction run and field belong to the requested
document version and case. A field from another case, run or document version
is not reviewable. Unavailable, quarantined, rejected and deletion-pending
document versions return not found.

## Current limitations

- The extraction tables and review API are available, but no production OCR
  engine or durable OCR worker is connected.
- The API does not create extraction runs or extracted fields. Those records
  must come from a future trusted processing worker.
- The API does not declare a field confirmed merely because a review event
  exists. Consumers should use the latest ordered review event and preserve
  the full history.
- The API is not a title or ownership decision service. A confirmed OCR field
  only means a reviewer confirmed what the source page appears to contain.

## Tests

`npm test -- --test-name-pattern="extraction|field review"` covers member
access, unavailable document versions, source provenance, reviewer permissions,
append-only corrections, invalid payloads and authentication fail-closed
behavior. The complete backend suite remains the required regression check.
