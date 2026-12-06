import { createHash, randomUUID } from "node:crypto";
import { Readable } from "node:stream";

const MAX_ATTEMPTS = 5;
const MAX_TEXT_PAYLOAD_BYTES = 50 * 1024 * 1024;

async function claim(pool) {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    const selected = await client.query(
      "SELECT o.id, o.source_document_id, d.source_id, d.source_version_id, d.private_storage_key, d.media_type AS detected_media_type, d.byte_size, d.sha256, o.attempt_count FROM app.official_source_extraction_outbox o JOIN app.official_source_documents d ON d.id=o.source_document_id JOIN LATERAL (SELECT p.* FROM app.official_source_permissions p WHERE p.source_version_id=d.source_version_id ORDER BY p.created_at DESC,p.id DESC LIMIT 1) permission ON TRUE WHERE permission.decision='approved' AND permission.allowed_store AND permission.allowed_extract AND permission.allowed_derive AND (permission.valid_from IS NULL OR permission.valid_from<=CURRENT_DATE) AND (permission.valid_until IS NULL OR permission.valid_until>=CURRENT_DATE) AND NOT EXISTS (SELECT 1 FROM app.official_source_deletion_jobs x WHERE x.source_document_id=d.id) AND EXISTS (SELECT 1 FROM app.official_source_processing_outbox s WHERE s.source_document_id=d.id AND s.event_type='scan_source_document' AND s.status='completed') AND EXISTS (SELECT 1 FROM app.official_source_document_events e WHERE e.source_document_id=d.id AND e.event_code='scan_clean') AND (o.status IN ('pending','failed') OR (o.status='processing' AND (o.locked_at IS NULL OR o.locked_at<now()-interval '60 minutes'))) AND o.available_at<=now() AND o.attempt_count<$1 ORDER BY o.available_at,o.created_at,o.id LIMIT 1 FOR UPDATE OF o SKIP LOCKED",
      [MAX_ATTEMPTS]
    );
    if (!selected.rowCount) {
      await client.query("COMMIT");
      return null;
    }
    const job = selected.rows[0];
    const lease = await client.query(
      "UPDATE app.official_source_extraction_outbox SET status='processing',attempt_count=attempt_count+1,locked_at=now(),lease_token=gen_random_uuid() WHERE id=$1 RETURNING lease_token",
      [job.id]
    );
    await client.query("COMMIT");
    return { ...job, attempt_count: job.attempt_count + 1, lease_token: lease.rows[0].lease_token };
  } catch (error) {
    await client.query("ROLLBACK").catch(() => {});
    throw error;
  } finally {
    client.release();
  }
}

function validate(result) {
  if (!result || !["succeeded", "partial"].includes(result.status) ||
      typeof result.engine?.name !== "string" || !result.engine.name ||
      typeof result.engine?.version !== "string" || !result.engine.version ||
      (result.configuration != null && (typeof result.configuration !== "object" || Array.isArray(result.configuration))) ||
      !Array.isArray(result.languages) || !result.languages.length ||
      result.languages.some((x) => !["ta", "en"].includes(x)) ||
      !Array.isArray(result.pages) || !result.pages.length || result.pages.length > 100) {
    throw Object.assign(new Error("Invalid OCR run metadata"), { code: "SOURCE_OCR_INVALID_RESULT" });
  }
  let count = 0;
  const seen = new Set();
  for (const page of result.pages) {
    if (!Number.isInteger(page.pageNumber) || page.pageNumber < 1 || page.pageNumber > 100 ||
        seen.has(page.pageNumber) || !Number.isFinite(page.width) || page.width <= 0 ||
        !Number.isFinite(page.height) || page.height <= 0 ||
        !["pdf_point", "pixel"].includes(page.dimensionUnit) ||
        ![0, 90, 180, 270].includes(page.intrinsicRotation ?? 0) ||
        !page.derivativeStorageKey?.startsWith("derivatives/") ||
        !/^[a-f0-9]{64}$/.test(page.derivativeSha256 ?? "") ||
        !page.thumbnailStorageKey?.startsWith("derivatives/") ||
        !/^[a-f0-9]{64}$/.test(page.thumbnailSha256 ?? "") ||
        !Array.isArray(page.regions)) {
      throw Object.assign(new Error("Invalid OCR page provenance"), { code: "SOURCE_OCR_INVALID_PAGE" });
    }
    seen.add(page.pageNumber);
    count += page.regions.length;
    if (count > 5000) throw Object.assign(new Error("OCR region limit exceeded"), { code: "SOURCE_OCR_REGION_LIMIT" });
    for (const region of page.regions) {
      if (typeof region.rawText !== "string" || !region.rawText.trim() || region.rawText.length > 20000 ||
          (region.confidence != null && (!Number.isFinite(region.confidence) || region.confidence < 0 || region.confidence > 1)) ||
          ![region.left, region.top, region.width, region.height].every(Number.isFinite) ||
          region.left < 0 || region.top < 0 || region.width <= 0 || region.height <= 0 ||
          region.left + region.width > 1.000001 || region.top + region.height > 1.000001 ||
          (region.languageCode != null && !["ta", "en"].includes(region.languageCode))) {
        throw Object.assign(new Error("Invalid OCR text region"), { code: "SOURCE_OCR_INVALID_REGION" });
      }
    }
  }
  return count;
}

