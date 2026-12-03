# Backend Foundation

Status: initial PostgreSQL schema proposal and local database environment. The API service, authentication and cloud deployment are not implemented yet.

## Scope

This slice establishes the first PostgreSQL persistence contract for the Flutter prototype. It covers user identity references, case ownership and membership, parcel identifiers, immutable document versions, page derivatives, OCR runs, extracted fields, human review events, comparison findings and metadata-only audit events.

The schema is deliberately narrower than the full cross-system land evidence graph. It supports the first citizen workflow without prematurely modelling every government system.

## Local PostgreSQL setup

The repository root provides a Docker Compose service for local development. You need Docker Engine and the Docker Compose plugin.

From the repository root:

```bash
cp .env.example .env
```

Edit `.env` and replace the example local password. Then start PostgreSQL:

```bash
docker compose up -d postgres
docker compose ps
docker compose logs -f postgres
```

The database listens on `127.0.0.1:5432` by default. The first database initialisation runs `db/migrations/0001_initial_schema.sql` automatically. Wait for the container health status to become `healthy`.

The database values in the root `.env` file are for local development only. Do not reuse them in cloud environments. The database port is bound to localhost and should not be exposed publicly.

To stop the service without deleting local data:

```bash
docker compose down
```

To destroy the local database volume and all data stored in it:

```bash
docker compose down -v
```

The initialisation script runs only when PostgreSQL creates a fresh data directory. Editing the SQL file later does not rerun it against an existing volume. Future schema changes must use a versioned migration runner. Do not delete the volume if you need to preserve local work.

## Migration

- Initial schema: `db/migrations/0001_initial_schema.sql`
- PostgreSQL 13 or later is the intended baseline because the migration uses `gen_random_uuid()`.
- The migration creates an `app` schema and uses UUID primary keys.
- Original document bytes and page derivatives belong in private object storage. PostgreSQL stores opaque storage keys, checksums and metadata only.
- The 50 MB per-file limit matches the current mobile prototype's import limit. Revisit it after upload architecture and operational costs are validated.

## Data integrity rules

1. Original document versions and OCR extraction rows are append-only by application convention. A later migration should add database-level immutability triggers after the retention and deletion policy is finalised.
2. Human corrections are separate `field_review_events`. Never overwrite raw OCR text.
3. Survey identifiers remain system-scoped and preserve their raw spelling. A normalised lookup value does not prove parcel identity.
4. Registered instruments, revenue mutation events and current revenue entries must remain distinct. This first migration does not yet model transaction/title conclusions.
5. Bounding boxes use normalized coordinates in the unrotated canonical page frame. Page numbers are 1-based.
6. Comparison outcomes describe evidence relationships. They are not ownership, title-validity, encroachment or fraud verdicts.
7. Audit metadata must not contain document content, Aadhaar/PAN values, authentication tokens or secrets.

## Security requirements before connecting a service

- Use an external OIDC/OAuth identity provider. Store issuer and subject, not passwords.
- Resolve the authenticated principal to `app.users` on the server. Never accept an arbitrary user ID from the mobile client as authority.
- Enforce case membership and role checks on every API request.
- Keep PostgreSQL and object storage private. Use TLS and managed secrets.
- Use short-lived, case-authorized upload/download URLs. Never expose raw storage keys.
- Scan uploads before marking a document version available. Validate file signatures and parser output, not filename extensions.
- Use transaction-scoped database context if row-level security is introduced. Do not trust client-supplied tenant or case identifiers.
- Define deletion propagation across originals, derivatives, OCR, comparison outputs, exports and backups before production launch.
- Add rate limits, request-size limits, structured redacted logs, backup/restore tests and security monitoring.

## Deliberate omissions

The API service, authentication provider, object-storage vendor, queue/worker technology, retention duration, RLS policy, encryption-key management and production deployment are not implemented or selected yet. They require explicit threat-model and operational decisions.

## Next implementation slice

Build the Node.js API service and versioned migration runner. Add health/readiness endpoints, environment validation, database connection pooling, server-side identity integration and case authorization. Add automated tests against disposable PostgreSQL. Do not connect the mobile app to a public or unauthenticated database.
