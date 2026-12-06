# Backend Foundation

Status: Node.js API foundation, provider-neutral OIDC JWT verification adapter, case workspace, parcel identifier review and evidence correlation endpoints, private streamed uploads, S3-compatible storage adapter, authorized clean-document downloads, ClamAV scan worker wiring, a durable PaddleOCR 3.7.0 / PP-OCRv5 Tamil-English worker, per-version and case-wide deletion orchestration, and delayed storage-orphan reconciliation. The OCR pipeline has passed a real synthetic Tamil-English inference and upload-to-review integration test. The OCR worker remains disabled by default. No identity provider or production object-storage account is selected or configured. Real S3 and ClamAV service integrations, representative land-record benchmarking, backup/restore automation and cloud deployment remain unverified.

## Prerequisites

- Node.js 22 or later.
- npm 10 or later.
- Docker Engine and Docker Compose plugin for the local PostgreSQL service.

## Start the local database

From the repository root:

```bash
cp .env.example .env
```

Set a private local value for `POSTGRES_PASSWORD`. Keep `DB_PASSWORD` equal to it. Then start PostgreSQL:

```bash
docker compose up -d postgres
docker compose ps
```

Wait until the PostgreSQL container reports `healthy`. The database port binds to `127.0.0.1:5432` and is not exposed to other machines.

## Install and run the API

From the repository root:

```bash
cd backend
cp .env.example .env
```

Set `DB_PASSWORD` in `backend/.env` to the same local password used by PostgreSQL. Then install dependencies and apply migrations:

```bash
npm ci
npm run db:migrate
npm run check
npm test
npm run dev
```

The API listens on `http://localhost:4000` by default.

The evidence search endpoint is a bounded citation-retrieval primitive, not a public assistant. It accepts one source document ID, one page number and one exact text query (up to 120 characters). The route requires a verified OIDC bearer token. The retrieval service independently checks the latest source version, clean scan, active permission, deletion state and checksum-bound OCR payload. Assistant access requires explicit `automated_access` and `commercial_use` permission in addition to storage, extraction and display permissions. No seeded source currently grants those rights, so the endpoint returns no evidence for the six link-only catalogue entries. The endpoint returns matched OCR regions and their exact citations only. It does not produce legal guidance or generated answers.

Available endpoints:

- `GET /health/live`: process liveness. Does not call the database.
- `GET /health/ready`: readiness check. Returns HTTP 503 when PostgreSQL is unavailable.
- `GET /api/v1`: API version and foundation status.
- `GET /api/v1/sources`: public, read-only official source registry. Supports `q`, `category`, `limit` and `offset`.
- `GET /api/v1/sources/:sourceId/versions`: public source metadata version history.
- `POST /api/v1/sources/evidence/search`: authenticated, exact-page OCR text search. Requires current source permissions for storage, extraction, display, automated access and commercial use. It returns matching OCR regions with immutable page/region citations. It does not search across documents, build a text index or generate answers. It returns no-store responses and fails closed when private storage or permission is unavailable.

To stop the API, press Ctrl+C. To stop PostgreSQL while retaining its data, run `docker compose down` from the repository root. To permanently remove the local database volume, run `docker compose down -v`. This deletes local database data.

## Environment variables

The backend validates its configuration at startup. See `.env.example` for the full list.

