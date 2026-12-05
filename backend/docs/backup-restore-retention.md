# Backup, Restore and Retention Policy

Status: engineering baseline for review. No cloud provider, production database, object-storage account, retention period, RPO or RTO has been approved. This document does not claim that production backups are configured.

## Purpose

Protect case metadata and original property documents from accidental deletion, operator error, infrastructure failure and regional service disruption. A backup is not a substitute for access control, deletion workflows or tested recovery.

## Provider-neutral architecture

Keep the backup design portable until the cloud provider and hosting model are selected.

### PostgreSQL

- Prefer managed PostgreSQL with continuous point-in-time recovery (PITR) when the selected provider offers it at an acceptable cost and in an approved India region.
- Retain encrypted automated backups and transaction logs in a separate security boundary from the application workload.
- Use periodic logical exports for portability and migration testing. Encrypt exports before they leave the database host.
- Include schema migrations, extension versions, database parameters and restore instructions in the recovery package.
- Do not copy production data into developer laptops or unapproved test environments.

### Object storage

- Keep the original documents and derivatives in private storage.
- Enable provider-side encryption and versioning where supported. Restrict backup and restore permissions to a separate operational role.
- Select a backup or replication mechanism that protects against accidental deletion and compromised application credentials. Object versioning alone is not a complete backup if the same credentials can permanently delete every version.
- Preserve the mapping between database document versions and opaque object keys. Verify object counts, sizes and SHA-256 checksums during backup validation.
- Do not treat a database-only backup as a complete recovery point. Database rows and object bytes must be recoverable as a consistent set.

### Separation and key management

- Store backup copies in a separate account, project or equivalent security boundary from the live application.
- Encrypt backups in transit and at rest. Keep key administration separate from routine application access.
- Restrict restore operations, require strong authentication and log every restore attempt.
- Keep secrets, access keys and encryption key material out of Git, application logs and backup manifests.

## Retention decisions required before production

The following values must be approved by the product owner, security owner and legal/privacy reviewer. Do not silently choose a retention period in infrastructure code.

| Decision | Required input |
|---|---|
| Database PITR window | Business recovery needs, cost and privacy obligations |
| Daily/weekly/monthly snapshot retention | Legal requirements, user deletion commitments and operating budget |
| Object version retention | Document lifecycle and deletion obligations |
| Cross-region copies | Data residency, disaster scenarios and provider availability |
| RPO | Maximum acceptable data loss, measured in time |
| RTO | Maximum acceptable service restoration time |
| Backup deletion expiry | Maximum approved period a deleted record remains in retained backup media |

Until these values are approved, production launch remains blocked. A case deletion must not be described as complete across backup media until all retained copies containing the deleted data have expired or been securely purged under the approved policy.

## Deletion and restore interaction

- Live deletion jobs must remove originals, derivatives, OCR data, comparison outputs and other derived data covered by the case deletion graph.
- Backups expire according to the approved retention schedule. Do not promise immediate physical erasure from immutable or offline backup media unless the chosen provider and configuration support it.
- Maintain a minimal, access-controlled deletion ledger outside ordinary application content. It should contain only the identifiers required to reapply approved deletions after a restore, not document contents or unnecessary personal data.
- The ledger must live outside the PostgreSQL backup and restore failure domain. A deletion-job table in the same database is not an independent recovery ledger.
- Treat the external ledger's accepted deletion intent as authoritative. The API must not report acceptance until the ledger durably acknowledges an idempotent append. A reconciler must create missing application jobs if the subsequent database transaction fails.
- Keep immutable ledger events separate from mutable deletion jobs and rebuildable restore-replay checkpoints.
- After restoring a backup, keep the service isolated from users and integrations. Verify the ledger, replay accepted tombstones idempotently, then run orphan reconciliation and integrity checks before reopening access.
- The proposed event format, acceptance protocol, replay process, failure handling and test gates are documented in [Deletion Ledger and Restore-Replay Design](deletion-ledger-design.md).
- Do not implement the external ledger or replay worker until the provider, security controls, data fields and retention policy have been approved.

