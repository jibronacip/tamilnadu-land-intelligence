const MAX_ATTEMPTS = 5;
const BASE_RETRY_SECONDS = 60;
const MAX_RETRY_SECONDS = 30 * 60;
const MAX_PAGES = 100;
const MAX_REGIONS = 5_000;
const MAX_RAW_TEXT_LENGTH = 20_000;

function safeErrorCode(error) {
  return typeof error?.code === "string" && /^[A-Z0-9_]{1,64}$/.test(error.code)
    ? error.code
    : "OCR_PROCESSING_FAILED";
}

async function claimNextJob(pool) {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    const selected = await client.query(
      `SELECT outbox.id, outbox.case_id, outbox.document_version_id,
              version.private_storage_key, version.detected_media_type,
              version.byte_size, version.sha256, outbox.attempt_count
       FROM app.document_processing_outbox outbox
       JOIN app.document_versions version ON version.id = outbox.document_version_id
       WHERE outbox.event_type = 'process_document_ocr'
         AND (
           outbox.status IN ('pending', 'failed')
           OR (outbox.status = 'processing' AND
               (outbox.locked_at IS NULL OR outbox.locked_at < now() - interval '15 minutes'))
         )
         AND outbox.available_at <= now()
         AND outbox.attempt_count < $1
         AND version.malware_scan_status = 'clean'
         AND version.lifecycle_status = 'available'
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
       SET ocr_processing_status = 'processing', ocr_last_error_code = NULL
       WHERE id = $1 AND malware_scan_status = 'clean'
         AND lifecycle_status = 'available'`,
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

function validateProcessorResult(result) {
  if (!result || !["succeeded", "partial"].includes(result.status)) {
    throw Object.assign(new Error("OCR processor returned an invalid status"), { code: "OCR_INVALID_RESULT" });
  }
  if (!result.engine || typeof result.engine.name !== "string" ||
      !result.engine.name || typeof result.engine.version !== "string" ||
      !result.engine.version) {
    throw Object.assign(new Error("OCR engine metadata is missing"), { code: "OCR_INVALID_ENGINE_METADATA" });
  }
  if (!Array.isArray(result.languages) ||
      result.languages.length === 0 ||
      result.languages.some((language) => !["ta", "en"].includes(language))) {
    throw Object.assign(new Error("OCR language metadata is invalid"), { code: "OCR_INVALID_LANGUAGE_METADATA" });
  }
  if (!Array.isArray(result.pages) || result.pages.length === 0 || result.pages.length > MAX_PAGES) {
    throw Object.assign(new Error("OCR page count is outside the processing limit"), { code: "OCR_PAGE_LIMIT_EXCEEDED" });
  }

  const pageNumbers = new Set();
  let regionCount = 0;
  for (const page of result.pages) {
    if (!Number.isInteger(page.pageNumber) || page.pageNumber < 1 ||
        pageNumbers.has(page.pageNumber) ||
        !Number.isFinite(page.width) || page.width <= 0 ||
        !Number.isFinite(page.height) || page.height <= 0 ||
        !["pdf_point", "pixel"].includes(page.dimensionUnit) ||
        ![0, 90, 180, 270].includes(page.intrinsicRotation ?? 0) ||
        typeof page.derivativeStorageKey !== "string" ||
        !page.derivativeStorageKey.startsWith("derivatives/") ||
        !/^[a-f0-9]{64}$/.test(page.derivativeSha256 ?? "") ||
        typeof page.thumbnailStorageKey !== "string" ||
        !page.thumbnailStorageKey.startsWith("derivatives/") ||
        !/^[a-f0-9]{64}$/.test(page.thumbnailSha256 ?? "") ||
        !Array.isArray(page.regions)) {
      throw Object.assign(new Error("OCR page metadata is invalid"), { code: "OCR_INVALID_PAGE_METADATA" });
    }
    pageNumbers.add(page.pageNumber);
    regionCount += page.regions.length;
    if (regionCount > MAX_REGIONS) {
      throw Object.assign(new Error("OCR region count exceeds the processing limit"), { code: "OCR_REGION_LIMIT_EXCEEDED" });
    }
    for (const region of page.regions) {
      const { rawText, confidence, left, top, width, height } = region;
      if (typeof rawText !== "string" || !rawText.trim() ||
          rawText.length > MAX_RAW_TEXT_LENGTH ||
          (confidence !== null && confidence !== undefined &&
            (!Number.isFinite(confidence) || confidence < 0 || confidence > 1)) ||
          ![left, top, width, height].every(Number.isFinite) ||
          left < 0 || top < 0 || width <= 0 || height <= 0 ||
          left + width > 1.000001 || top + height > 1.000001 ||
          (region.languageCode && !["ta", "en"].includes(region.languageCode))) {
        throw Object.assign(new Error("OCR region metadata is invalid"), { code: "OCR_INVALID_REGION" });
      }
    }
  }
  return regionCount;
}

async function persistOcrResult(pool, job, result) {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    const current = await client.query(
      "SELECT status, lease_token FROM app.document_processing_outbox WHERE id = $1 FOR UPDATE",
      [job.id]
    );
    if (!current.rowCount || current.rows[0].status !== "processing" ||
        current.rows[0].lease_token !== job.lease_token) {
      await client.query("ROLLBACK");
      return false;
    }

    const regionCount = result.pages.reduce((total, page) => total + page.regions.length, 0);
    const run = await client.query(
      `INSERT INTO app.extraction_runs
         (document_version_id, engine_name, engine_version, configuration,
          languages, status, started_at, completed_at)
       VALUES ($1, $2, $3, $4::jsonb, $5, $6, now(), now())
       RETURNING id`,
      [job.document_version_id, result.engine.name, result.engine.version,
        JSON.stringify(result.configuration ?? {}),
        result.languages, result.status]
    );
    const runId = run.rows[0].id;

    for (const page of result.pages) {
      const insertedPage = await client.query(
        `INSERT INTO app.document_pages
           (document_version_id, page_number, source_width, source_height,
            dimension_unit, intrinsic_rotation, derivative_storage_key,
            derivative_sha256, thumbnail_storage_key, thumbnail_sha256,
            processing_status)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, 'rendered')
         ON CONFLICT (document_version_id, page_number) DO UPDATE
           SET source_width = EXCLUDED.source_width,
               source_height = EXCLUDED.source_height,
               dimension_unit = EXCLUDED.dimension_unit,
               intrinsic_rotation = EXCLUDED.intrinsic_rotation,
               derivative_storage_key = EXCLUDED.derivative_storage_key,
               derivative_sha256 = EXCLUDED.derivative_sha256,
               thumbnail_storage_key = EXCLUDED.thumbnail_storage_key,
               thumbnail_sha256 = EXCLUDED.thumbnail_sha256,
               processing_status = 'rendered'
         RETURNING id`,
        [job.document_version_id, page.pageNumber, page.width, page.height,
          page.dimensionUnit, page.intrinsicRotation ?? 0,
          page.derivativeStorageKey, page.derivativeSha256,
          page.thumbnailStorageKey, page.thumbnailSha256]
      );
      const pageId = insertedPage.rows[0].id;
      for (const region of page.regions) {
        await client.query(
          `INSERT INTO app.field_extractions
             (extraction_run_id, document_page_id, field_key, raw_text,
              parsed_value, normalized_value, language_code, confidence,
              bbox_left, bbox_top, bbox_width, bbox_height,
              coordinate_frame_version)
           VALUES ($1, $2, 'ocr_text', $3, NULL, NULL, $4, $5,
                   $6, $7, $8, $9, 'normalized-top-left-unrotated-v1')`,
          [runId, pageId, region.rawText, region.languageCode ?? null,
            region.confidence ?? null, region.left, region.top, region.width, region.height]
        );
      }
    }

    await client.query(
      `UPDATE app.document_versions
       SET ocr_processing_status = $1, ocr_last_error_code = NULL,
           ocr_completed_at = now()
       WHERE id = $2 AND malware_scan_status = 'clean'`,
      [result.status, job.document_version_id]
    );
    await client.query(
      `UPDATE app.document_processing_outbox
       SET status = 'completed', locked_at = NULL, lease_token = NULL,
           completed_at = now(), last_error_code = NULL
       WHERE id = $1 AND lease_token = $2`,
      [job.id, job.lease_token]
    );
    await client.query(
      `INSERT INTO app.audit_events
         (case_id, action_code, target_type, target_id, safe_metadata)
       VALUES ($1, 'document.ocr_completed', 'document_version', $2, $3::jsonb)`,
      [job.case_id, job.document_version_id,
        JSON.stringify({ engine: result.engine.name, engineVersion: result.engine.version,
          pages: result.pages.length, regions: regionCount, status: result.status })]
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

async function recordOcrFailure(pool, job, error) {
  const client = await pool.connect();
  const errorCode = safeErrorCode(error);
  const terminal = job.attempt_count >= MAX_ATTEMPTS;
  const delaySeconds = Math.min(
    BASE_RETRY_SECONDS * (2 ** Math.max(0, job.attempt_count - 1)),
    MAX_RETRY_SECONDS
  );
  try {
    await client.query("BEGIN");
    const current = await client.query(
      "SELECT status, lease_token FROM app.document_processing_outbox WHERE id = $1 FOR UPDATE",
      [job.id]
    );
    if (!current.rowCount || current.rows[0].status !== "processing" ||
        current.rows[0].lease_token !== job.lease_token) {
      await client.query("ROLLBACK");
      return;
    }
    await client.query(
      `UPDATE app.document_versions
       SET ocr_processing_status = $1, ocr_last_error_code = $2,
           ocr_completed_at = CASE WHEN $1 = 'failed' THEN now() ELSE NULL END
       WHERE id = $3 AND malware_scan_status = 'clean'`,
      [terminal ? "failed" : "queued", errorCode, job.document_version_id]
    );
    await client.query(
      `UPDATE app.document_processing_outbox
       SET status = 'failed', locked_at = NULL, lease_token = NULL,
           last_error_code = $2,
           available_at = now() + ($3 * interval '1 second')
       WHERE id = $1 AND lease_token = $4`,
      [job.id, errorCode, delaySeconds, job.lease_token]
    );
    await client.query(
      `INSERT INTO app.audit_events
         (case_id, action_code, target_type, target_id, outcome, safe_metadata)
       VALUES ($1, 'document.ocr_failed', 'document_version', $2, 'failed', $3::jsonb)`,
      [job.case_id, job.document_version_id,
        JSON.stringify({ errorCode, attempt: job.attempt_count, retryLimit: MAX_ATTEMPTS, terminal })]
    );
    await client.query("COMMIT");
  } catch (recordError) {
    await client.query("ROLLBACK").catch(() => {});
    throw recordError;
  } finally {
    client.release();
  }
}

export async function processNextDocumentOcrJob({ pool, storage, processor, logger }) {
  const job = await claimNextJob(pool);
  if (!job) return false;
  try {
    const result = await processor.processDocument({ job, storage });
    validateProcessorResult(result);
    const persisted = await persistOcrResult(pool, job, result);
    if (persisted) {
      logger?.info({ documentVersionId: job.document_version_id, pageCount: result.pages.length },
        "Document OCR completed");
    }
  } catch (error) {
    await recordOcrFailure(pool, job, error);
    logger?.warn({ documentVersionId: job.document_version_id, errorCode: safeErrorCode(error) },
      "Document OCR failed or was scheduled for retry");
  }
  return true;
}

export async function runDocumentOcrWorker({
  pool, storage, processor, logger, pollIntervalMs = 3_000, shouldStop = () => false
}) {
  while (!shouldStop()) {
    const processed = await processNextDocumentOcrJob({ pool, storage, processor, logger });
    if (!processed) await new Promise((resolve) => setTimeout(resolve, pollIntervalMs));
  }
}