async function persist(pool, job, result, count, textPayload) {
  const client = await pool.connect();
  const keys = [textPayload.storageKey, ...result.pages.flatMap((page) => [page.derivativeStorageKey, page.thumbnailStorageKey])];
  try {
    await client.query("BEGIN");
    const lease = await client.query("SELECT status,lease_token FROM app.official_source_extraction_outbox WHERE id=$1 FOR UPDATE", [job.id]);
    if (!lease.rowCount || lease.rows[0].status !== "processing" || lease.rows[0].lease_token !== job.lease_token) {
      await client.query("ROLLBACK");
      return { saved: false, cleanup: keys };
    }
    const permission = await client.query("SELECT decision,allowed_store,allowed_extract,allowed_derive,(valid_from IS NULL OR valid_from<=CURRENT_DATE) AS started,(valid_until IS NULL OR valid_until>=CURRENT_DATE) AS current FROM app.official_source_permissions WHERE source_version_id=$1 ORDER BY created_at DESC,id DESC LIMIT 1", [job.source_version_id]);
    const p = permission.rows[0];
    const allowed = !!p && p.decision === "approved" && p.allowed_store && p.allowed_extract && p.allowed_derive && p.started && p.current;
    const deletion = await client.query("SELECT 1 FROM app.official_source_deletion_jobs WHERE source_document_id=$1 LIMIT 1", [job.source_document_id]);
    if (!allowed || deletion.rowCount) {
      await client.query("UPDATE app.official_source_extraction_outbox SET status='completed',locked_at=NULL,lease_token=NULL,completed_at=now(),last_error_code='PERMISSION_REVOKED' WHERE id=$1 AND lease_token=$2", [job.id, job.lease_token]);
      await client.query("COMMIT");
      return { saved: false, cleanup: keys };
    }
    const run = await client.query(
      "INSERT INTO app.official_source_extraction_runs (source_document_id,source_version_id,document_sha256,text_payload_storage_key,text_payload_sha256,text_payload_byte_size,engine_name,engine_version,configuration,languages,status,page_count,region_count) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9::jsonb,$10,$11,$12,$13) RETURNING id",
      [job.source_document_id, job.source_version_id, job.sha256, textPayload.storageKey, textPayload.sha256, textPayload.byteSize, result.engine.name, result.engine.version, JSON.stringify(result.configuration ?? {}), result.languages, result.status, result.pages.length, count]
    );
    for (const page of result.pages) {
      const inserted = await client.query(
        "INSERT INTO app.official_source_pages (extraction_run_id,source_document_id,source_version_id,page_number,source_width,source_height,dimension_unit,intrinsic_rotation,derivative_storage_key,derivative_sha256,thumbnail_storage_key,thumbnail_sha256) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12) RETURNING id",
        [run.rows[0].id, job.source_document_id, job.source_version_id, page.pageNumber, page.width, page.height, page.dimensionUnit, page.intrinsicRotation ?? 0, page.derivativeStorageKey, page.derivativeSha256, page.thumbnailStorageKey, page.thumbnailSha256]
      );
      for (let index = 0; index < page.regions.length; index += 1) {
        const region = page.regions[index];
        const hash = createHash("sha256").update(region.rawText, "utf8").digest("hex");
        await client.query(
          "INSERT INTO app.official_source_text_regions (page_id,source_document_id,source_version_id,region_index,text_sha256,language_code,confidence,bbox_left,bbox_top,bbox_width,bbox_height,coordinate_frame_version) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,'normalized-top-left-unrotated-v1')",
          [inserted.rows[0].id, job.source_document_id, job.source_version_id, index, hash, region.languageCode ?? null, region.confidence ?? null, region.left, region.top, region.width, region.height]
        );
      }
    }
    await client.query(
      "INSERT INTO app.official_source_document_events (source_document_id,event_code,safe_metadata) VALUES ($1,'extraction_succeeded',$2::jsonb)",
      [job.source_document_id, JSON.stringify({ extractionRunId: run.rows[0].id, engine: result.engine.name, engineVersion: result.engine.version, languages: result.languages, pages: result.pages.length, regions: count, status: result.status, documentSha256: job.sha256 })]
    );
    await client.query("UPDATE app.official_source_extraction_outbox SET status='completed',locked_at=NULL,lease_token=NULL,completed_at=now(),last_error_code=NULL WHERE id=$1 AND lease_token=$2", [job.id, job.lease_token]);
    await client.query("COMMIT");
    return { saved: true, cleanup: [] };
  } catch (error) {
    await client.query("ROLLBACK").catch(() => {});
    throw error;
  } finally {
    client.release();
  }
}