- `NODE_ENV`: development, test or production.
- `PORT`: HTTP listening port.
- `LOG_LEVEL`: Pino log level.
- `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`: PostgreSQL connection.
- `DB_SSL`: enable TLS with certificate verification. Do not disable TLS for a remote production database.
- `CORS_ORIGINS`: comma-separated browser origins allowed by the API.
- `DOCUMENT_STORAGE_PROVIDER`: `disabled`, `local` or `s3`. Local is development-only. Production rejects local storage.
- `DOCUMENT_STORAGE_ROOT`: private local filesystem root. Keep it outside public/static directories and outside source control.
- `S3_ENDPOINT`, `S3_REGION`, `S3_BUCKET`, `S3_ACCESS_KEY_ID`, `S3_SECRET_ACCESS_KEY`, `S3_FORCE_PATH_STYLE`: explicit S3-compatible endpoint and credentials. Production endpoints must use HTTPS. Store credentials in a secret manager, not source control. The bucket must have public access blocked and encryption at rest enabled.
- `DOCUMENT_SCANNER_PROVIDER`: `disabled` or `clamav`. Keep it disabled until a trusted ClamAV daemon is reachable.
- `CLAMAV_HOST`, `CLAMAV_PORT`: trusted ClamAV daemon TCP endpoint. Configure its stream limit to at least 50 MiB.
- `DOCUMENT_OCR_PROVIDER`: `disabled` or `paddleocr`. Keep it disabled until the isolated Python runtime, private model cache, ClamAV and storage settings are ready.
- `OCR_PYTHON_EXECUTABLE`, `OCR_WORKER_SCRIPT`, `OCR_MODEL_CACHE_DIR`: isolated Python 3.12 executable, OCR runner script and private model cache.
- `OCR_TIMEOUT_MS`, `OCR_PAGE_DPI`, `OCR_MAX_PAGES`, `OCR_MAX_SIDE`, `OCR_MAX_PAGE_PIXELS`, `OCR_MAX_TOTAL_PIXELS`, `OCR_CPU_THREADS`: bounded rendering and inference settings. See `ocr_worker/README.md`.
- `OIDC_ISSUER`, `OIDC_AUDIENCE`, `OIDC_JWKS_URL`: all three are required together to enable authenticated case and source-evidence routes. Obtain the exact values from your selected identity provider. Never guess issuer or JWKS values.

Never commit either root or backend `.env` files. Do not use local credentials in deployed environments.

## Database migrations

Migrations live in `db/migrations` and follow the filename pattern `NNNN_description.sql`. Run them with:

```bash
npm run db:migrate
```

The runner obtains a PostgreSQL advisory lock, records applied migration names and SHA-256 checksums in `public.schema_migrations`, and rejects changes to migrations already applied. Add a new migration instead of editing an applied migration.

The initial schema uses `gen_random_uuid()` and targets PostgreSQL 13 or later. The migration runner applies the SQL; Docker Compose does not auto-run migrations.

## Current API boundaries

