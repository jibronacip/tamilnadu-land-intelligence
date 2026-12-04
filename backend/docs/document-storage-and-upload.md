# Private Document Storage and Upload Design

Status: partially implemented. The development-only private filesystem adapter, provider-neutral S3-compatible adapter, upload reservation API, streamed file validation, quarantine metadata, transactional scan outbox, ClamAV worker wiring, authorized clean-document downloads and per-version deletion worker exist. No real S3-compatible service or ClamAV daemon has been connected. Per-version orphan reconciliation is implemented with a delayed, reference-rechecked queue. Case-wide deletion orchestration is implemented. Backup creation, retention expiry, deletion-ledger replay and restore automation remain unimplemented and are release blockers. See [Backup, Restore and Retention Policy](./backup-restore-retention.md) for the provider-neutral baseline and pending approval decisions.

## Goals

- Keep original property documents private and immutable.
- Accept only supported document formats within the existing 50 MiB limit.
- Verify file signatures, actual byte count and SHA-256. Never trust the filename or client MIME type.
- Keep every new upload quarantined until malware scanning succeeds.
- Authorize every operation against the case membership and role.
- Keep object keys, bucket names and storage URLs out of API responses and logs.
- Support local development and production object storage through one provider-neutral interface.
- Preserve enough metadata to explain where a document came from and which case it belongs to.

## Storage decision

Use an application-owned storage adapter. The current development adapter stores files on a private local filesystem. The production adapter must implement the same streaming contract using a private S3-compatible service. Do not bind the domain model to AWS, MinIO or another vendor.

- Production bucket/container must be private, encrypted at rest and configured with public access blocked. The deletion worker must have permission to list object versions and permanently delete object versions and delete markers.
- Local development currently uses a private filesystem root with restrictive file permissions. It is not suitable for production or multi-instance deployments.
- Store only opaque random object keys in PostgreSQL. Never derive keys from a person's name, survey number, patta number, original filename or other personal data.
- Keep originals in a quarantine namespace. Keep page renders and other derivatives in a separate namespace with separate lifecycle rules.
- Do not issue public object URLs. Downloads must pass through an authenticated, case-authorized API or a short-lived URL issued only after authorization.
- Never log signed URLs, authorization headers, document contents or OCR text.

The adapter contract exposes streaming put, head/stat, streaming get and delete operations. It returns provider-neutral metadata and does not expose SDK response objects to route handlers. Copy/promote is deferred until a versioned derivative workflow needs it. The S3 implementation uses the AWS SDK S3 protocol with a configurable endpoint, region, bucket and path-style setting, so the service is not tied to one vendor.

## Upload protocol

Use a server-mediated streaming upload for the first implementation. It avoids exposing storage credentials or signing authority to mobile clients and allows the API to enforce size, hash and signature checks while bytes enter private quarantine storage.

1. Client requests an upload for a case with an idempotency key, original filename, declared media type and expected size.
2. API authenticates the OIDC principal and verifies owner/editor membership. It validates the filename as display metadata only, validates the declared type against the allowlist and checks the declared size against 1 byte to 50 MiB.
3. API creates a document/version reservation with a random opaque storage key and a quarantined/pending scan state. A reservation is not a usable document.
4. Client streams bytes to the upload endpoint. API counts actual bytes, computes SHA-256, captures a small signature prefix, rejects a mismatch or size overflow, and streams to private quarantine storage. Do not buffer the full file in memory.
5. API verifies the stored object's size and checksum metadata before marking the upload as received. If storage or database work fails, compensate by deleting the orphan object or mark the reservation for cleanup. Never report success while bytes are missing.
6. The durable outbox worker claims the scan job with PostgreSQL row locking and streams the quarantined object to ClamAV using the INSTREAM protocol.
7. A clean result transitions the version to available. An infected result marks it rejected. Scanner failures keep it quarantined and retry with bounded exponential backoff. The worker factory supports both the development filesystem adapter and the S3-compatible adapter, but neither a real cloud bucket nor a real ClamAV daemon has been integration-tested.
8. Later edits create a new document version and a new object key. Never overwrite an original object.

## Initial allowlist and signature checks

Initial formats:
- PDF: %PDF-
- JPEG: FF D8 FF
- PNG: 89 50 4E 47 0D 0A 1A 0A

Do not accept SVG, HTML, XML, ZIP, office macro formats, executable files or arbitrary binary data in the first upload release. Add TIFF only after the image-processing pipeline and decompression limits are tested.

The extension is display metadata, not evidence of file type. A file must pass both the media-type allowlist and signature check. The server records its detected type. Do not silently relabel a mismatch.

## API boundary

Implemented endpoints:
- `POST /api/v1/cases/:caseId/documents`: reserve a 30-minute idempotent upload session.
- `PUT /api/v1/cases/:caseId/documents/:uploadId/content`: stream raw bytes into private quarantine storage.
- `GET /api/v1/cases/:caseId/documents`: list safe metadata for case members.

Implemented:
- `GET /api/v1/cases/:caseId/documents/:documentVersionId/content`: authenticated streaming download for case members, restricted to clean and available versions. Uses attachment disposition, no-store cache headers and metadata-only audit logging.
- Configurable S3-compatible storage adapter and scan-worker wiring. The provider endpoint and credentials are environment settings, not committed values. The adapter deletes all object versions and delete markers for a key.
- `POST /api/v1/cases/:caseId/documents/:documentVersionId/deletion-requests`: owner/editor-only request. It immediately makes the version unavailable, then queues removal of the original, page derivatives, linked comparisons and OCR/review metadata.

