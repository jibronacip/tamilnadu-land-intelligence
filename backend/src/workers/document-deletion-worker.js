const MAX_ATTEMPTS = 10;
const BASE_RETRY_SECONDS = 30;
const MAX_RETRY_SECONDS = 60 * 60;

async function claimNextJob(pool) {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    const selected = await client.query(
      `SELECT job.id, job.case_id, job.document_version_id, job.private_storage_key,
              job.derivative_storage_keys, job.attempt_count, job.requested_by, version.document_id
       FROM app.document_deletion_jobs job
       LEFT JOIN app.document_versions version ON version.id = job.document_version_id
       WHERE (
         job.status IN ('pending', 'failed')
         OR (job.status = 'processing' AND
             (job.locked_at IS NULL OR job.locked_at < now() - interval '10 minutes'))
       )
         AND job.available_at <= now()
         AND job.attempt_count < $1
         AND (version.id IS NULL OR version.lifecycle_status = 'deletion_pending')
         AND (
           version.id IS NULL OR NOT EXISTS (
             SELECT 1 FROM app.document_processing_outbox scan_job
             WHERE scan_job.document_version_id = version.id
               AND scan_job.status = 'processing'
               AND scan_job.locked_at > now() - interval '10 minutes'
           )
         )
       ORDER BY job.available_at, job.created_at, job.id
       LIMIT 1
       FOR UPDATE OF job SKIP LOCKED`,
      [MAX_ATTEMPTS]
    );
    if (!selected.rowCount) {
      await client.query("COMMIT");
      return null;
    }
    const job = selected.rows[0];
    const claimed = await client.query(
      `UPDATE app.document_deletion_jobs
       SET status = 'processing', attempt_count = attempt_count + 1,
           locked_at = now(), lease_token = gen_random_uuid()
       WHERE id = $1
       RETURNING lease_token`,
      [job.id]
    );
    await client.query("COMMIT");
    return { ...job, attempt_count: job.attempt_count + 1, lease_token: claimed.rows[0].lease_token };
  } catch (error) {
    await client.query("ROLLBACK").catch(() => {});
    throw error;
  } finally {
    client.release();
  }
}

async function recordFailure(pool, job, error) {
  const client = await pool.connect();
  const delaySeconds = Math.min(BASE_RETRY_SECONDS * (2 ** Math.max(0, job.attempt_count - 1)), MAX_RETRY_SECONDS);
  const errorCode = typeof error.code === "string" && /^[A-Z0-9_]{1,64}$/.test(error.code)
    ? error.code
    : "STORAGE_DELETE_FAILED";
  try {
    await client.query("BEGIN");
    const current = await client.query(
      "SELECT status, lease_token FROM app.document_deletion_jobs WHERE id = $1 FOR UPDATE",
      [job.id]
    );
    if (!current.rowCount || current.rows[0].status !== "processing" || current.rows[0].lease_token !== job.lease_token) {
      await client.query("ROLLBACK");
      return;
    }
    await client.query(
      `UPDATE app.document_deletion_jobs
       SET status = 'failed', locked_at = NULL, lease_token = NULL,
           last_error_code = $2, available_at = now() + ($3 * interval '1 second')
       WHERE id = $1 AND lease_token = $4`,
      [job.id, errorCode, delaySeconds, job.lease_token]
    );
    await client.query(
      `INSERT INTO app.audit_events
         (case_id, action_code, target_type, target_id, outcome, safe_metadata)
       VALUES ($1,'document.deletion_failed','document_version',$2,'failed',$3::jsonb)`,
      [job.case_id, job.document_version_id,
        JSON.stringify({ errorCode, attempt: job.attempt_count, retryLimit: MAX_ATTEMPTS })]
    );
    await client.query("COMMIT");
  } catch (recordError) {
    await client.query("ROLLBACK").catch(() => {});
    throw recordError;
  } finally {
    client.release();
  }
}

async function completeDeletion(pool, job) {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    const current = await client.query(
      "SELECT status, lease_token FROM app.document_deletion_jobs WHERE id = $1 FOR UPDATE",
      [job.id]
    );
    if (!current.rowCount || current.rows[0].status !== "processing" || current.rows[0].lease_token !== job.lease_token) {
      await client.query("ROLLBACK");
      return false;
    }

    await client.query(
      `DELETE FROM app.comparison_runs run
       WHERE run.id IN (
         SELECT DISTINCT finding.comparison_run_id
         FROM app.comparison_findings finding
         JOIN app.finding_evidence evidence ON evidence.finding_id = finding.id
         JOIN app.field_extractions extraction ON extraction.id = evidence.field_extraction_id
         JOIN app.extraction_runs extraction_run ON extraction_run.id = extraction.extraction_run_id
         WHERE extraction_run.document_version_id = $1
       )`,
      [job.document_version_id]
    );
    await client.query(
      "DELETE FROM app.document_versions WHERE id = $1 AND lifecycle_status = 'deletion_pending'",
      [job.document_version_id]
    );
    await client.query(
      `DELETE FROM app.documents
       WHERE id = $1
         AND NOT EXISTS (SELECT 1 FROM app.document_versions WHERE document_id = $1)`,
      [job.document_id]
    );
    await client.query(
      `INSERT INTO app.audit_events
         (case_id, actor_user_id, action_code, target_type, target_id, safe_metadata)
       VALUES ($1,$2,'document.deleted','document_version',$3,$4::jsonb)`,
      [job.case_id, job.requested_by, job.document_version_id,
        JSON.stringify({ sourceObjectRemoved: true, derivativeCount: job.derivative_storage_keys.length })]
    );
    await client.query(
      `UPDATE app.document_deletion_jobs
       SET status = 'completed', locked_at = NULL, lease_token = NULL,
           private_storage_key = NULL, derivative_storage_keys = '[]'::jsonb,
           last_error_code = NULL, completed_at = now()
       WHERE id = $1 AND status = 'processing' AND lease_token = $2`,
      [job.id, job.lease_token]
    );
    await client.query("COMMIT");
    return true;
  } catch (error) {
    await client.query("ROLLBACK").catch(() => {});
    throw error;
  } finally {
    client.release();
  }
}

export async function processNextDocumentDeletionJob({ pool, storage, logger }) {
  const job = await claimNextJob(pool);
  if (!job) return false;
  try {
    const keys = [job.private_storage_key, ...(job.derivative_storage_keys ?? [])].filter(Boolean);
    for (const key of keys) await storage.deleteObject(key);
    await completeDeletion(pool, job);
    logger?.info({ documentVersionId: job.document_version_id, objectCount: keys.length }, "Document deletion completed");
  } catch (error) {
    await recordFailure(pool, job, error);
    logger?.warn({ documentVersionId: job.document_version_id, errorCode: error.code ?? "STORAGE_DELETE_FAILED" }, "Document deletion failed and will be retried");
  }
  return true;
}

export async function runDocumentDeletionWorker({ pool, storage, logger, pollIntervalMs = 3_000, shouldStop = () => false }) {
  while (!shouldStop()) {
    const processed = await processNextDocumentDeletionJob({ pool, storage, logger });
    if (!processed) await new Promise((resolve) => setTimeout(resolve, pollIntervalMs));
  }
}
