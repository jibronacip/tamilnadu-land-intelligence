# Deletion Ledger and Restore-Replay Design

Status: proposed design only. No external ledger, schema migration, replay worker or production deletion integration is implemented. Product, security and legal/privacy approval is required before implementation.

## 1. Problem this design addresses

The application currently records document-version and case deletion jobs in PostgreSQL. Workers remove private-storage objects, then remove related database rows. This works while the live database and storage remain available.

A restore introduces a separate risk. A database or object-storage backup taken before a deletion can restore data that the live system had already deleted. The restored deletion-job state may also predate the completed job. The recovery process therefore needs a deletion record that survives independently of the database backup being restored.

The existing deletion jobs are operational work queues. They are not an independent deletion ledger and must not be treated as one.

## 2. Design principles

- Keep the ledger outside the PostgreSQL backup and restore failure domain. A table in the same database is not sufficient.
- Make accepted deletion intents durable before the API reports that the request has been accepted.
- Keep ledger entries append-only. Store worker attempts and replay progress separately as mutable operational state.
- Use stable opaque resource identifiers and opaque storage-object references. Do not store filenames, document contents, OCR text, parcel identifiers, addresses, identity numbers, access tokens or free-form reasons.
- Use controlled reason codes. Do not collect more actor identity than the approved audit purpose requires.
- Make every operation idempotent. Replaying an already-applied tombstone must not restore or duplicate data.
- Fail closed during recovery. Do not reopen traffic until deletion replay and integrity checks pass.
- Do not infer legal retention periods. Ledger retention and backup expiry require explicit approval.

## 3. Scope

Initial implementation scope should cover:

1. A document-version deletion request, including its original object and all derivative object references.
2. A case deletion request, including all document versions, derivatives and residual upload-session objects in that case.

Account deletion is not included in the first implementation. The repository has account lifecycle fields, but this design does not assume a complete account deletion workflow exists.

## 4. Proposed immutable ledger event

The external ledger should store a versioned, minimal event with fields equivalent to:

| Field | Purpose |
|---|---|
| event_id | Random UUID, stable across retries |
| idempotency_key | Unique request key, never reused for a different intent |
| sequence | Monotonic ledger sequence assigned by the ledger service |
| schema_version | Event schema version |
| event_type | document_version_deletion_accepted or case_deletion_accepted |
| subject_type | document_version or case |
| subject_id | Opaque application UUID |
| case_id | Opaque case UUID where applicable |
| accepted_at | Ledger-assigned UTC timestamp |
| reason_code | Controlled enum, no free text |
| object_refs | Opaque storage keys needed to remove originals, derivatives and residual uploads |
| previous_event_hash | Hash of the preceding event in the ledger stream |
| event_hash | Hash of the canonical event payload |
| signature_key_id | Identifier of the signing key, not key material |
| signature | Signature over the canonical event payload and chain metadata |

The exact field set, reason-code enum, canonical serialization, signing algorithm, key rotation and actor-audit treatment require security and privacy review.

Storage object references are operational identifiers, not public URLs. Keep the ledger private and tightly permissioned. Never place credentials or signed URLs in it.

The ledger must reject an idempotency key reused with a different event payload. Repeated submission of the same event returns the original event identity and sequence.

## 5. Acceptance protocol

A database-only transactional outbox has a recovery gap: a deletion committed to PostgreSQL might not yet have reached an external ledger when the database is lost or restored.

The preferred protocol is:

1. Authenticate and authorize the caller. Resolve the exact case or document-version scope.
2. In a short read transaction, collect the opaque object references required for deletion. Do not expose them to the caller.
3. Submit a deletion-intent event to the independent ledger using a stable idempotency key.
4. Treat successful durable ledger acceptance as the deletion request's point of no return. Return an accepted/pending response only after this acknowledgement.
5. In PostgreSQL, mark the resource unavailable and create the existing durable deletion jobs. If this database step fails after ledger acceptance, return a retryable service error and let a reconciler apply the already-accepted ledger intent.
6. A reconciler compares accepted ledger events with PostgreSQL deletion jobs and recreates missing work idempotently.

This protocol intentionally treats a durably accepted external intent as authoritative even if the subsequent database transaction fails. The API must communicate pending status accurately. The caller must not be told deletion is complete at acceptance time.

Before coding, test concurrency between document deletion and case deletion. Lock the case and target document rows in a consistent order, and ensure a case deletion event captures every relevant object reference. A deletion request must not race with a new upload or new derivative creation.

If the chosen ledger cannot provide durable idempotent append and independently verifiable reads, do not implement this protocol on top of it.

## 6. Replay after restore

