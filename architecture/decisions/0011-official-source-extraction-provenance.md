# ADR 0011: Official source OCR extraction and provenance

- Status: Accepted for implementation
- Date: 2026-12-06

## Context

Official source documents require a separate permission model from user-submitted case documents. A malware-clean file is not automatically authorized for extraction, derivative generation, display or redistribution. OCR output must remain traceable to the exact source metadata version and page.

## Decision

- Keep official-source extraction in a separate outbox and separate immutable extraction/page/text-region tables. Do not mix it with case-document extraction rows.
- Queue OCR only after a clean scan and only when the latest permission is approved, currently valid, and allows storage, extraction and derivative creation.
- Recheck permission at claim and immediately before persistence. If permission is revoked during OCR, discard output and remove generated derivatives.
- Store source document checksum, OCR engine/version/configuration/languages, page dimensions/rotation and derivative checksums. Store OCR text in a private checksum-bound payload object, not database rows. Keep per-region text checksum, language, confidence, normalized bounding box and coordinate-frame version in immutable provenance rows.
- Bind every page and text region to the exact source document and source metadata version with composite foreign keys. Make extraction runs, pages and text regions append-only.
- Revocation cancels queued work, waits for active extraction leases, and deletes original bytes, OCR text payloads and persisted page derivatives while retaining non-content metadata/audit records.
- Do not expose extracted text or derivatives until a separate endpoint enforces current display permission, authentication and citation requirements.

## Consequences

- OCR results are evidence for human review, not verified facts or legal conclusions.
- Display and redistribution rights remain independent from extraction rights.
- The worker reuses the existing Tamil-English PaddleOCR processor but does not reuse case-document database records.
- The source register remains link-only until explicit written permission is recorded.