async function recordFailure(pool, job, error) {
  const client = await pool.connect();
  const code = typeof error.code === "string" && /^[A-Z0-9_]{1,64}$/.test(error.code) ? error.code : "SOURCE_EXTRACTION_FAILED";
  const terminal = job.attempt_count >= MAX_ATTEMPTS;
  const delay = Math.min(60 * (2 ** Math.max(0, job.attempt_count - 1)), 1800);
  try {
    await client.query("BEGIN");
    const lease = await client.query("SELECT status,lease_token FROM app.official_source_extraction_outbox WHERE id=$1 FOR UPDATE", [job.id]);
    if (!lease.rowCount || lease.rows[0].status !== "processing" || lease.rows[0].lease_token !== job.lease_token) {
      await client.query("ROLLBACK");
      return;
    }
    await client.query("UPDATE app.official_source_extraction_outbox SET status='failed',locked_at=NULL,lease_token=NULL,last_error_code=$2,available_at=now()+($3*interval '1 second') WHERE id=$1 AND lease_token=$4", [job.id, code, delay, job.lease_token]);
    await client.query("INSERT INTO app.official_source_document_events (source_document_id,event_code,safe_metadata) VALUES ($1,'extraction_failed',$2::jsonb)", [job.source_document_id, JSON.stringify({ errorCode: code, attempt: job.attempt_count, retryLimit: MAX_ATTEMPTS, terminal })]);
    await client.query("COMMIT");
  } catch (error) {
    await client.query("ROLLBACK").catch(() => {});
    throw error;
  } finally {
    client.release();
  }
}


async function cleanupUnreferencedArtifacts(pool, storage, keys) {
  for (const key of keys) {
    const reference = await pool.query(
      "SELECT EXISTS (SELECT 1 FROM app.official_source_extraction_runs WHERE text_payload_storage_key=$1) OR EXISTS (SELECT 1 FROM app.official_source_pages WHERE derivative_storage_key=$1 OR thumbnail_storage_key=$1) AS referenced",
      [key]
    );
    if (!reference.rows[0]?.referenced) await storage.deleteObject(key);
  }
}

export async function processNextOfficialSourceExtractionJob({ pool, storage, processor, logger }) {
  const job = await claim(pool);
  if (!job) return false;
  let result;
  let textPayloadKey = null;
  try {
    result = await processor.processDocument({ job: { ...job, document_version_id: job.source_document_id }, storage });
    const count = validate(result);
    const textPayloadBytes = Buffer.from(JSON.stringify({
      sourceDocumentId: job.source_document_id,
      sourceVersionId: job.source_version_id,
      documentSha256: job.sha256,
      engine: result.engine,
      languages: result.languages,
      pages: result.pages.map((page) => ({
        pageNumber: page.pageNumber,
        regions: page.regions.map((region, regionIndex) => ({
          regionIndex,
          rawText: region.rawText,
          textSha256: createHash("sha256").update(region.rawText, "utf8").digest("hex")
        }))
      }))
    }));
    textPayloadKey = `sources/${job.source_id}/${randomUUID()}`;
    const storedPayload = await storage.putStream(textPayloadKey, Readable.from(textPayloadBytes));
    if (storedPayload.byteSize !== textPayloadBytes.length) {
      throw Object.assign(new Error("Stored OCR payload size did not match its encoded size"), { code: "SOURCE_TEXT_PAYLOAD_SIZE_MISMATCH" });
    }
    const textPayload = { storageKey: textPayloadKey, sha256: storedPayload.sha256, byteSize: storedPayload.byteSize };
    const outcome = await persist(pool, job, result, count, textPayload);
    if (outcome.cleanup.length) await Promise.allSettled(outcome.cleanup.map((key) => storage.deleteObject(key)));
    if (outcome.saved) logger?.info({ sourceDocumentId: job.source_document_id, pages: result.pages.length, regions: count }, "Official source OCR completed");
  } catch (error) {
    await recordFailure(pool, job, error).catch((recordError) => {
      logger?.warn({ sourceDocumentId: job.source_document_id, errorCode: codeOf(recordError) }, "Could not record official source extraction failure");
    });
    const keys = [textPayloadKey, ...(result?.pages ?? []).flatMap((page) => [page.derivativeStorageKey, page.thumbnailStorageKey])]
      .filter((key) => typeof key === "string" && (key.startsWith("derivatives/") || key.startsWith("sources/")));
    await Promise.allSettled(keys.map((key) => cleanupUnreferencedArtifacts(pool, storage, [key])));
    logger?.warn({ sourceDocumentId: job.source_document_id, errorCode: codeOf(error) }, "Official source extraction failed or will retry");
  }
  return true;
}

function codeOf(error) {
  return typeof error?.code === "string" && /^[A-Z0-9_]{1,64}$/.test(error.code) ? error.code : "SOURCE_EXTRACTION_FAILED";
}

export async function runOfficialSourceExtractionWorker({ pool, storage, processor, logger, pollIntervalMs = 3000, shouldStop = () => false }) {
  while (!shouldStop()) {
    const processed = await processNextOfficialSourceExtractionJob({ pool, storage, processor, logger });
    if (!processed) await new Promise((resolve) => setTimeout(resolve, pollIntervalMs));
  }
}