- Case routes require a verified OIDC bearer token. The adapter validates the token signature against the configured JWKS, issuer, audience and allowed algorithms. It maps the issuer/subject pair to an internal user. With OIDC unset, case routes fail closed with HTTP 503. No identity provider has been selected or configured yet.
- `GET /api/v1/cases` lists only cases where the authenticated user has membership. `POST /api/v1/cases` creates a case, owner membership and audit event in one database transaction. `GET /api/v1/cases/:caseId` returns a case only to a member and returns 404 for non-members.
- `GET /api/v1/cases/:caseId/parcels` lists parcels and their identifiers for a member. `GET /api/v1/cases/:caseId/parcels/:parcelId` returns a parcel only when it belongs to that case and the caller is a member. `POST /api/v1/cases/:caseId/parcels` creates a parcel and its submitted identifiers in one transaction. Only owner/editor roles can create parcels; reviewer/viewer roles are read-only.
- `POST /api/v1/cases/:caseId/parcels/:parcelId/identifiers` appends an identifier. `POST /api/v1/cases/:caseId/parcels/:parcelId/identifiers/:identifierId/reviews` appends a human confirmation, correction, rejection or unreadable event. Corrections never overwrite the original identifier.
- `GET /api/v1/cases/:caseId/identifier-correlations` lists evidence relationships. `POST /api/v1/cases/:caseId/identifier-correlations` proposes a relationship between two identifiers in the same case. A proposal can cite a source document version, exact page, and extracted field. The API verifies that the page and extracted field belong to that version and that the version belongs to the case. `POST /api/v1/cases/:caseId/identifier-correlations/:correlationId/reviews` records an accepted, rejected or needs-more-evidence decision. Only owner/editor roles propose links; owner/editor/reviewer roles review them. Acceptance requires an official reference or source document.
- `POST /api/v1/cases/:caseId/spatial-validation-reports` registers a geometry-free validation report snapshot against its dataset ID and source SHA-256. Only owner/editor roles can register reports. Duplicate dataset/checksum pairs in the same case return HTTP 409. `GET` on this route lists registered reports. `GET /:reportId` returns the report and its review history. `POST /:reportId/reviews` appends a reviewer decision with the feature ID in the JSON body for an invalid feature. Owner/editor/reviewer roles can review; viewers are read-only. Decisions are `confirmed_issue`, `source_data_check`, `not_actionable` or `deferred`. They do not alter geometry or change the original validation result. The API registration endpoint accepts up to 1,000 feature findings per report and a request body up to 1 MiB. It validates report structure and consistency, but it does not independently rerun PostGIS or verify the original source file bytes. Treat registered reports as submitted evidence tied to a claimed checksum, not as a server-certified survey result.
- `POST /api/v1/cases/:caseId/documents` reserves a 30-minute idempotent upload session. `PUT /api/v1/cases/:caseId/documents/:uploadId/content` streams raw bytes as `application/octet-stream` with a 15-minute hard transfer deadline. Migration 0014 records the active transfer start time; case deletion waits while a transfer is within its 20-minute recovery window. An abandoned transfer becomes eligible for cleanup after that window. `GET /api/v1/cases/:caseId/documents` lists metadata for case members.
- `GET /api/v1/cases/:caseId/documents/:documentVersionId/content` streams a document only when the caller is a case member and the version is both malware-clean and available. Downloads use attachment disposition, no-store caching, stored-size verification and metadata-only audit events.
- `GET /api/v1/cases/:caseId/documents/:documentVersionId/extractions` returns extraction runs, every source page (including pages with no detected text), page dimensions/rotation/render status, raw and parsed fields, OCR engine metadata, exact source-page provenance, and append-only review history for a clean, available document version. `GET /api/v1/cases/:caseId/documents/:documentVersionId/pages/:pageNumber/preview` streams a private rendered page derivative only to active case members when the source version is malware-clean and available. `GET /api/v1/cases/:caseId/documents/:documentVersionId/pages/:pageNumber/thumbnail` serves a separately generated JPEG thumbnail capped at 1 MiB. Both endpoints verify SHA-256 and set private no-store headers. The extraction page inventory reports whether a thumbnail exists. `POST /api/v1/cases/:caseId/documents/:documentVersionId/extractions/:runId/fields/:fieldId/reviews` appends a `confirmed`, `corrected`, `rejected` or `unreadable` review event and a metadata-only audit event. The optional `fieldKey` allow-list stores a human-assigned semantic classification (`owner_name`, `survey_number`, `subdivision_number`, `extent`, `document_date`, `registration_number`, `village`, `taluk`, `district`, `patta_number`, `tslr_number`, or `ocr_text`) on the review event, not on the immutable OCR extraction row. Older clients default to `ocr_text`. Only owner/editor/reviewer roles can submit reviews; viewers are read-only. Corrections never overwrite raw extraction values.
- `POST /api/v1/cases/:caseId/natham-investigation/triage`, `POST /api/v1/cases/:caseId/natham-investigation/`, and `PATCH /api/v1/cases/:caseId/natham-investigation/:investigationId` accept up to 50 `sourceFieldIds`. The API links only the latest confirmed/corrected review event for each field, and only from clean, available documents in the same case. The saved revision records immutable field/review-event links. Detail reads return the exact source page, raw OCR text, reviewed value, document version and engine metadata. Document deletion cascades remove these links. It does not copy OCR text into the Natham input snapshot or automatically interpret extracted text as a legal classification. See [Natham investigation triage API](docs/natham-investigation-triage.md).
- `POST /api/v1/cases/:caseId/documents/:documentVersionId/deletion-requests` lets an owner/editor request deletion. It marks the version unavailable immediately and queues durable cleanup. The deletion worker waits for active scans, removes the original, full-page derivatives and page thumbnails, removes linked comparison runs and OCR/review data through database cascades, then removes the version metadata. A failed storage deletion remains queued for retry.
- `DELETE /api/v1/cases/:caseId` lets the case owner request complete case deletion. The case is blocked from new operations immediately. All document versions are queued for deletion, active uploads are allowed to finish or time out, and the case row is removed only after document versions are gone. Remaining upload-session objects enter delayed orphan cleanup.
- Uploads accept PDF, JPEG and PNG only, enforce 50 MiB using streamed bytes, validate signatures and SHA-256, and write to a private quarantine location. Successful receipt creates a pending scan outbox event. Quarantined, pending, rejected and failed-scan documents are never downloadable.
- `DOCUMENT_STORAGE_PROVIDER=s3` enables the S3-compatible adapter for upload, scan and download. The adapter uses streaming multipart upload and does not create public URLs. Configure a private bucket, public-access blocking, encryption at rest, HTTPS and least-privilege credentials before use. The deletion adapter enumerates and purges all object versions and delete markers for a key, so grant the worker the required version-list and version-delete permissions. No real provider account has been connected or tested.
- `npm run worker:documents` starts the document scan worker. It requires `DOCUMENT_SCANNER_PROVIDER=clamav` and a configured private storage adapter. It claims scan jobs with `SKIP LOCKED` and unique lease tokens, recovers stale claims, streams quarantined files to ClamAV, marks clean files available, queues OCR in the same transaction, rejects infected files without queuing OCR, and retries scanner failures with bounded backoff.
- `npm run worker:document-ocr` starts the private PaddleOCR worker. It requires a clean malware scan, configured private storage, ClamAV scan-stage configuration and an isolated Python 3.12 environment. It uses a durable outbox, lease tokens, five bounded attempts, PDFium page rendering, strict pixel/page/time limits, private derivatives with checksums and source-linked Tamil/English OCR regions. It is disabled by default. See `ocr_worker/README.md` and [ADR 0010](../architecture/decisions/0010-private-tamil-english-document-ocr.md).
- `npm run worker:document-deletions` starts the per-version deletion worker. It removes the original and page derivatives, purges all S3 object versions/delete markers, removes linked comparison/OCR records, and retries storage failures with durable leases.
- `npm run worker:case-deletions` completes case deletion after all document versions are removed and active uploads have settled. It removes residual upload-session objects before deleting the case row.
- `npm run worker:storage-orphans` inventories only `quarantine/` and `derivatives/`. It considers objects only after the configured 48-hour default grace period, queues candidates, waits another hour, and rechecks all document, page, upload-session and active deletion-job references before deleting. It scans incrementally and retries failed removals. Configure `STORAGE_ORPHAN_GRACE_HOURS` between 24 and 720 and `STORAGE_ORPHAN_SCAN_INTERVAL_MS` between 60 seconds and 24 hours. Both deletion workers support local and S3-compatible adapters. A real ClamAV daemon and S3 account have not been connected.
- The health endpoints are operational checks, not proof of application-level readiness for a production launch.
- Database connectivity uses a bounded connection pool and query timeout.
- HTTP security headers, JSON body limits, CORS allow-listing, basic rate limiting and redacted request logging are enabled.
- Logs must not include document contents, OCR text, Aadhaar/PAN values, credentials or signed URLs.
- The API is a modular monolith foundation. OCR and other long-running workloads will move to separately managed workers when those workflows are implemented.