1. Restore PostgreSQL and the matching object-storage recovery set into an isolated environment.
2. Keep public traffic, scheduled integrations and application workers disabled.
3. Verify the restore manifest, ledger endpoint identity, ledger signatures, hash chain and sequence continuity.
4. Read the accepted deletion event stream. Replaying the full accepted stream is preferred initially over relying only on timestamps. Full replay avoids boundary races around backup timestamps and ledger watermarks.
5. For each event, verify its schema and scope. Recreate or resume the corresponding document/case deletion work. Include the event's opaque object references so storage cleanup still works when restored relational rows are incomplete or already absent.
6. Delete storage objects idempotently. Treat an already-absent object as success only when the storage adapter provides an authoritative not-found result.
7. Remove or quarantine restored database records and derivatives covered by the tombstone. Reuse the existing deletion dependency order where the records exist.
8. Record replay progress in a separate operational checkpoint store. The checkpoint is not authoritative; it is safe to discard and rebuild by replaying the immutable event stream.
9. Re-run the full ledger stream or resume from a verified checkpoint. Event application must be idempotent.
10. Run orphan reconciliation, referential-integrity checks, authorization checks and document availability checks.
11. Obtain incident-owner approval before enabling workers, integrations or user traffic.

Do not write replay progress into the immutable event itself. Append separate signed operational events only if an auditable progress history is required.

## 7. Failure handling and safeguards

- Invalid signature, broken hash chain, unknown schema version or sequence gap: stop replay and keep the environment isolated.
- Ledger unavailable: do not reopen traffic. Do not silently skip deletion events.
- Storage delete timeout: retry with bounded backoff and a lease. Do not mark the event complete.
- Object not found: record an idempotent no-op only after confirming the provider's not-found semantics.
- Database row missing: continue with the event's opaque object references, then verify no matching object remains.
- Partial case deletion: continue processing all resources in the case scope. Do not mark the case complete while child work remains.
- Concurrent live deletion and replay: use the same stable event ID and idempotency key, and ensure both paths converge on one deletion job per resource.
- Poison event: quarantine the replay run, retain the event unchanged and require operator review. Never skip it automatically.
- Logging: emit event ID, sequence, resource type, attempt and safe error code. Do not log object references, filenames or user-supplied content.

## 8. Separation of records

Keep three separate concepts:

1. Immutable external deletion ledger: what deletion was durably accepted and which opaque resources it covers.
2. Application deletion jobs: mutable work queue, lease, retry count and completion state.
3. Restore replay checkpoint: rebuildable operational progress for one recovery run.

A completed application job does not replace the external tombstone. A replay checkpoint does not prove deletion. Only verified storage and database checks establish replay completion.

## 9. Retention, privacy and legal decisions

Do not select a retention period in code. Before production use, the product owner, security owner and legal/privacy reviewer must approve:

- Which deletion requests must survive which backup windows.
- Ledger retention and any permitted expiry or archival process.
- Backup expiry and secure purge commitments.
- Whether actor references are needed, and the least identifying form.
- Allowed reason codes and access roles.
- Whether the external ledger must be region-bound or cross-region.
- Signing-key custody, rotation, revocation and incident recovery.
- Evidence required to demonstrate deletion without retaining deleted content.

The ledger should retain only the minimum information needed to prevent deleted resources from reappearing. Its identifiers may still be personal data when linkable to a person, so apply access controls, purpose limitation and privacy review.

## 10. Test plan before enabling replay

Use synthetic data only.

- Same event submitted twice returns the same event identity and does not create duplicate work.
- Same idempotency key with a different payload is rejected.
- Tampered event, invalid signature, broken chain and sequence gap block replay.
- Document deletion replay removes the original and all derivatives.
- Case deletion replay removes every document, derivative and residual upload object.
- Replay succeeds when the restored database row is missing but the ledger still contains object references.
- Replay succeeds when storage objects are already absent.
- Worker crash after storage deletion but before database completion is safe to retry.
- Restore from a pre-deletion database and pre-deletion object backup does not make deleted data available.
- Restore from a post-deletion database and older object backup still removes the restored object bytes.
- A new upload or derivative cannot appear after a case deletion intent is accepted.
- Traffic remains blocked until all accepted events have replayed and post-replay checks pass.

## 11. Implementation gates

Do not add a production migration or worker until all of these are true:

1. The external ledger provider and independent security boundary are selected.
2. The provider supports durable append, idempotency, immutable retention controls and verifiable reads.
3. Security approves event signing, key custody and access roles.
4. Legal/privacy approves data fields, reason codes and retention.
5. The API acceptance protocol and concurrent case/document deletion behavior are reviewed.
6. Synthetic failure-injection tests pass.
7. Restore runbooks and incident ownership are defined.

## 12. Current repository status

- Existing document-version and case deletion jobs are PostgreSQL-backed operational queues.
- Existing workers use leases, bounded retries and private-storage deletion.
- Existing orphan reconciliation is a delayed, revalidated cleanup mechanism.
- The local synthetic backup drill verifies a PostgreSQL plus local-filesystem object round trip.
- No independent deletion ledger, external append protocol, replay worker or restore-time traffic gate exists.
- No production cloud storage or backup provider is connected.
