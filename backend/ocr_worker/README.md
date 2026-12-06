# Local OCR worker

This worker processes only documents that have passed the backend malware scan. It runs on the same host or private network as the API and private object storage. The source document and rendered page images are never sent to an OCR SaaS API.

## Engine baseline

- PaddleOCR 3.7.0 with PP-OCRv5 and Tamil recognition mode.
- The Tamil recognizer also supports English and Latin numerals.
- PDF rendering uses PDFium through pypdfium2. JPEG/PNG decoding uses Pillow.
- Model weights are cached locally under OCR_MODEL_CACHE_DIR through PaddleX's PADDLE_PDX_CACHE_HOME setting.
- OCR output contains raw text regions, confidence and page-relative bounding boxes. It does not infer ownership, title validity, legal status or parcel identity.

The vendor's 94.2% Tamil score is from its own 2,121-image evaluation set. It is not a measured accuracy figure for Tamil Nadu land records. Before production use, benchmark a permissioned, representative sample across Patta, Chitta, A-Register, FMB, TSLR, EC and registration scans. Keep a human review step.

## Isolated environment

Use Python 3.12. The current Arch host's system Python is not the OCR runtime.

1. Install the uv binary into the project tools directory, outside the repository.
2. Set UV_PYTHON_INSTALL_DIR to $HOME/.local/share/tli-tools/tamilnadu-land-intelligence/python and UV_CACHE_DIR to the matching uv-cache directory.
3. Run uv python install 3.12.16 and create the ocr-venv with uv venv --python 3.12.16.
4. Install the fully pinned dependency set with uv pip install --python $HOME/.local/share/tli-tools/tamilnadu-land-intelligence/ocr-venv/bin/python --requirement backend/ocr_worker/requirements.lock.

The direct dependency pins are in requirements.txt. The tested transitive environment is frozen in requirements.lock.

The CPU PaddlePaddle wheel is pinned. No GPU, system package or global Python package is required. The first model run downloads model weights from the configured model source into the local cache. Restrict that egress to model bootstrap. Do not send property documents to model providers. The verified baseline was installed with Python 3.12.16, PaddlePaddle 3.2.0, PaddleOCR 3.7.0, pypdfium2 5.15.2 and Pillow 13.0.0.

## Worker configuration

Set these values in the backend's local environment file. Do not commit secrets.

- DOCUMENT_OCR_PROVIDER=paddleocr
- DOCUMENT_SCANNER_PROVIDER=clamav
- DOCUMENT_STORAGE_PROVIDER=local for local development, or configure private S3 storage
- OCR_PYTHON_EXECUTABLE to the isolated venv's Python executable
- OCR_WORKER_SCRIPT=./ocr_worker/process_document.py
- OCR_MODEL_CACHE_DIR to a private, persistent local cache directory

Start the worker with npm run worker:document-ocr. The scan worker remains separate and must run first. Only a clean scan enqueues OCR.

## Processing limits

Defaults are 200 DPI, at most 100 pages, 4,096 pixels per side, 8 million pixels per page, 100 million total rendered pixels per document, four CPU threads and a 15-minute processing timeout. The backend upload limit remains 50 MiB. These limits are configurable within hard bounds.

The outbox uses PostgreSQL row locks, SKIP LOCKED, lease tokens, stale-lease recovery and five bounded attempts with exponential backoff. The worker commits page metadata, extraction run, OCR regions, document state and outbox completion in one transaction. A crash before commit leaves no partial OCR rows. Unreferenced derivatives are eligible for the existing delayed storage-orphan cleanup.

## Output contract

Every OCR region is saved as field_key=ocr_text, preserving the engine's exact text. Coordinates are normalized against the unrotated source page using normalized-top-left-unrotated-v1. Full-page derivatives and separate JPEG navigation thumbnails (maximum 480 pixels per edge, 1 MiB) have SHA-256 checksums and remain in private storage. Thumbnail objects use the same private derivative namespace, are included in deletion and orphan-reference checks, and are served only through the authenticated thumbnail endpoint. No semantic extraction or title/ownership conclusion is generated.

The current worker is an OCR baseline, not a certified land-record reader. Validate output against reviewed Tamil and English fixtures before enabling it for real property records.