## Spatial data preflight

The initial spatial ingestion proof of concept is deliberately limited to synthetic GeoJSON. It does not download, scrape or connect to TNGIS, Tamil Nilam, Collabland or TNGLMS. Local development and backend CI use the PostGIS-enabled `postgis/postgis:17-3.7` image.

- `src/spatial/geojson-preflight.js` checks a GeoJSON FeatureCollection, stable feature IDs, Polygon/MultiPolygon structure, coordinate ranges and closed rings.
- The dataset manifest must identify the source, authority, access timestamp, CRS, exact source-file SHA-256 checksum and explicit rights for access, commercial use, storage, derivative creation and display. The CLI hashes the raw input bytes and blocks a mismatch.
- Non-synthetic datasets require a written approval reference. A missing or false permission blocks preflight.
- The first validator accepts RFC 7946 longitude/latitude coordinates tagged as `OGC:CRS84`. Other CRSs need a separately documented and tested transformation process.
- The structural preflight does not validate polygon topology, positional accuracy, cadastral authority, legal boundaries or ownership. `src/spatial/postgis-geometry-validator.js` exposes `inspectPolygonalGeometry`, which runs `ST_IsValid` and `ST_IsValidReason` against a supplied polygon and explicit source SRID. It assigns the SRID but does not reproject coordinates. The caller must establish the CRS first.
- `src/spatial/geojson-batch-validator.js` validates a preflighted batch in one PostGIS query and returns a feature-level report in source order, with valid/invalid totals. It enforces unique IDs and a 5,000-feature maximum.
- `src/spatial/validation-report.js` builds a versioned JSON report with dataset provenance, source checksum, preflight issues, aggregate counts and per-feature review state. It deliberately excludes source geometry and does not make legal or positional-accuracy claims. The CLI can validate up to 5,000 features; the current case API registration endpoint accepts up to 1,000 findings per report. The API uses strict allow-listed report schemas and rejects unknown fields, including geometry.
- Run the complete validation pipeline with `SPATIAL_DATABASE_URL=postgresql://landintel:<your-local-password>@127.0.0.1:5432/land_intelligence npm run spatial:validate -- --manifest test/fixtures/spatial/synthetic-manifest.json --geojson test/fixtures/spatial/synthetic-parcels.geojson`. The command performs checksum/rights/structure preflight first, then PostGIS topology checks. It does not write parcel geometry to the database.
- Add `--report ./reports/spatial-validation.json` to save the versioned report. The CLI creates the destination with restrictive file permissions, refuses to overwrite an existing file and refuses a report path matching either input file. Ensure the parent directory exists and is private.
- Exit codes: 0 means every feature passed topology checks, 1 means preflight or execution failed, and 2 means the batch needs human review because one or more geometries are invalid.
- The PostGIS validity check follows the OGC 2D topology rules. It does not measure positional accuracy or validate vertical/Z geometry. Invalid geometries are reported, never silently repaired.
- Run the sample using `npm run spatial:preflight -- --manifest test/fixtures/spatial/synthetic-manifest.json --geojson test/fixtures/spatial/synthetic-parcels.geojson`. The fixture is synthetic and does not represent a real parcel.
- To run the PostGIS test locally, start the database from the repository root with `docker compose up -d postgres`, apply migrations with `npm run db:migrate` from `backend/`, then run `SPATIAL_TEST_DATABASE_URL=postgresql://landintel:<your-local-password>@127.0.0.1:5432/land_intelligence npm test -- --test-name-pattern="PostGIS"`. Run the database immutability integration test with the same connection variable and `npm test -- --test-name-pattern="spatial evidence rows"`. Recompute `sourceSha256` whenever the source file changes.
- Spatial report registration is available at `POST /api/v1/cases/:caseId/spatial-validation-reports`; listing and detail are available at `GET /api/v1/cases/:caseId/spatial-validation-reports` and `GET /api/v1/cases/:caseId/spatial-validation-reports/:reportId`. Owners and editors can register reports. Migration 0013 adds database triggers that reject direct updates and deletes of spatial report snapshots and review events. Parent-driven case-deletion cascades remain allowed. Review events are scoped to a case, report ID, exact source checksum and feature ID. A new source checksum creates a separate report version. The registration endpoint validates report structure and the claimed checksum format, but does not receive the original GeoJSON, independently verify its bytes or rerun PostGIS. Review reasons must not contain personal identity numbers, credentials or private document text.
- See [Spatial Data Access Assessment](../research/spatial-data-access-assessment.md) and [ADR 0009: Spatial Data and Parcel Geometry](../architecture/decisions/0009-spatial-data-and-parcel-geometry.md).

