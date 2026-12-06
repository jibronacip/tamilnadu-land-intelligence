# ADR 0010 — Private Tamil-English document OCR pipeline

- Status: Accepted as the first implementation baseline. Production activation remains gated on representative benchmark results and operational review.
- Date: 2026-12-06
- Owners: Product engineering

## Context

Tamil Nadu land records are commonly scanned, photographed, or mixed-language documents. OCR must preserve the source page, text region, language, confidence and geometry so a human can verify each result. A general-purpose cloud OCR API would introduce document egress, recurring per-page costs and a separate data-processing dependency.

The existing backend already stores documents privately, scans them for malware, records page derivatives and exposes append-only human field reviews. A durable worker must connect these pieces without allowing unscanned files into OCR.

## Decision

Use PaddleOCR 3.7.0 with PP-OCRv5 Tamil recognition mode as the first self-hosted OCR engine. The official multilingual model list identifies the Tamil recognizer as supporting Tamil and English. Use the CPU PaddlePaddle 3.2.0 inference runtime as the reproducible baseline. Use PDFium via pypdfium2 for PDF page rendering and Pillow for JPEG/PNG input.

The OCR service runs as a local process or private-network worker. It reads source documents from configured private storage and writes page derivatives back to the same private storage. It does not send document bytes, OCR text or extracted fields to an OCR SaaS endpoint. Model weights are downloaded to a private local cache during environment bootstrap; this is model acquisition, not document processing.

## Pipeline

1. Uploads enter quarantine and a transactional scan outbox.
2. The ClamAV scan worker marks clean documents available and enqueues OCR in the same database transaction. Infected files never enter the OCR queue.
3. The OCR worker claims jobs using PostgreSQL row locks, SKIP LOCKED and lease tokens.
4. The worker downloads a source file to a private temporary directory, enforces source/page/pixel/time limits, renders pages and runs PaddleOCR.
5. Rendered derivatives are stored privately with SHA-256 checksums. Page dimensions and OCR regions use the normalized-top-left-unrotated-v1 coordinate frame.
6. One transaction persists the extraction run, page records, raw text regions, confidence, geometry, processing state and outbox completion.
7. A bounded retry policy records safe error codes. Human corrections remain append-only review events; original OCR text is never overwritten.

OCR fields use field_key=ocr_text. This baseline performs text recognition only. It does not infer survey identifiers as authoritative values, parcel boundaries, ownership, title validity, encumbrances or legal conclusions.

## Resource limits

Initial defaults: 50 MiB source file, 100 pages, 200 DPI, 4,096 pixels per side, 8 million pixels per page, 100 million rendered pixels per document, four CPU threads, 15-minute job timeout and five attempts with exponential backoff. Limits are configurable within hard bounds. Production sizing must be based on observed memory, latency and queue throughput.

## Validation and production gate

The vendor publishes a 94.2% Tamil recognition score on its own 2,121-image evaluation set. This is not a Tamil Nadu land-record accuracy claim. Before enabling real documents, benchmark a permissioned and representative corpus covering Patta, Chitta, A-Register, FMB, TSLR, EC and registration scans, including low-resolution, skewed, stamped, handwritten and mixed Tamil-English pages.

Track character error rate, word error rate, field-level exact match for manually annotated test labels, page-render failures, throughput, peak memory and confidence calibration. Split by document source and quality. Keep low-confidence results visible for human review. Do not use OCR output alone to assert ownership or legal status.

## Privacy, security and operations

- No third-party OCR API or document egress.
- Private storage only; temporary working directories are permission-restricted and deleted after processing.
- Never log document text, image bytes, access tokens or private storage credentials.
- Model-cache directory is private and excluded from Git.
- Keep the worker disabled by default. It requires configured private storage and the malware scan stage.
- Production deployment requires an isolated worker identity, least-privilege storage/database access, resource limits, queue monitoring, backup/retention controls and an incident process.
- Verify all model and dependency licenses before distributing a production image or mobile bundle.

## Consequences

The baseline has no per-page OCR SaaS fee and keeps source documents within the deployment boundary. It requires CPU/memory capacity, model storage and benchmark operations. PaddleOCR model quality on actual land records remains unproven until the project runs its own reviewed corpus. The engine is behind a processor interface so a later benchmark can justify a replacement without changing the database or review workflow.
