const MAX_ATTEMPTS = 10;
const BASE_RETRY_SECONDS = 30;
const MAX_RETRY_SECONDS = 60 * 60;

async function claimNextJob(pool) {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    const selected = await client.query(
      `SELECT job.id, job.source_document_id, job.requested_by,
              job.attempt_count, document.private_storage_key,
              COALESCE((
                SELECT array_agg(page.derivative_storage_key || E'\n' || page.thumbnail_storage_key)
                FROM app.official_source_pages page
                WHERE page.source_document_id = document.id
              ), ARRAY[]::text[]) AS derivative_key_pairs,
              COALESCE((
                SELECT array_agg(run.text_payload_storage_key)
                FROM app.official_source_extraction_runs run
                WHERE run.source_document_id = document.id
              ), ARRAY[]::text[]) AS text_payload_keys
       FROM app.official_source_deletion_jobs job
       JOIN app.official_source_documents document
         ON document.id = job.source_document_id
       WHERE (
         job.status IN ('pending', 'failed')
         OR (job.status = 'processing' AND
             (job.locked_at IS NULL OR job.locked_at < now() - interval '10 minutes'))
       )
         AND job.available_at <= now()
         AND job.attempt_count < $1
         AND NOT EXISTS (
           SELECT 1 FROM app.official_source_extraction_outbox extraction
           WHERE extraction.source_document_id = job.source_document_id
             AND extraction.status = 'processing'
             AND extraction.locked_at > now() - interval '60 minutes'
         )
         AND NOT EXISTS (
           SELECT 1
           FROM app.official_source_processing_outbox scan
           WHERE scan.source_document_id = job.source_document_id
             AND scan.event_type = 'scan_source_document'
             AND scan.status = 'processing'
             AND scan.locked_at > now() - interval '10 minutes'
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
      `UPDATE app.official_source_deletion_jobs
       SET status = 'processing', attempt_count = attempt_count + 1,
           locked_at = now(), lease_token = gen_random_uuid()
       WHERE id = $1
       RETURNING lease_token`,
      [job.id]
    );
    await client.query("COMMIT");
    return {
      ...job,
      attempt_count: job.attempt_count + 1,
      lease_token: claimed.rows[0].lease_token
    };
  } catch (error) {
    await client.query("ROLLBACK").catch(() => {});
    throw error;
  } finally {
    client.release();
  }
}

async function recordFailure(pool, job, error) {
  const client = await pool.connect();
  const delaySeconds = Math.min(
    BASE_RETRY_SECONDS * (2 ** Math.max(0, job.attempt_count - 1)),
    MAX_RETRY_SECONDS
  );
  const errorCode = typeof error.code === "string" && /^[A-Z0-9_]{1,64}$/.test(error.code)
    ? error.code
    : "SOURCE_STORAGE_DELETE_FAILED";
  try {
    await client.query("BEGIN");
    const current = await client.query(
      "SELECT status, lease_token FROM app.official_source_deletion_jobs WHERE id = $1 FOR UPDATE",
      [job.id]
    );
    if (!current.rowCount || current.rows[0].status !== "processing" ||
        current.rows[0].lease_token !== job.lease_token) {
      await client.query("ROLLBACK");
      return;
    }
    await client.query(
      `UPDATE app.official_source_deletion_jobs
       SET status = 'failed', locked_at = NULL, lease_token = NULL,
           last_error_code = $2,
           available_at = now() + ($3 * interval '1 second')
       WHERE id = $1 AND lease_token = $4`,
      [job.id, errorCode, delaySeconds, job.lease_token]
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
      "SELECT status, lease_token FROM app.official_source_deletion_jobs WHERE id = $1 FOR UPDATE",
      [job.id]
    );
    if (!current.rowCount || current.rows[0].status !== "processing" ||
        current.rows[0].lease_token !== job.lease_token) {
      await client.query("ROLLBACK");
      return false;
    }
    await client.query(
      `INSERT INTO app.official_source_document_events
         (source_document_id, event_code, actor_user_id, safe_metadata)
       VALUES ($1, 'deleted', $2, $3::jsonb)`,
      [job.source_document_id, job.requested_by, JSON.stringify({
        privateObjectRemoved: true,
        metadataRetained: true
      })]
    );
    await client.query(
      `UPDATE app.official_source_deletion_jobs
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

export async function processNextOfficialSourceDeletionJob({ pool, storage, logger }) {
  const job = await claimNextJob(pool);
  if (!job) return false;
  try {
    for (const key of job.text_payload_keys ?? []) {
      if (key) await storage.deleteObject(key);
    }
    for (const pair of job.derivative_key_pairs ?? []) {
      const [derivativeKey, thumbnailKey] = pair.split("\n");
      if (derivativeKey) await storage.deleteObject(derivativeKey);
      if (thumbnailKey) await storage.deleteObject(thumbnailKey);
    }
    await storage.deleteObject(job.private_storage_key);
    const completed = await completeDeletion(pool, job);
    if (completed) {
      logger?.info({ sourceDocumentId: job.source_document_id }, "Revoked official source document deleted");
    }
  } catch (error) {
    await recordFailure(pool, job, error);
    logger?.warn({
      sourceDocumentId: job.source_document_id,
      errorCode: error.code ?? "SOURCE_STORAGE_DELETE_FAILED"
    }, "Official source deletion failed and will be retried");
  }
  return true;
}

export async function runOfficialSourceDeletionWorker({
  pool,
  storage,
  logger,
  pollIntervalMs = 3_000,
  shouldStop = () => false
}) {
  while (!shouldStop()) {
    const processed = await processNextOfficialSourceDeletionJob({ pool, storage, logger });
    if (!processed) await new Promise((resolve) => setTimeout(resolve, pollIntervalMs));
  }
}