Run the backend tests with `npm test` and syntax checks with `npm run check`. To include the real database document-flow integration test, point `DOCUMENT_FLOW_TEST_DATABASE_URL` at a disposable database after applying all migrations, then run `npm test`. The standard integration test injects a test-only principal, uses local private storage and synthetic scan/OCR fixtures. To run real PaddleOCR inference end to end, set `DOCUMENT_FLOW_REAL_OCR_TEST=1`, configure `DOCUMENT_FLOW_REAL_OCR_TEST_DATABASE_URL` for a separate disposable migrated database (do not reuse `DOCUMENT_FLOW_TEST_DATABASE_URL`, since Node runs test files in parallel), and ensure `OCR_PYTHON_EXECUTABLE` and `OCR_MODEL_CACHE_DIR` point to the isolated Python 3.12 runtime and cached Tamil model weights. The real fixture is generated synthetic Tamil-English text. Both tests inject a test-only malware-clean scan result; neither contacts Cognito or a production ClamAV service. Run the disposable local PostgreSQL backup/restore drill with `LOCAL_BACKUP_DRILL_CONFIRM=synthetic-local-roundtrip npm run backup:drill`. It verifies a synthetic PostgreSQL dump/restore and local private-object copy/restore, then removes temporary databases and files. It requires local PostgreSQL client tools. It does not test S3 or production backup controls. See [Backup, Restore and Retention Policy](docs/backup-restore-retention.md) for scope and limitations.

## Data model

