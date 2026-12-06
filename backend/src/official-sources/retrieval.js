import { createHash } from "node:crypto";

const MAX_TEXT_PAYLOAD_BYTES = 50 * 1024 * 1024;

function unavailable() {
  return Object.assign(new Error("Official source evidence is not available for this access purpose."), {
    code: "SOURCE_EVIDENCE_NOT_AVAILABLE"
  });
}

async function readVerifiedPayload(storage, metadata) {
  const stream = await storage.openReadStream(metadata.textPayloadStorageKey);
  const chunks = [];
  let byteSize = 0;
  for await (const chunk of stream) {
    const bytes = Buffer.from(chunk);
    byteSize += bytes.length;
    if (byteSize > MAX_TEXT_PAYLOAD_BYTES) {
      throw Object.assign(new Error("Official source text payload exceeds its read limit."), {
        code: "SOURCE_TEXT_PAYLOAD_SIZE_INVALID"
      });
    }
    chunks.push(bytes);
  }
  const payloadBytes = Buffer.concat(chunks);
  const sha256 = createHash("sha256").update(payloadBytes).digest("hex");
  if (byteSize !== Number(metadata.textPayloadByteSize) ||
      sha256 !== metadata.textPayloadSha256) {
    throw Object.assign(new Error("Official source text payload failed integrity verification."), {
      code: "SOURCE_TEXT_PAYLOAD_INTEGRITY_MISMATCH"
    });
  }
  let payload;
  try {
    payload = JSON.parse(payloadBytes.toString("utf8"));
  } catch {
    throw Object.assign(new Error("Official source text payload is not valid JSON."), {
      code: "SOURCE_TEXT_PAYLOAD_INVALID"
    });
  }
  if (payload.sourceDocumentId !== metadata.sourceDocumentId ||
      payload.sourceVersionId !== metadata.sourceVersionId ||
      payload.documentSha256 !== metadata.documentSha256 ||
      payload.engine?.name !== metadata.engineName ||
      payload.engine?.version !== metadata.engineVersion ||
      JSON.stringify(payload.languages) !== JSON.stringify(metadata.languages) ||
      !Array.isArray(payload.pages) ||
      payload.pages.length !== Number(metadata.pageCount)) {
    throw Object.assign(new Error("Official source text payload provenance does not match its database record."), {
      code: "SOURCE_TEXT_PAYLOAD_PROVENANCE_MISMATCH"
    });
  }
  const totalRegions = payload.pages.reduce((sum, page) =>
    sum + (Array.isArray(page.regions) ? page.regions.length : Number.MAX_SAFE_INTEGER), 0);
  if (totalRegions !== Number(metadata.regionCount)) {
    throw Object.assign(new Error("Official source text payload region count does not match its database record."), {
      code: "SOURCE_TEXT_PAYLOAD_PROVENANCE_MISMATCH"
    });
  }
  return payload;
}

