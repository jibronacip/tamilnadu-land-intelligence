const MAX_ATTEMPTS = 10;
const BASE_RETRY_SECONDS = 60;
const MAX_RETRY_SECONDS = 24 * 60 * 60;

async function claimNextCaseDeletionJob(pool) {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    const selected = await client.query(
      `SELECT job.id, job.case_id, job.requested_by, job.attempt_count
       FROM app.case_deletion_jobs job
       LEFT JOIN app.cases c ON c.id = job.case_id
       WHERE (
         job.status IN ('pending', 'failed')
         OR (job.status = 'processing' AND
             (job.locked_at IS NULL OR job.locked_at < now() - interval '10 minutes'))
       )
         AND job.available_at <= now()
         AND job.attempt_count < $1
         AND (
           c.id IS NULL
           OR (
             c.status = 'deletion_pending'
             AND NOT EXISTS (
               SELECT 1
               FROM app.documents d
               JOIN app.document_versions dv ON dv.document_id = d.id
               WHERE d.case_id = c.id
             )
             AND NOT EXISTS (
               SELECT 1 FROM app.document_upload_sessions session
               WHERE session.case_id = c.id
                 AND session.status = 'uploading'
                 AND session.upload_started_at > now() - interval '20 minutes'
             )
             AND NOT EXISTS (
               SELECT 1 FROM app.document_deletion_jobs deletion_job
               WHERE deletion_job.case_id = c.id AND deletion_job.status <> 'completed'
             )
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
      `UPDATE app.case_deletion_jobs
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

async function completeCaseDeletion(pool, job, uploadKeys) {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    const current = await client.query(
      "SELECT status, lease_token FROM app.case_deletion_jobs WHERE id = $1 FOR UPDATE",
      [job.id]
    );
    if (!current.rowCount || current.rows[0].status !== "processing" || current.rows[0].lease_token !== job.lease_token) {
      await client.query("ROLLBACK");
      return false;
    }

    const caseResult = await client.query(
      "SELECT id, status FROM app.cases WHERE id = $1 FOR UPDATE",
      [job.case_id]
    );
    if (caseResult.rowCount && caseResult.rows[0].status !== "deletion_pending") {
      throw Object.assign(new Error("Case is not in the deletion-pending state"), { code: "CASE_DELETION_STATE_CONFLICT" });
    }
    if (caseResult.rowCount) {
      const remaining = await client.query(
        `SELECT
           EXISTS (
             SELECT 1 FROM app.documents d
             JOIN app.document_versions dv ON dv.document_id = d.id
             WHERE d.case_id = $1
           ) AS has_versions,
           EXISTS (
             SELECT 1 FROM app.document_upload_sessions
             WHERE case_id = $1 AND status = 'uploading'
               AND upload_started_at > now() - interval '20 minutes'
           ) AS has_active_uploads,
           EXISTS (
             SELECT 1 FROM app.document_deletion_jobs
             WHERE case_id = $1 AND status <> 'completed'
           ) AS has_pending_document_deletions`,
        [job.case_id]
      );
      if (remaining.rows[0].has_versions || remaining.rows[0].has_active_uploads || remaining.rows[0].has_pending_document_deletions) {
        await client.query(
          `UPDATE app.case_deletion_jobs
           SET status = 'pending', available_at = now() + interval '30 seconds',
               locked_at = NULL, lease_token = NULL
           WHERE id = $1 AND lease_token = $2`,
          [job.id, job.lease_token]
        );
        await client.query("COMMIT");
        return false;
      }

      const uploadKeyCount = uploadKeys.length;
      await client.query(
        `INSERT INTO app.audit_events
           (case_id, actor_user_id, action_code, target_type, target_id, safe_metadata)
         VALUES ($1,$2,'case.deleted','case',$1,$3::jsonb)`,
        [job.case_id, job.requested_by,
          JSON.stringify({ uploadStorageKeysRemoved: uploadKeyCount })]
      );
      await client.query(
        "DELETE FROM app.cases WHERE id = $1 AND status = 'deletion_pending'",
        [job.case_id]
      );
    }

    await client.query(
      `UPDATE app.case_deletion_jobs
       SET status = 'completed', locked_at = NULL, lease_token = NULL,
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

async function recordCaseDeletionFailure(pool, job, error) {
  const delaySeconds = Math.min(BASE_RETRY_SECONDS * (2 ** Math.max(0, job.attempt_count - 1)), MAX_RETRY_SECONDS);
  const errorCode = typeof error.code === "string" && /^[A-Z0-9_]{1,64}$/.test(error.code)
    ? error.code
    : "CASE_DELETION_FAILED";
  await pool.query(
    `UPDATE app.case_deletion_jobs
     SET status = 'failed', locked_at = NULL, lease_token = NULL,
         last_error_code = $1, available_at = now() + ($2 * interval '1 second')
     WHERE id = $3 AND status = 'processing' AND lease_token = $4`,
    [errorCode, delaySeconds, job.id, job.lease_token]
  );
}

export async function processNextCaseDeletionJob({ pool, storage, logger }) {
  const job = await claimNextCaseDeletionJob(pool);
  if (!job) return false;
  try {
    const sessions = await pool.query(
      "SELECT private_storage_key FROM app.document_upload_sessions WHERE case_id = $1",
      [job.case_id]
    );
    const uploadKeys = [...new Set(sessions.rows.map((row) => row.private_storage_key).filter(Boolean))];
    for (const key of uploadKeys) await storage.deleteObject(key);
    const completed = await completeCaseDeletion(pool, job, uploadKeys);
    if (completed) {
      logger?.info({ caseDeletionJobId: job.id }, "Case deletion completed");
    }
  } catch (error) {
    await recordCaseDeletionFailure(pool, job, error);
    logger?.warn({ caseDeletionJobId: job.id, errorCode: error.code ?? "CASE_DELETION_FAILED" }, "Case deletion failed and will be retried");
  }
  return true;
}

export async function runCaseDeletionWorker({
  pool,
  storage,
  logger,
  pollIntervalMs = 3_000,
  shouldStop = () => false
}) {
  while (!shouldStop()) {
    const processed = await processNextCaseDeletionJob({ pool, storage, logger });
    if (!processed) await new Promise((resolve) => setTimeout(resolve, pollIntervalMs));
  }
}