The PostgreSQL migrations cover user identity references, case ownership and membership, parcel identifiers, immutable document versions, page derivatives, OCR runs, extracted fields, human review events, comparison findings and metadata-only audit events. Migration 0002 adds append-only identifier review events and case-scoped identifier correlation proposals with review history. Migration 0003 adds idempotent upload reservations and a transactional document-processing outbox. Migration 0004 aligns upload-session deletion with document deletion. Migration 0005 adds scan-worker lease tokens and stale-claim recovery. Migration 0006 adds durable document deletion jobs with lease recovery and retry state. Migration 0007 adds delayed orphan cleanup jobs and resumable private-object inventory checkpoints. Migration 0008 adds durable case deletion orchestration. Migration 0009 adds account lifecycle and token invalidation fields. Migration 0010 adds exact source-page and extracted-field provenance to identifier correlations. Migration 0011 adds the same provenance references to parcel-identifier review events. Migration 0012 adds spatial validation report snapshots and review events. Migration 0013 enforces database-level immutability for spatial reports and review events while preserving parent-driven deletion cascades. Migration 0014 records upload transfer start times so case deletion can distinguish active uploads from abandoned transfers. Migration 0015 adds saved Natham investigation snapshots and immutable revisions. Migration 0016 links each Natham revision to the exact OCR field and human review event, with cascading source deletion and immutable link rows. Migration 0017 adds the malware-gated OCR processing outbox, processing state, safe error codes and bounded worker queue.

Key rules:

1. Original document versions and OCR extraction rows remain append-only by application convention. Human field-review events reject direct database updates and deletes through migration 0016. Spatial validation report snapshots and spatial review events reject direct database updates and deletes through migration 0013 triggers. Approved document and case deletion still removes linked evidence through parent-driven cascades.
2. Human corrections are separate `field_review_events`. Never overwrite raw OCR text.
3. Survey identifiers preserve their source system and raw spelling. A normalised value does not prove parcel identity.
4. Registered instruments, revenue mutation events and current revenue entries remain distinct.
5. Bounding boxes use normalized coordinates in the unrotated canonical page frame. Page numbers are 1-based.
6. Comparison outcomes describe evidence relationships. They are not ownership, title-validity, encroachment or fraud verdicts.
7. Audit metadata must not contain document content, identity numbers, authentication tokens or secrets.

## Security work required before citizen data

- Select and integrate an external OIDC identity provider. Store issuer and subject, not passwords. Follow `backend/docs/identity-and-access-management.md` for provider onboarding, native PKCE requirements, account suspension and token invalidation.
- Resolve the authenticated principal to `app.users` on the server.
- Enforce case membership and role checks on every API request.
- Keep PostgreSQL and object storage private. Use TLS and managed secrets.
- Use short-lived, case-authorized upload/download URLs.
- Scan and validate files before processing.
- Define deletion propagation across originals, derivatives, OCR, comparisons, exports and backups.
- Add rate limits appropriate to each endpoint, audit review, backup/restore tests and security monitoring.

## Next implementation slices

1. Select and configure an OIDC provider, then verify issuer, audience, JWKS rotation and token lifecycle against its test tenant. Provider-neutral token validation and account lifecycle enforcement are implemented; provider tenant and native login flow are not.
2. Extend exact document/page/field provenance to parcel-identifier review events. Correlation provenance now supports source document version, page and extracted field.
3. Implement the approved backup, restore and retention policy in `backend/docs/backup-restore-retention.md`, then run integration tests against a real private S3-compatible bucket and ClamAV daemon.
4. Benchmark PaddleOCR against representative, permissioned land-record samples and add source-page image overlays for field review.
5. Add OpenTelemetry traces and service metrics across API, database and workers.
6. Connect the Flutter client only after identity, authorization, storage and deletion controls pass review.
7. Complete a configured Flutter-to-API smoke test after a development identity, private storage and malware scanner are supplied.


## Official source registry