export async function readOfficialSourceEvidencePage({
  pool,
  storage,
  sourceDocumentId,
  pageNumber,
  purpose = "human_review"
}) {
  if (!pool || !storage || typeof sourceDocumentId !== "string" ||
      !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(sourceDocumentId) ||
      !Number.isInteger(pageNumber) || pageNumber < 1 || pageNumber > 100 ||
      !["human_review", "assistant"].includes(purpose)) {
    throw Object.assign(new Error("A valid source document, page number and access purpose are required."), {
      code: "INVALID_SOURCE_EVIDENCE_REQUEST"
    });
  }

  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    const metadata = await client.query(
    "SELECT source.id AS \"sourceId\",source.canonical_url AS \"canonicalUrl\",version.id AS \"sourceVersionId\",version.version_number AS \"sourceVersionNumber\",version.title_en AS \"titleEn\",version.title_ta AS \"titleTa\",version.authority_en AS \"authorityEn\",version.authority_ta AS \"authorityTa\",version.publication_date AS \"publicationDate\",version.checked_at AS \"checkedAt\",document.id AS \"sourceDocumentId\",document.title AS \"documentTitle\",document.source_document_url AS \"sourceDocumentUrl\",document.sha256 AS \"documentSha256\",run.id AS \"extractionRunId\",run.text_payload_storage_key AS \"textPayloadStorageKey\",run.text_payload_sha256 AS \"textPayloadSha256\",run.text_payload_byte_size AS \"textPayloadByteSize\",run.engine_name AS \"engineName\",run.engine_version AS \"engineVersion\",run.languages,run.status AS \"extractionStatus\",run.page_count AS \"pageCount\",run.region_count AS \"regionCount\",page.id AS \"pageId\",page.page_number AS \"pageNumber\",page.source_width AS \"sourceWidth\",page.source_height AS \"sourceHeight\",page.dimension_unit AS \"dimensionUnit\",page.intrinsic_rotation AS \"intrinsicRotation\" FROM app.official_source_documents document JOIN app.official_sources source ON source.id=document.source_id AND source.is_active=TRUE JOIN app.official_source_versions version ON version.id=document.source_version_id AND version.source_id=source.id AND version.version_number=(SELECT max(latest.version_number) FROM app.official_source_versions latest WHERE latest.source_id=source.id) JOIN LATERAL (SELECT permission.* FROM app.official_source_permissions permission WHERE permission.source_version_id=version.id ORDER BY permission.created_at DESC,permission.id DESC LIMIT 1) permission ON TRUE JOIN LATERAL (SELECT extraction.* FROM app.official_source_extraction_runs extraction WHERE extraction.source_document_id=document.id ORDER BY extraction.created_at DESC,extraction.id DESC LIMIT 1) run ON TRUE JOIN app.official_source_pages page ON page.extraction_run_id=run.id AND page.source_document_id=document.id AND page.source_version_id=version.id AND page.page_number=$2 WHERE document.id=$1 AND permission.decision='approved' AND permission.allowed_store=TRUE AND permission.allowed_extract=TRUE AND permission.allowed_display=TRUE AND (permission.valid_from IS NULL OR permission.valid_from<=CURRENT_DATE) AND (permission.valid_until IS NULL OR permission.valid_until>=CURRENT_DATE) AND ($3::text<>'assistant' OR (permission.automated_access=TRUE AND permission.commercial_use=TRUE)) AND NOT EXISTS (SELECT 1 FROM app.official_source_deletion_jobs deletion WHERE deletion.source_document_id=document.id) AND (SELECT event.event_code FROM app.official_source_document_events event WHERE event.source_document_id=document.id AND event.event_code IN ('scan_clean','scan_rejected','scan_error') ORDER BY event.created_at DESC,event.id DESC LIMIT 1)='scan_clean' FOR SHARE OF source,version",
    [sourceDocumentId, pageNumber, purpose]
  );
    if (metadata.rowCount !== 1) throw unavailable();

    const regionResult = await client.query(
    "SELECT id,region_index AS \"regionIndex\",text_sha256 AS \"textSha256\",language_code AS \"languageCode\",confidence,bbox_left AS \"left\",bbox_top AS \"top\",bbox_width AS \"width\",bbox_height AS \"height\",coordinate_frame_version AS \"coordinateFrameVersion\" FROM app.official_source_text_regions WHERE page_id=$1 AND source_document_id=$2 AND source_version_id=$3 ORDER BY region_index",
    [metadata.rows[0].pageId, sourceDocumentId, metadata.rows[0].sourceVersionId]
  );
    const payload = await readVerifiedPayload(storage, metadata.rows[0]);
    const pagePayload = payload.pages.find((page) => page.pageNumber === pageNumber);
    if (!pagePayload || !Array.isArray(pagePayload.regions)) {
    throw Object.assign(new Error("Requested source page is missing from the OCR payload."), {
      code: "SOURCE_TEXT_PAYLOAD_PAGE_MISSING"
    });
  }
    if (pagePayload.regions.length !== regionResult.rowCount) {
    throw Object.assign(new Error("Source page OCR regions do not match their provenance rows."), {
      code: "SOURCE_TEXT_PAYLOAD_REGION_MISMATCH"
    });
  }

    const payloadRegions = new Map(pagePayload.regions.map((region) => [region.regionIndex, region]));
    const regions = regionResult.rows.map((region) => {
    const stored = payloadRegions.get(region.regionIndex);
    if (!stored || typeof stored.rawText !== "string" ||
        stored.textSha256 !== region.textSha256 ||
        createHash("sha256").update(stored.rawText, "utf8").digest("hex") !== region.textSha256) {
      throw Object.assign(new Error("An OCR text region failed its provenance checksum."), {
        code: "SOURCE_TEXT_REGION_INTEGRITY_MISMATCH"
      });
    }
    return {
      id: region.id,
      regionIndex: region.regionIndex,
      text: stored.rawText,
      textSha256: region.textSha256,
      languageCode: region.languageCode,
      confidence: region.confidence,
      boundingBox: {
        left: region.left,
        top: region.top,
        width: region.width,
        height: region.height,
        coordinateFrameVersion: region.coordinateFrameVersion
      },
      citation: {
        sourceId: metadata.rows[0].sourceId,
        sourceVersionId: metadata.rows[0].sourceVersionId,
        sourceVersionNumber: metadata.rows[0].sourceVersionNumber,
        sourceDocumentId,
        documentSha256: metadata.rows[0].documentSha256,
        extractionRunId: metadata.rows[0].extractionRunId,
        pageId: metadata.rows[0].pageId,
        pageNumber,
        regionId: region.id
      }
    };
  });

    const evidence = {
    source: {
      id: metadata.rows[0].sourceId,
      canonicalUrl: metadata.rows[0].canonicalUrl,
      versionNumber: metadata.rows[0].sourceVersionNumber,
      titleEn: metadata.rows[0].titleEn,
      titleTa: metadata.rows[0].titleTa,
      authorityEn: metadata.rows[0].authorityEn,
      authorityTa: metadata.rows[0].authorityTa,
      publicationDate: metadata.rows[0].publicationDate,
      checkedAt: metadata.rows[0].checkedAt
    },
    document: {
      id: sourceDocumentId,
      title: metadata.rows[0].documentTitle,
      sourceUrl: metadata.rows[0].sourceDocumentUrl,
      sha256: metadata.rows[0].documentSha256
    },
    extraction: {
      id: metadata.rows[0].extractionRunId,
      engine: metadata.rows[0].engineName,
      engineVersion: metadata.rows[0].engineVersion,
      languages: metadata.rows[0].languages,
      status: metadata.rows[0].extractionStatus
    },
    page: {
      id: metadata.rows[0].pageId,
      number: pageNumber,
      width: metadata.rows[0].sourceWidth,
      height: metadata.rows[0].sourceHeight,
      dimensionUnit: metadata.rows[0].dimensionUnit,
      intrinsicRotation: metadata.rows[0].intrinsicRotation
    },
    regions
    };
    await client.query("COMMIT");
    return evidence;
  } catch (error) {
    await client.query("ROLLBACK").catch(() => {});
    throw error;
  } finally {
    client.release();
  }
}


