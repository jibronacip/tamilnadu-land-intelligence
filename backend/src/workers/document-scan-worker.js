const MAX_ATTEMPTS = 10;
const BASE_RETRY_SECONDS = 30;
const MAX_RETRY_SECONDS = 60 * 60;

async function claimNextJob(pool) {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    const selected = await client.query(
      `SELECT outbox.id, outbox.case_id, outbox.document_version_id,
              version.private_storage_key, outbox.attempt_count
       FROM app.document_processing_outbox outbox
       JOIN app.document_versions version ON version.id = outbox.document_version_id
       WHERE outbox.event_type = 'scan_document'
         AND (
           outbox.status IN ('pending', 'failed')
           OR (outbox.status = 'processing' AND
               (outbox.locked_at IS NULL OR outbox.locked_at < now() - interval '10 minutes'))
         )
         AND outbox.available_at <= now()
         AND outbox.attempt_count < $1
         AND version.lifecycle_status = 'quarantined'
       ORDER BY outbox.available_at, outbox.created_at, outbox.id
       LIMIT 1
       FOR UPDATE OF outbox, version SKIP LOCKED`,
      [MAX_ATTEMPTS]
    );
    if (!selected.rowCount) {
      await client.query("COMMIT");
      return null;
    }

    const job = selected.rows[0];
    const claimed = await client.query(
      `UPDATE app.document_processing_outbox
       SET status = 'processing', attempt_count = attempt_count + 1,
           locked_at = now(), lease_token = gen_random_uuid()
       WHERE id = $1
       RETURNING lease_token`,
      [job.id]
    );
    const leaseToken = claimed.rows[0].lease_token;
    await client.query(
      `UPDATE app.document_versions
       SET malware_scan_status = 'pending'
       WHERE id = $1 AND lifecycle_status = 'quarantined'`,
      [job.document_version_id]
    );
    await client.query("COMMIT");
    return { ...job, attempt_count: job.attempt_count + 1, lease_token: leaseToken };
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
      "SELECT status, lease_token FROM app.document_processing_outbox WHERE id = $1 FOR UPDATE",
      [job.id]
    );
    if (!current.rowCount || current.rows[0].status !== "processing" || current.rows[0].lease_token !== job.lease_token) {
      await client.query("ROLLBACK");
      return;
    }

    const clean = status === "clean";
    await client.query(
      `UPDATE app.document_versions
       SET malware_scan_status = $1,
           lifecycle_status = CASE WHEN $1 = 'clean' THEN 'available' ELSE 'quarantined' END,
           ocr_processing_status = CASE WHEN $1 = 'clean' THEN 'queued' ELSE 'skipped' END
       WHERE id = $2 AND lifecycle_status = 'quarantined'`,
      [clean ? "clean" : "rejected", job.document_version_id]
    );
    await client.query(
      `UPDATE app.document_processing_outbox
       SET status = 'completed', locked_at = NULL, lease_token = NULL,
           completed_at = now(), last_error_code = NULL
       WHERE id = $1 AND lease_token = $2`,
      [job.id, job.lease_token]
    );
    if (clean) {
      await client.query(
        `INSERT INTO app.document_processing_outbox
           (case_id, document_version_id, event_type)
         VALUES ($1, $2, 'process_document_ocr')
         ON CONFLICT (document_version_id, event_type) DO NOTHING`,
        [job.case_id, job.document_version_id]
      );
    }
    await client.query(
      `INSERT INTO app.audit_events
         (case_id, action_code, target_type, target_id, safe_metadata)
       VALUES ($1,$2,'document_version',$3,$4::jsonb)`,
      [job.case_id, clean ? "document.scan_clean" : "document.scan_rejected",
        job.document_version_id, JSON.stringify({ scanner: "clamav", result: status })]
    );
    await client.query("COMMIT");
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
      "SELECT status, lease_token FROM app.document_processing_outbox WHERE id = $1 FOR UPDATE",
      [job.id]
    );
    if (!current.rowCount || current.rows[0].status !== "processing" || current.rows[0].lease_token !== job.lease_token) {
      await client.query("ROLLBACK");
      return;
    }
    await client.query(
      `UPDATE app.document_versions
       SET malware_scan_status = 'error', lifecycle_status = 'quarantined'
       WHERE id = $1 AND lifecycle_status = 'quarantined'`,
      [job.document_version_id]
    );
    await client.query(
      `UPDATE app.document_processing_outbox
       SET status = 'failed', locked_at = NULL, lease_token = NULL, last_error_code = $2,
           available_at = now() + ($3 * interval '1 second')
       WHERE id = $1 AND status = 'processing' AND lease_token = $4`,
      [job.id, errorCode, delaySeconds, job.lease_token]
    );
    await client.query(
      `INSERT INTO app.audit_events
         (case_id, action_code, target_type, target_id, outcome, safe_metadata)
       VALUES ($1,'document.scan_failed','document_version',$2,'failed',$3::jsonb)`,
      [job.case_id, job.document_version_id,
        JSON.stringify({ scanner: "clamav", errorCode, attempt: job.attempt_count, retryLimit: MAX_ATTEMPTS })]
    );
    await client.query("COMMIT");
  } catch (recordError) {
    await client.query("ROLLBACK").catch(() => {});
    throw recordError;
  } finally {
    client.release();
  }
}

export async function processNextDocumentScanJob({ pool, storage, scanner, logger }) {
  const job = await claimNextJob(pool);
  if (!job) return false;

  try {
    const readable = await storage.openReadStream(job.private_storage_key);
    const result = await scanner.scanStream(readable);
    if (!result || !["clean", "infected"].includes(result.status)) {
      throw Object.assign(new Error("Scanner returned an invalid result"), { code: "SCANNER_INVALID_RESPONSE" });
    }
    await recordScanResult(pool, job, result.status);
    logger?.info({ documentVersionId: job.document_version_id, scanResult: result.status }, "Document scan completed");
  } catch (error) {
    await recordScanFailure(pool, job, error);
    logger?.warn({ documentVersionId: job.document_version_id, errorCode: error.code ?? "SCANNER_UNAVAILABLE" }, "Document scan failed and remains quarantined");
  }
  return true;
}

export async function runDocumentScanWorker({ pool, storage, scanner, logger, pollIntervalMs = 3_000, shouldStop = () => false }) {
  while (!shouldStop()) {
    const processed = await processNextDocumentScanJob({ pool, storage, scanner, logger });
    if (!processed) await new Promise((resolve) => setTimeout(resolve, pollIntervalMs));
  }
}