- `GET /api/v1/sources` is a public, read-only catalogue endpoint. It returns the latest active version of each source, bilingual title/authority/summary/caution, category, jurisdiction, canonical HTTPS URL, publication date, last-checked date, search terms, content status and content checksum when available. Query parameters: `q` (maximum 120 characters), `category` (`land_records`, `citizen_services`, `law`, `guidance`), `limit` (1-100, default 50) and `offset` (0-10000).
- `GET /api/v1/sources/:sourceId/versions` returns the source's metadata version history in descending version order.
- Migration `0020_official_source_registry.sql` seeds six curated official sources and creates `app.official_sources` plus `app.official_source_versions`. Source IDs and canonical URLs are stable. Version rows are immutable at the database layer; corrections and refreshes must insert a new version. The initial rows are metadata-only. No source text or document bytes are ingested by this migration.
- The Flutter Sources page reads the public API when `API_BASE_URL` is configured. It uses the local bilingual catalogue only when no API URL is configured. API failures are visible and retryable; the app does not silently fall back to stale local metadata after a configured API fails.
- The public endpoint exposes only curated public metadata. Private case files, OCR text, credentials and user-specific records are not part of this registry. Do not add a content-ingestion or answer-generation endpoint until source access rights, storage controls, page-level provenance, freshness handling and evaluation are implemented.


## Official source document ingestion controls

Migration 0021 adds source-version-specific, append-only permission decisions, immutable source-document metadata, append-only document events and a scan outbox. All six existing source versions are seeded as link-only, with storage/extraction/derivative/display/redistribution/automated-access/commercial-use scopes disabled. No document bytes are seeded or copied.

The controlled local importer is:

    npm run source:ingest -- --manifest <manifest.json> --file <source.pdf>

It does not fetch URLs. It requires an existing current approved permission decision for the exact source version, matching permission reference and evidence SHA-256, storage permission, valid dates and an HTTPS document URL on the registered source origin. It rejects URL query strings, userinfo, fragments, symlinks, oversized files and content whose PDF/PNG/JPEG signature does not match the accepted types. It streams bytes into the private sources/ namespace, records SHA-256/size/type and appends a received_pending_scan event plus an outbox job in one database transaction. If metadata persistence fails, it removes the newly stored object.

The worker command is:

    npm run worker:source-scans
    npm run worker:source-deletions
    npm run worker:source-extraction

The first command uses the configured ClamAV service. The second processes the durable private-source deletion queue. The third performs permission-gated Tamil-English OCR for clean official sources. The internal `revokeOfficialSourcePermission` service operation requires an authenticated reviewer identity, revocation reference, issuing authority, SHA-256 of the written revocation evidence and a reason. It is not exposed as an HTTP endpoint. Its caller must verify the evidence and reviewer authority before invocation. The source ingestion and revocation workflow uses immutable permission decisions and document events. Clean, infected, scanner-error, deletion-requested and deleted results are append-only events. Scanner and deletion errors retry with bounded backoff. Clean scan does not itself authorize extraction, display, redistribution or commercial use. Revocation is recorded as a new decision, never an update to the prior approval. The deletion worker removes private bytes but retains immutable document metadata and the audit trail. The extraction worker creates private page derivatives and a checksum-bound private OCR text payload only when the latest permission explicitly allows storage, extraction and derivative creation. Database rows store region hashes and provenance, not raw OCR text. Revocation removes the text payload and derivatives. The workers do not expose page derivatives or source document bytes through an API. The internal `readOfficialSourceEvidencePage` service returns checksum-verified page text with exact source-version/page/region citations. It requires current display permission; assistant access additionally requires explicit automated-access and commercial-use permission. The authenticated `POST /api/v1/sources/evidence/search` route uses this service for exact-page matching only. It is not a global search index. Global indexing, source freshness enforcement and generated answers remain disabled. Migrations 0022-0023 and the complete migration chain were validated on disposable PostgreSQL clusters. Migration 0023 adds a separate official-source extraction outbox, immutable extraction runs, pages and text regions. The extraction worker rechecks current storage/extraction/derivative permission and validity dates both when claiming and before persisting. Each text region stores a SHA-256, language, confidence, normalized page coordinates and a composite foreign-key link to its exact page, source document and source metadata version. OCR text itself stays in a private, checksum-bound payload object, not in database rows; revocation deletes that payload along with page derivatives. Page derivatives are referenced by orphan reconciliation and removed by source revocation deletion. Backend tests cover revocation, scan/extraction/deletion coordination, provenance persistence, idempotent deletion and retry behavior. No seeded source is approved for ingestion.

The internal revocation operation is not exposed through an HTTP endpoint. Any future caller must authenticate a reviewer and verify the publisher's revocation basis. See research/official-source-ingestion-governance.md for publisher policy findings, scope definitions, revocation behavior and operational gates. Do not ingest any of the six current sources until a reviewer has recorded explicit written permission. The current entries remain link-only.
