const MAX_ATTEMPTS = 10;
const BASE_RETRY_SECONDS = 60;
const MAX_RETRY_SECONDS = 24 * 60 * 60;
const INVENTORY_PREFIXES = ["quarantine/", "derivatives/", "sources/"];

async function isStorageKeyReferenced(pool, key) {
  const result = await pool.query(
    `SELECT
       EXISTS (SELECT 1 FROM app.document_versions WHERE private_storage_key = $1)
       OR EXISTS (SELECT 1 FROM app.official_source_documents WHERE private_storage_key = $1)
       OR EXISTS (SELECT 1 FROM app.official_source_extraction_runs WHERE text_payload_storage_key = $1)
       OR EXISTS (
         SELECT 1 FROM app.document_pages
         WHERE derivative_storage_key = $1 OR thumbnail_storage_key = $1
       )
       OR EXISTS (SELECT 1 FROM app.official_source_pages WHERE derivative_storage_key = $1 OR thumbnail_storage_key = $1)
       OR EXISTS (
         SELECT 1 FROM app.document_upload_sessions
         WHERE private_storage_key = $1
           AND (
             status = 'received'
             OR (status = 'uploading' AND created_at > now() - interval '24 hours')
             OR (status = 'reserved' AND expires_at > now() - interval '24 hours')
           )
       )
       OR EXISTS (
         SELECT 1 FROM app.document_deletion_jobs
         WHERE status <> 'completed'
           AND (
             private_storage_key = $1
             OR derivative_storage_keys ? $1
           )
       ) AS referenced`,
    [key]
  );
  return result.rows[0].referenced;
}

export async function reconcileStorageOrphanPage({
  pool,
  storage,
  logger,
  graceHours = 48,
  maxPages = 10,
  pageSize = 500
}) {
  const client = await pool.connect();
  let locked = false;
  try {
    await client.query("BEGIN");
    const lock = await client.query(
      "SELECT pg_try_advisory_xact_lock(hashtextextended('storage-orphan-reconciliation', 0)) AS acquired"
    );
    if (!lock.rows[0].acquired) {
      await client.query("ROLLBACK");
      return { locked: false, pages: 0, candidates: 0 };
    }
    locked = true;
    const stateResult = await client.query(
      "SELECT prefix, continuation_token FROM app.storage_orphan_scan_state WHERE id = TRUE FOR UPDATE"
    );
    let prefix = stateResult.rows[0]?.prefix ?? INVENTORY_PREFIXES[0];
    let continuationToken = stateResult.rows[0]?.continuation_token ?? null;
    let pages = 0;
    let candidates = 0;
    let completedCycle = false;

    while (pages < maxPages) {
      const page = await storage.listObjects({ prefix, continuationToken, maxKeys: pageSize });
      for (const object of page.objects) {
        if (!object.key || !object.key.startsWith(prefix)) continue;
        const modifiedAt = new Date(object.lastModified);
        if (!Number.isFinite(modifiedAt.getTime())) continue;
        const ageMs = Date.now() - modifiedAt.getTime();
        if (ageMs < graceHours * 60 * 60 * 1000) continue;
        const referenced = await client.query(
          `SELECT
             EXISTS (SELECT 1 FROM app.document_versions WHERE private_storage_key = $1)
             OR EXISTS (SELECT 1 FROM app.official_source_documents WHERE private_storage_key = $1)
             OR EXISTS (SELECT 1 FROM app.official_source_extraction_runs WHERE text_payload_storage_key = $1)
             OR EXISTS (
         SELECT 1 FROM app.document_pages
         WHERE derivative_storage_key = $1 OR thumbnail_storage_key = $1
       )
       OR EXISTS (SELECT 1 FROM app.official_source_pages WHERE derivative_storage_key = $1 OR thumbnail_storage_key = $1)
             OR EXISTS (
               SELECT 1 FROM app.document_upload_sessions
               WHERE private_storage_key = $1
                 AND (
                   status = 'received'
                   OR (status = 'uploading' AND created_at > now() - interval '24 hours')
                   OR (status = 'reserved' AND expires_at > now() - interval '24 hours')
                 )
             )
             OR EXISTS (
               SELECT 1 FROM app.document_deletion_jobs
               WHERE status <> 'completed'
                 AND (
                   private_storage_key = $1
                   OR derivative_storage_keys ? $1
                 )
             ) AS referenced`,
          [object.key]
        );
        if (referenced.rows[0].referenced) continue;
        const inserted = await client.query(
          `INSERT INTO app.storage_orphan_cleanup_jobs
             (storage_key, object_last_modified, not_before)
           VALUES ($1,$2,now() + interval '1 hour')
           ON CONFLICT (storage_key) DO UPDATE
           SET status = 'pending', object_last_modified = EXCLUDED.object_last_modified,
               not_before = EXCLUDED.not_before, available_at = now(),
               attempt_count = 0, locked_at = NULL, lease_token = NULL,
               last_error_code = NULL, completed_at = NULL
           WHERE app.storage_orphan_cleanup_jobs.status = 'skipped'
           RETURNING id`,
          [object.key, modifiedAt]
        );
        if (inserted.rowCount) candidates += 1;
      }

      pages += 1;
      continuationToken = page.nextToken;
      if (continuationToken) {
        await client.query(
          `UPDATE app.storage_orphan_scan_state
           SET continuation_token = $1, updated_at = now()
           WHERE id = TRUE`,
          [continuationToken]
        );
        continue;
      }

      const currentIndex = INVENTORY_PREFIXES.indexOf(prefix);
      if (currentIndex < INVENTORY_PREFIXES.length - 1) {
        prefix = INVENTORY_PREFIXES[currentIndex + 1];
        continuationToken = null;
        await client.query(
          `UPDATE app.storage_orphan_scan_state
           SET prefix = $1, continuation_token = NULL, updated_at = now()
           WHERE id = TRUE`,
          [prefix]
        );
      } else {
        prefix = INVENTORY_PREFIXES[0];
        continuationToken = null;
        completedCycle = true;
        await client.query(
          `UPDATE app.storage_orphan_scan_state
           SET prefix = $1, continuation_token = NULL,
               last_completed_at = now(), updated_at = now()
           WHERE id = TRUE`,
          [prefix]
        );
        break;
      }
    }

    await client.query("COMMIT");
    if (candidates) logger?.info({ candidates, pages }, "Unreferenced private objects queued for delayed cleanup");
    return { locked, pages, candidates, completedCycle };
  } catch (error) {
    await client.query("ROLLBACK").catch(() => {});
    throw error;
  } finally {
    client.release();
  }
}

