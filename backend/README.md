# Backend Foundation

Status: Node.js API foundation, provider-neutral OIDC JWT verification adapter, case workspace, parcel identifier review and evidence correlation endpoints, private streamed uploads, S3-compatible storage adapter, authorized clean-document downloads, ClamAV scan worker wiring, per-version and case-wide deletion orchestration, and delayed storage-orphan reconciliation. No identity provider or production object-storage account is selected or configured. Real S3 and ClamAV integrations, backup/restore automation, OCR workers and cloud deployment remain unverified.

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

Available endpoints:

- `GET /health/live`: process liveness. Does not call the database.
- `GET /health/ready`: readiness check. Returns HTTP 503 when PostgreSQL is unavailable.
- `GET /api/v1`: API version and foundation status.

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
- `OIDC_ISSUER`, `OIDC_AUDIENCE`, `OIDC_JWKS_URL`: all three are required together to enable authenticated case routes. Obtain the exact values from your selected identity provider. Never guess issuer or JWKS values.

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
- `GET /api/v1/cases/:caseId/documents/:documentVersionId/extractions` returns extraction runs, raw and parsed fields, OCR engine metadata, exact source-page provenance, and append-only review history for a clean, available document version. Active case members can read the result. `POST /api/v1/cases/:caseId/documents/:documentVersionId/extractions/:runId/fields/:fieldId/reviews` appends a `confirmed`, `corrected`, `rejected` or `unreadable` review event and a metadata-only audit event. Only owner/editor/reviewer roles can submit reviews; viewers are read-only. Corrections never overwrite raw extraction values.
- `POST /api/v1/cases/:caseId/natham-investigation/triage`, `POST /api/v1/cases/:caseId/natham-investigation/`, and `PATCH /api/v1/cases/:caseId/natham-investigation/:investigationId` accept up to 50 `sourceFieldIds`. The API links only the latest confirmed/corrected review event for each field, and only from clean, available documents in the same case. The saved revision records immutable field/review-event links. Detail reads return the exact source page, raw OCR text, reviewed value, document version and engine metadata. Document deletion cascades remove these links. It does not copy OCR text into the Natham input snapshot or automatically interpret extracted text as a legal classification. See [Natham investigation triage API](docs/natham-investigation-triage.md).
- `POST /api/v1/cases/:caseId/documents/:documentVersionId/deletion-requests` lets an owner/editor request deletion. It marks the version unavailable immediately and queues durable cleanup. The deletion worker waits for active scans, removes the original and page derivatives, removes linked comparison runs and OCR/review data through database cascades, then removes the version metadata. A failed storage deletion remains queued for retry.
- `DELETE /api/v1/cases/:caseId` lets the case owner request complete case deletion. The case is blocked from new operations immediately. All document versions are queued for deletion, active uploads are allowed to finish or time out, and the case row is removed only after document versions are gone. Remaining upload-session objects enter delayed orphan cleanup.
- Uploads accept PDF, JPEG and PNG only, enforce 50 MiB using streamed bytes, validate signatures and SHA-256, and write to a private quarantine location. Successful receipt creates a pending scan outbox event. Quarantined, pending, rejected and failed-scan documents are never downloadable.
- `DOCUMENT_STORAGE_PROVIDER=s3` enables the S3-compatible adapter for upload, scan and download. The adapter uses streaming multipart upload and does not create public URLs. Configure a private bucket, public-access blocking, encryption at rest, HTTPS and least-privilege credentials before use. The deletion adapter enumerates and purges all object versions and delete markers for a key, so grant the worker the required version-list and version-delete permissions. No real provider account has been connected or tested.
- `npm run worker:documents` starts the document scan worker. It requires `DOCUMENT_SCANNER_PROVIDER=clamav` and a configured private storage adapter. It claims scan jobs with `SKIP LOCKED` and unique lease tokens, recovers stale claims, streams quarantined files to ClamAV, marks clean files available, rejects infected files, and retries scanner failures with bounded backoff.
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

Run the backend tests with `npm test` and syntax checks with `npm run check`. Run the disposable local PostgreSQL backup/restore drill with `LOCAL_BACKUP_DRILL_CONFIRM=synthetic-local-roundtrip npm run backup:drill`. It verifies a synthetic PostgreSQL dump/restore and local private-object copy/restore, then removes temporary databases and files. It requires local PostgreSQL client tools. It does not test S3 or production backup controls. See [Backup, Restore and Retention Policy](docs/backup-restore-retention.md) for scope and limitations.

## Data model

The PostgreSQL migrations cover user identity references, case ownership and membership, parcel identifiers, immutable document versions, page derivatives, OCR runs, extracted fields, human review events, comparison findings and metadata-only audit events. Migration 0002 adds append-only identifier review events and case-scoped identifier correlation proposals with review history. Migration 0003 adds idempotent upload reservations and a transactional document-processing outbox. Migration 0004 aligns upload-session deletion with document deletion. Migration 0005 adds scan-worker lease tokens and stale-claim recovery. Migration 0006 adds durable document deletion jobs with lease recovery and retry state. Migration 0007 adds delayed orphan cleanup jobs and resumable private-object inventory checkpoints. Migration 0008 adds durable case deletion orchestration. Migration 0009 adds account lifecycle and token invalidation fields. Migration 0010 adds exact source-page and extracted-field provenance to identifier correlations. Migration 0011 adds the same provenance references to parcel-identifier review events. Migration 0012 adds spatial validation report snapshots and review events. Migration 0013 enforces database-level immutability for spatial reports and review events while preserving parent-driven deletion cascades. Migration 0014 records upload transfer start times so case deletion can distinguish active uploads from abandoned transfers. Migration 0015 adds saved Natham investigation snapshots and immutable revisions. Migration 0016 links each Natham revision to the exact OCR field and human review event, with cascading source deletion and immutable link rows.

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
4. Add durable background job processing for page rendering and OCR.
5. Add OpenTelemetry traces and service metrics across API, database and workers.
6. Connect the Flutter client only after identity, authorization, storage and deletion controls pass review.