Implemented:
- `npm run worker:storage-orphans` inventories the `quarantine/` and `derivatives/` prefixes. It only queues objects older than the configured grace period, waits one additional hour, and checks database references again before removal. It uses a resumable cursor, a PostgreSQL advisory lock, durable cleanup jobs and bounded retries. S3 inventory uses the latest version or latest delete marker per key; the deletion adapter purges all versions for an orphan key.
- The reconciler protects keys referenced by document versions, page derivatives, active/recent upload reservations and non-completed deletion jobs. It never inventories arbitrary bucket prefixes.

Implemented:
- `DELETE /api/v1/cases/:caseId`: case-owner-only deletion request. It marks the case `deletion_pending`, expires unused reservations, blocks new upload completion, and creates per-version deletion jobs. The case deletion worker waits until document versions are removed and recent uploads have settled. It then queues residual upload-session keys for orphan cleanup and removes the case and its cascaded records.
- The document deletion worker waits for an active scan lease to finish or expire before removing a source object. Upload completion takes a shared lock on the active case row so it cannot race past a committed case-deletion request.

Not yet implemented:
- Backup creation, retention expiry, deletion-ledger replay and proof of deletion from backup media. Live database/object-store deletion does not imply immediate deletion from retained backups. Follow [Backup, Restore and Retention Policy](./backup-restore-retention.md).
- Operational monitoring and alerting for scanner/deletion backlog, retry exhaustion and processing latency.
- Real S3-compatible provider and ClamAV daemon integration tests.

Owner/editor roles may upload. Case members may list metadata. Reviewers and viewers cannot upload. All endpoints return 404 for a case outside the caller's membership scope.

## Database and consistency

The existing documents and document_versions tables already hold case ownership, version number, filename, detected media type, byte size, SHA-256, private storage key, malware scan status and lifecycle status.

Migration 0003 adds an idempotency record scoped to case, user and key, a 30-minute upload reservation, explicit upload state and a durable scan-job outbox written in the same transaction as document receipt. Migration 0006 adds a durable per-version deletion queue. Migration 0007 adds the orphan cleanup queue and resumable inventory checkpoint. Migration 0008 adds durable case deletion jobs. Migration 0011 adds exact source document version, page and extracted-field references to parcel-identifier review events.

Use explicit state transitions. The API currently supports reserved -> uploading -> received, while the document version remains quarantined with malware_scan_status=pending. The ClamAV worker transitions it to clean/available or rejected, or records error and retries. No client input sets scan or lifecycle status.

## Failure handling

- Enforce declared and actual size limits.
- Abort the storage stream immediately on overflow, disconnect or signature rejection.
- Clean up partial multipart uploads and incomplete objects.
- Use idempotency keys to prevent accidental duplicate reservations after network retries.
- Reconcile stale reservations and orphan objects with a scheduled cleanup worker. The orphan worker uses a 48-hour default object-age threshold plus a one-hour queue delay and a final reference check.
- Never make a database row available before object verification and a clean scan.
- Keep original files immutable. A correction or re-upload creates a new version.
- Record metadata-only audit events for reservation, upload completion, rejection, scan result, download and deletion.
- Per-version deletion removes original and page-derivative objects, linked comparison runs, OCR extraction rows and review events. Future storage-backed exports, caches, embeddings and scheduled processing artifacts must join the deletion graph before those features ship. Database cascades alone do not delete object bytes.

## Required tests before enabling citizen uploads

- Authentication disabled: upload routes fail closed.
- Non-member: cannot reserve, upload, list or download.
- Viewer/reviewer: cannot reserve or upload.
- Owner/editor: permitted to reserve and upload.
- Reject invalid declared type, invalid signature, mismatched signature and unsupported extension.
- Enforce 50 MiB based on actual streamed bytes, not only Content-Length.
- Verify SHA-256 against stored object bytes.
- Simulate client disconnect, storage failure, database failure and scanner outage.
- Test the ClamAV INSTREAM protocol, clean and infected results, retry scheduling and worker concurrency.
- Verify incomplete or unscanned objects are never downloadable or processable.
- Verify idempotent retries do not create duplicate document versions.
- Verify no storage key, signed URL, token or document content appears in logs or API responses.
- Verify download authorization and deletion propagation.
- Exercise multipart upload, checksum, read, delete and retry against a private S3-compatible test bucket.
- Verify version-aware deletion against a bucket with versioning enabled, including delete markers.
- Verify provider-side public access blocking, encryption at rest and backup/restore policy.

## Release gates

Do not connect the Flutter upload UI or accept real citizen records until:
- A real OIDC provider has been selected and tested.
- The private storage adapter passes integration tests against the selected provider.
- ClamAV is configured with a stream limit of at least 50 MiB and scanner health is monitored.
- Malware scanning and durable retries work.
- Upload/download authorization tests pass.
- Per-version deletion, case-wide deletion orchestration and delayed orphan reconciliation are implemented with durable retries. Backup-retention expiry and real provider integration remain release blockers.
- Backup, restore and incident-response procedures are documented in [backup-restore-retention.md](./backup-restore-retention.md).
- Backup retention is configured and expiry/deletion behavior is tested. A case deletion must not be described as complete across backups until retained backup copies expire under the approved policy.