const MAX_GLOBAL_SEARCH_PAGES = 25;

/**
 * Search a bounded set of pages from the currently approved source corpus.
 * Candidate selection never reads OCR text. Each candidate is then re-opened
 * through readOfficialSourceEvidencePage, which rechecks permission, source
 * version, clean scan and every payload/region checksum under database locks.
 * This is deliberately a bounded corpus scan, not a persistent full-text index.
 */
export async function searchOfficialSourceEvidence({
  pool,
  storage,
  query,
  limit = 10,
  maxPages = 20
}) {
  const normalizedQuery = typeof query === "string" ? query.trim() : "";
  if (!pool || !storage || normalizedQuery.length < 1 || normalizedQuery.length > 120 ||
      !Number.isInteger(limit) || limit < 1 || limit > 20 ||
      !Number.isInteger(maxPages) || maxPages < 1 || maxPages > MAX_GLOBAL_SEARCH_PAGES) {
    throw Object.assign(new Error("A valid query and bounded search limits are required."), {
      code: "INVALID_SOURCE_EVIDENCE_SEARCH"
    });
  }

  const candidates = await pool.query(
    `SELECT document.id AS "sourceDocumentId", page.page_number AS "pageNumber"
     FROM app.official_source_documents document
     JOIN app.official_sources source
       ON source.id = document.source_id AND source.is_active = TRUE
     JOIN app.official_source_versions version
       ON version.id = document.source_version_id
      AND version.source_id = source.id
      AND version.version_number = (
        SELECT max(latest.version_number)
        FROM app.official_source_versions latest
        WHERE latest.source_id = source.id
      )
     JOIN LATERAL (
       SELECT permission.*
       FROM app.official_source_permissions permission
       WHERE permission.source_version_id = version.id
       ORDER BY permission.created_at DESC, permission.id DESC
       LIMIT 1
     ) permission ON TRUE
     JOIN LATERAL (
       SELECT extraction.*
       FROM app.official_source_extraction_runs extraction
       WHERE extraction.source_document_id = document.id
       ORDER BY extraction.created_at DESC, extraction.id DESC
       LIMIT 1
     ) run ON TRUE
     JOIN app.official_source_pages page
       ON page.extraction_run_id = run.id
      AND page.source_document_id = document.id
      AND page.source_version_id = version.id
     WHERE permission.decision = 'approved'
       AND permission.allowed_store = TRUE
       AND permission.allowed_extract = TRUE
       AND permission.allowed_display = TRUE
       AND permission.automated_access = TRUE
       AND permission.commercial_use = TRUE
       AND (permission.valid_from IS NULL OR permission.valid_from <= CURRENT_DATE)
       AND (permission.valid_until IS NULL OR permission.valid_until >= CURRENT_DATE)
       AND NOT EXISTS (
         SELECT 1 FROM app.official_source_deletion_jobs deletion
         WHERE deletion.source_document_id = document.id
       )
       AND (
         SELECT event.event_code
         FROM app.official_source_document_events event
         WHERE event.source_document_id = document.id
           AND event.event_code IN ('scan_clean', 'scan_rejected', 'scan_error')
         ORDER BY event.created_at DESC, event.id DESC
         LIMIT 1
       ) = 'scan_clean'
     ORDER BY version.checked_at DESC NULLS LAST,
              document.acquired_at DESC,
              page.page_number ASC
     LIMIT $1`,
    [maxPages + 1]
  );

  const pageCandidates = candidates.rows.slice(0, maxPages);
  const needle = normalizedQuery.toLocaleLowerCase("und");
  const matches = [];
  let pagesExamined = 0;
  for (const candidate of pageCandidates) {
    if (matches.length >= limit) break;
    let evidence;
    try {
      evidence = await readOfficialSourceEvidencePage({
        pool,
        storage,
        sourceDocumentId: candidate.sourceDocumentId,
        pageNumber: candidate.pageNumber,
        purpose: "assistant"
      });
    } catch (error) {
      if (error.code === "SOURCE_EVIDENCE_NOT_AVAILABLE") continue;
      throw error;
    }
    pagesExamined += 1;
    for (const region of evidence.regions) {
      if (!region.text.toLocaleLowerCase("und").includes(needle)) continue;
      matches.push({
        text: region.text,
        languageCode: region.languageCode,
        confidence: region.confidence,
        source: evidence.source,
        document: evidence.document,
        extraction: evidence.extraction,
        page: evidence.page,
        citation: region.citation
      });
      if (matches.length >= limit) break;
    }
  }

  return {
    query: normalizedQuery,
    matches,
    searchScope: "approved_corpus_bounded_scan",
    generatedAnswer: false,
    coverage: {
      candidatePages: pageCandidates.length,
      pagesExamined,
      maxPages,
      truncated: candidates.rows.length > maxPages
    }
  };
}
