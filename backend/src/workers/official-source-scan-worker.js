const MAX_ATTEMPTS = 10;
const BASE_RETRY_SECONDS = 30;
const MAX_RETRY_SECONDS = 60 * 60;

async function claimNextJob(pool) {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    const selected = await client.query(
      `SELECT outbox.id, outbox.source_document_id,
              document.private_storage_key, outbox.attempt_count,
              permission.allowed_extract
       FROM app.official_source_processing_outbox outbox
       JOIN app.official_source_documents document
         ON document.id = outbox.source_document_id
       JOIN LATERAL (
         SELECT current_permission.*
         FROM app.official_source_permissions current_permission
         WHERE current_permission.source_version_id = document.source_version_id
         ORDER BY current_permission.created_at DESC, current_permission.id DESC
         LIMIT 1
       ) permission ON TRUE
       WHERE outbox.event_type = 'scan_source_document'
         AND permission.decision = 'approved'
         AND permission.allowed_store = TRUE
         AND (permission.valid_from IS NULL OR permission.valid_from <= CURRENT_DATE)
         AND (permission.valid_until IS NULL OR permission.valid_until >= CURRENT_DATE)
         AND NOT EXISTS (
           SELECT 1 FROM app.official_source_deletion_jobs deletion
           WHERE deletion.source_document_id = document.id
         )
         AND (
           outbox.status IN ('pending', 'failed')
           OR (outbox.status = 'processing' AND
               (outbox.locked_at IS NULL OR outbox.locked_at < now() - interval '10 minutes'))
         )
         AND outbox.available_at <= now()
         AND outbox.attempt_count < $1
       ORDER BY outbox.available_at, outbox.created_at, outbox.id
       LIMIT 1
       FOR UPDATE OF outbox SKIP LOCKED`,
      [MAX_ATTEMPTS]
    );
    if (!selected.rowCount) {
      await client.query("COMMIT");
      return null;
    }
    const job = selected.rows[0];
    const claimed = await client.query(
      `UPDATE app.official_source_processing_outbox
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

async function recordScanResult(pool, job, status) {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    const current = await client.query(
      "SELECT status, lease_token FROM app.official_source_processing_outbox WHERE id = $1 FOR UPDATE",
      [job.id]
    );
    if (!current.rowCount || current.rows[0].status !== "processing" ||
        current.rows[0].lease_token !== job.lease_token) {
      await client.query("ROLLBACK");
      return false;
    }
    const permission = await client.query(
      `SELECT decision, allowed_store, allowed_extract, allowed_derive,
              (valid_from IS NULL OR valid_from <= CURRENT_DATE) AS started,
              (valid_until IS NULL OR valid_until >= CURRENT_DATE) AS current
       FROM app.official_source_permissions
       WHERE source_version_id = (
         SELECT source_version_id FROM app.official_source_documents WHERE id = $1
       )
       ORDER BY created_at DESC, id DESC
       LIMIT 1`,
      [job.source_document_id]
    );
    const stillPermitted = permission.rowCount === 1 &&
      permission.rows[0].decision === "approved" && permission.rows[0].allowed_store === true &&
      permission.rows[0].started === true && permission.rows[0].current === true;
    const deletionRequested = await client.query(
      `SELECT 1 FROM app.official_source_deletion_jobs
       WHERE source_document_id = $1 LIMIT 1`,
      [job.source_document_id]
    );
    const clean = status === "clean";
    if (stillPermitted && deletionRequested.rowCount === 0) {
      await client.query(
        `INSERT INTO app.official_source_document_events
           (source_document_id, event_code, safe_metadata)
         VALUES ($1, $2, $3::jsonb)`,
        [
          job.source_document_id,
          clean ? "scan_clean" : "scan_rejected",
          JSON.stringify({
            scanner: "clamav",
            result: status,
            extractionPermitted: permission.rows[0].allowed_extract === true
          })
        ]
      );
    }
    if (clean && stillPermitted && permission.rows[0].allowed_extract === true &&
        permission.rows[0].allowed_derive === true && deletionRequested.rowCount === 0) {
      await client.query(
        `INSERT INTO app.official_source_extraction_outbox (source_document_id)
         VALUES ($1) ON CONFLICT (source_document_id) DO NOTHING`,
        [job.source_document_id]
      );
      await client.query(
        `INSERT INTO app.official_source_document_events
           (source_document_id, event_code, safe_metadata)
         VALUES ($1, 'extraction_queued', $2::jsonb)`,
        [job.source_document_id, JSON.stringify({
          permissionChecked: true,
          extractionPermitted: true,
          derivativesPermitted: true
        })]
      );
    }
    await client.query(
      `UPDATE app.official_source_processing_outbox
       SET status = 'completed', locked_at = NULL, lease_token = NULL,
           completed_at = now(), last_error_code = NULL
       WHERE id = $1 AND lease_token = $2`,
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

async function recordScanFailure(pool, job, error) {
  const client = await pool.connect();
  const delaySeconds = Math.min(BASE_RETRY_SECONDS * (2 ** Math.max(0, job.attempt_count - 1)), MAX_RETRY_SECONDS);
  const errorCode = typeof error.code === "string" && /^[A-Z0-9_]{1,64}$/.test(error.code)
    ? error.code
    : "SCANNER_UNAVAILABLE";
  try {
    await client.query("BEGIN");
    const current = await client.query(
      "SELECT status, lease_token FROM app.official_source_processing_outbox WHERE id = $1 FOR UPDATE",
      [job.id]
    );
    if (!current.rowCount || current.rows[0].status !== "processing" ||
        current.rows[0].lease_token !== job.lease_token) {
      await client.query("ROLLBACK");
      return false;
    }
    await client.query(
      `INSERT INTO app.official_source_document_events
         (source_document_id, event_code, safe_metadata)
       VALUES ($1, 'scan_error', $2::jsonb)`,
      [
        job.source_document_id,
        JSON.stringify({
          scanner: "clamav",
          errorCode,
          attempt: job.attempt_count,
          retryLimit: MAX_ATTEMPTS
        })
      ]
    );
    await client.query(
      `UPDATE app.official_source_processing_outbox
       SET status = 'failed', locked_at = NULL, lease_token = NULL,
           last_error_code = $1,
           available_at = now() + ($2 * interval '1 second')
       WHERE id = $3 AND status = 'processing' AND lease_token = $4`,
      [errorCode, delaySeconds, job.id, job.lease_token]
    );
    await client.query("COMMIT");
    return true;
  } catch (recordError) {
    await client.query("ROLLBACK").catch(() => {});
    throw recordError;
  } finally {
    client.release();
  }
}

export async function processNextOfficialSourceScanJob({ pool, storage, scanner, logger }) {
  const job = await claimNextJob(pool);
  if (!job) return false;
  try {
    const readable = await storage.openReadStream(job.private_storage_key);
    const result = await scanner.scanStream(readable);
    if (!result || !["clean", "infected"].includes(result.status)) {
      throw Object.assign(new Error("Scanner returned an invalid result."), {
        code: "SCANNER_INVALID_RESPONSE"
      });
    }
    await recordScanResult(pool, job, result.status);
    logger?.info({
      sourceDocumentId: job.source_document_id,
      scanResult: result.status
    }, "Official source document scan completed");
  } catch (error) {
    await recordScanFailure(pool, job, error);
    logger?.warn({
      sourceDocumentId: job.source_document_id,
      errorCode: error.code ?? "SCANNER_UNAVAILABLE"
    }, "Official source document remains quarantined after scan failure");
  }
  return true;
}

export async function runOfficialSourceScanWorker({
  pool,
  storage,
  scanner,
  logger,
  pollIntervalMs = 3_000,
  shouldStop = () => false
}) {
  while (!shouldStop()) {
    const processed = await processNextOfficialSourceScanJob({
      pool, storage, scanner, logger
    });
    if (!processed) await new Promise((resolve) => setTimeout(resolve, pollIntervalMs));
  }
}
