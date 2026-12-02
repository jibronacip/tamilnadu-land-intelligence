# Document Review Workflow

## Supported pipeline
- Validate file type, size, page count, and malware status.
- Preserve original file and calculate a checksum.
- Detect language and document orientation.
- OCR each page and retain layout and confidence.
- Classify document type with a confidence score.
- Extract candidate fields into a typed schema.
- Link every candidate field to page and region provenance.
- Ask the user to confirm, correct, or mark unknown.
- Compare only confirmed values by default.
- Generate a discrepancy report with source links.

## Human review requirements
- Low-confidence OCR must be visibly flagged.
- Handwriting, seals, marginal notes, and damaged scans need manual review.
- Names and place names must not be silently autocorrected.
- Extent conversion must retain the original unit and string.
- Missing fields must remain missing, not be inferred from context.
- Document classification must be user-correctable.

## Quality metrics
- Character error rate by language and document quality.
- Field-level precision and recall.
- Exact match rate for critical identifiers.
- User correction rate.
- Document classification accuracy.
- Provenance completeness.