async function claimNextOrphanJob(pool) {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    const selected = await client.query(
      `SELECT id, storage_key, attempt_count
       FROM app.storage_orphan_cleanup_jobs
       WHERE (
         status IN ('pending', 'failed')
         OR (status = 'processing' AND
             (locked_at IS NULL OR locked_at < now() - interval '10 minutes'))
       )
         AND available_at <= now()
         AND not_before <= now()
         AND attempt_count < $1
       ORDER BY available_at, not_before, id
       LIMIT 1
       FOR UPDATE SKIP LOCKED`,
      [MAX_ATTEMPTS]
    );
    if (!selected.rowCount) {
      await client.query("COMMIT");
      return null;
    }
    const job = selected.rows[0];
    const claimed = await client.query(
      `UPDATE app.storage_orphan_cleanup_jobs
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

async function finishOrphanJob(pool, job, status, errorCode = null) {
  const result = await pool.query(
    `UPDATE app.storage_orphan_cleanup_jobs
     SET status = $1, locked_at = NULL, lease_token = NULL,
         last_error_code = $2,
         completed_at = CASE WHEN $1 IN ('completed', 'skipped') THEN now() ELSE NULL END
     WHERE id = $3 AND status = 'processing' AND lease_token = $4`,
    [status, errorCode, job.id, job.lease_token]
  );
  return result.rowCount === 1;
}

async function retryOrphanJob(pool, job, error) {
  const delaySeconds = Math.min(BASE_RETRY_SECONDS * (2 ** Math.max(0, job.attempt_count - 1)), MAX_RETRY_SECONDS);
  const errorCode = typeof error.code === "string" && /^[A-Z0-9_]{1,64}$/.test(error.code)
    ? error.code
    : "STORAGE_ORPHAN_DELETE_FAILED";
  await pool.query(
    `UPDATE app.storage_orphan_cleanup_jobs
     SET status = 'failed', locked_at = NULL, lease_token = NULL,
         last_error_code = $1, available_at = now() + ($2 * interval '1 second')
     WHERE id = $3 AND status = 'processing' AND lease_token = $4`,
    [errorCode, delaySeconds, job.id, job.lease_token]
  );
}

export async function processNextStorageOrphanJob({ pool, storage, logger }) {
  const job = await claimNextOrphanJob(pool);
  if (!job) return false;
  try {
    if (await isStorageKeyReferenced(pool, job.storage_key)) {
      await finishOrphanJob(pool, job, "skipped", "REFERENCE_REAPPEARED");
      logger?.info({ orphanJobId: job.id }, "Orphan cleanup skipped because a database reference exists");
      return true;
    }
    await storage.deleteObject(job.storage_key);
    await finishOrphanJob(pool, job, "completed");
    logger?.info({ orphanJobId: job.id }, "Orphan storage object removed");
  } catch (error) {
    await retryOrphanJob(pool, job, error);
    logger?.warn({ orphanJobId: job.id, errorCode: error.code ?? "STORAGE_ORPHAN_DELETE_FAILED" }, "Orphan cleanup failed and will be retried");
  }
  return true;
}

export async function runStorageOrphanWorker({
  pool,
  storage,
  logger,
  pollIntervalMs = 5_000,
  scanIntervalMs = 6 * 60 * 60 * 1000,
  graceHours = 48,
  shouldStop = () => false
}) {
  let lastScanAt = 0;
  while (!shouldStop()) {
    if (Date.now() - lastScanAt >= scanIntervalMs) {
      const scan = await reconcileStorageOrphanPage({ pool, storage, logger, graceHours });
      if (scan.completedCycle || !scan.locked) lastScanAt = Date.now();
    }
    let processed = false;
    for (let count = 0; count < 25 && !shouldStop(); count += 1) {
      const next = await processNextStorageOrphanJob({ pool, storage, logger });
      if (!next) break;
      processed = true;
    }
    if (!processed) await new Promise((resolve) => setTimeout(resolve, pollIntervalMs));
  }
}