## Restore procedure

1. Declare the incident and identify the recovery point required.
2. Obtain approval from the designated incident commander and backup custodian.
3. Restore PostgreSQL into an isolated environment. Do not overwrite the live database during initial validation.
4. Restore the matching object-storage backup or version set into a private recovery namespace.
5. Verify migration state, referential integrity, object counts, byte sizes and SHA-256 checksums.
6. Verify the independent deletion ledger and replay every accepted deletion event idempotently. Stop on signature, chain or sequence errors.
7. Run application smoke tests, authorization tests, document-download checks and worker health checks.
8. Confirm no quarantined, rejected or unscanned document becomes available.
9. Obtain sign-off before switching traffic or promoting the recovered environment.
10. Record actual recovery time, data-loss window, gaps and follow-up actions.

## Local PostgreSQL recovery drill

The repository includes a disposable schema-and-data round-trip drill. It is a CI verification tool, not a production backup service.

From `backend/`, with the local PostGIS PostgreSQL service running and the usual local database environment configured:

```bash
LOCAL_BACKUP_DRILL_CONFIRM=synthetic-local-roundtrip npm run backup:drill
```

The drill:

1. Requires an explicit confirmation value, rejects production mode, and accepts only a loopback database host with TLS disabled.
2. Creates two uniquely named temporary databases. It never restores over the configured application database.
3. Applies the repository migrations to the temporary source database.
4. Writes one synthetic private-storage object and records its key, byte size and SHA-256 in a synthetic database sentinel row. No user or land-record data is used.
5. Copies the synthetic private-storage directory to a backup directory and then to a separate restore directory.
6. Creates a PostgreSQL custom-format dump, restores it into the second temporary database, and compares migration checksums, installed extensions, application/public table names and the sentinel row.
7. Reads the restored object through the private-storage adapter and verifies its bytes, size, SHA-256 and database reference.
8. Removes both temporary databases and the temporary working directory on completion.

The drill requires PostgreSQL client tools `pg_dump` and `pg_restore`, plus permission to create and drop databases. CI runs it against its disposable PostGIS service after applying migrations and running the test suite.

This verifies a local PostgreSQL plus local-filesystem object round trip using synthetic data only. It does not encrypt backups, test S3-compatible or managed storage, implement retention, verify deletion-ledger replay, or establish an RPO/RTO. Do not point it at production or a database containing citizen data.

## Required recurring tests

- Run a restore drill before production launch and at a documented recurring cadence thereafter.
- Test both database-only recovery and full database-plus-object recovery.
- Test recovery from accidental deletion and compromised application credentials.
- Verify encryption-key recovery with the authorized key custodians.
- Verify deletion replay prevents removed cases and documents from reappearing.
- Record measured RPO and RTO from drills. Do not publish targets that have not been demonstrated.
- Alert on failed backups, missing backup windows, checksum mismatches, retention-expiry failures and restore-test failures.

## Implementation sequence

1. Select cloud region and managed PostgreSQL/object-storage services through a documented security, residency and cost review.
2. Approve retention, RPO, RTO and deletion-expiry values.
3. Select and approve an independent append-only deletion-ledger service, signing and key-custody model.
4. Implement the idempotent deletion-intent acceptance protocol and reconciliation process.
5. Implement isolated restore-time replay and traffic gating.
6. Add infrastructure-as-code backup configuration and least-privilege backup/restore roles.
7. Add automated backup verification, recurring restore drills and operational alerts.
8. Update the production release checklist only after the full path has been tested.

## Current status

- Application-level per-version and case deletion orchestration exists.
- Delayed orphan reconciliation exists for private storage objects.
- A disposable local PostgreSQL schema-and-synthetic-row backup/restore drill is implemented and run in backend CI. Production backup creation, backup retention expiry, independent deletion-ledger storage, deletion-ledger replay, object-storage recovery and production restore automation are not implemented or verified.
- No production cloud account or storage provider is connected.
