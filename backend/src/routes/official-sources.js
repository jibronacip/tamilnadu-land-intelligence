import { Router } from "express";
import { z } from "zod";
import { readOfficialSourceEvidencePage, searchOfficialSourceEvidence } from "../official-sources/retrieval.js";

const querySchema = z.object({
  q: z.string().trim().max(120).optional(),
  category: z.enum(["land_records", "citizen_services", "law", "guidance"]).optional(),
  limit: z.coerce.number().int().min(1).max(100).default(50),
  offset: z.coerce.number().int().min(0).max(10000).default(0)
}).strict();

const sourceIdSchema = z.string().regex(/^[a-z0-9][a-z0-9-]{2,79}$/);
const evidenceSearchSchema = z.object({
  sourceDocumentId: z.string().uuid(),
  pageNumber: z.number().int().min(1).max(100),
  q: z.string().trim().min(1).max(120),
  limit: z.number().int().min(1).max(50).default(20)
}).strict();

function invalid(response, error) {
  response.status(400).json({
    error: {
      code: "VALIDATION_ERROR",
      message: "The source query is invalid.",
      details: error.issues.map((issue) => ({
        field: issue.path.join("."),
        code: issue.code
      }))
    }
  });
}

function sourceSelect() {
  return `
    SELECT s.id, s.canonical_url AS "canonicalUrl",
           v.version_number AS "versionNumber", v.source_type AS "sourceType",
           v.category, v.authority_en AS "authorityEn",
           v.authority_ta AS "authorityTa", v.title_en AS "titleEn",
           v.title_ta AS "titleTa", v.summary_en AS "summaryEn",
           v.summary_ta AS "summaryTa", v.caution_en AS "cautionEn",
           v.caution_ta AS "cautionTa", v.jurisdiction,
           v.publication_date AS "publicationDate",
           v.checked_at AS "checkedAt", v.search_terms AS "searchTerms",
           v.content_status AS "contentStatus", v.content_sha256 AS "contentSha256",
           v.created_at AS "versionCreatedAt"
    FROM app.official_sources s
    JOIN LATERAL (
      SELECT version.*
      FROM app.official_source_versions version
      WHERE version.source_id = s.id
      ORDER BY version.version_number DESC
      LIMIT 1
    ) v ON TRUE
    WHERE s.is_active = TRUE
  `;
}

export function createOfficialSourcesRouter({ pool, storage = null, authenticate }) {
  const router = Router();

  router.get("/", async (request, response, next) => {
    const parsed = querySchema.safeParse(request.query);
    if (!parsed.success) {
      invalid(response, parsed.error);
      return;
    }
    const { q, category, limit, offset } = parsed.data;
    const values = [];
    const filters = [];
    if (category) {
      values.push(category);
      filters.push(`v.category = $${values.length}`);
    }
    if (q) {
      values.push(q.toLocaleLowerCase("en"));
      const index = values.length;
      filters.push(`position($${index} in lower(concat_ws(' ', v.title_en, v.title_ta, v.authority_en, v.authority_ta, v.summary_en, v.summary_ta, array_to_string(v.search_terms, ' ')))) > 0`);
    }
    values.push(limit);
    const limitIndex = values.length;
    values.push(offset);
    const offsetIndex = values.length;
    const where = filters.length ? ` AND ${filters.join(" AND ")}` : "";

    try {
      const result = await pool.query(
        `WITH source_rows AS (
           ${sourceSelect()}
           ${where}
         ),
         total AS (
           SELECT count(*)::int AS total_count FROM source_rows
         ),
         page_rows AS (
           SELECT * FROM source_rows
           ORDER BY category, "titleEn", id
           LIMIT $${limitIndex} OFFSET $${offsetIndex}
         )
         SELECT page_rows.*, total.total_count AS "totalCount"
         FROM total
         LEFT JOIN page_rows ON TRUE
         ORDER BY page_rows.category NULLS LAST,
                  page_rows."titleEn" NULLS LAST,
                  page_rows.id NULLS LAST`,
        values
      );
      const totalCount = result.rows[0]?.totalCount ?? 0;
      response.json({
        data: result.rows
          .filter((row) => row.id !== null)
          .map(({ totalCount: _totalCount, ...source }) => source),
        page: { limit, offset, total: totalCount }
      });
    } catch (error) {
      next(error);
    }
  });

  // This route searches one exact OCR page. It is intentionally not a global
  // index: source text remains in private object storage and is read only after
  // the retrieval service rechecks source permissions and integrity.
  router.post("/evidence/search", authenticate, async (request, response, next) => {
    response.setHeader("Cache-Control", "private, no-store");
    response.setHeader("Vary", "Authorization");
    const parsed = evidenceSearchSchema.safeParse(request.body);
    if (!parsed.success) {
      response.status(400).json({
        error: {
          code: "VALIDATION_ERROR",
          message: "The evidence search request is invalid.",
          details: parsed.error.issues.map((issue) => ({
            field: issue.path.join("."),
            code: issue.code
          }))
        }
      });
      return;
    }
    if (!storage) {
      response.status(503).json({
        error: { code: "SOURCE_EVIDENCE_UNAVAILABLE", message: "Source evidence retrieval is not configured." }
      });
      return;
    }
    try {
      const { sourceDocumentId, pageNumber, q, limit } = parsed.data;
      const evidence = await readOfficialSourceEvidencePage({
        pool, storage, sourceDocumentId, pageNumber, purpose: "assistant"
      });
      const needle = q.toLocaleLowerCase("und");
      const matches = evidence.regions
        .filter((region) => region.text.toLocaleLowerCase("und").includes(needle))
        .slice(0, limit)
        .map((region) => ({
          text: region.text,
          languageCode: region.languageCode,
          confidence: region.confidence,
          citation: region.citation
        }));
      response.json({
        data: {
          source: evidence.source,
          document: evidence.document,
          extraction: evidence.extraction,
          page: evidence.page,
          query: q,
          matches,
          searchScope: "exact_page",
          generatedAnswer: false
        }
      });
    } catch (error) {
      if (error.code === "SOURCE_EVIDENCE_NOT_AVAILABLE") {
        response.status(404).json({
          error: { code: "NOT_FOUND", message: "The requested source evidence was not found or is not available." }
        });
        return;
      }
      next(error);
    }
  });

  router.post("/evidence/search-all", authenticate, async (request, response, next) => {
    response.setHeader("Cache-Control", "private, no-store");
    response.setHeader("Vary", "Authorization");
    const schema = z.object({
      q: z.string().trim().min(1).max(120),
      limit: z.number().int().min(1).max(20).default(10),
      maxPages: z.number().int().min(1).max(25).default(20)
    }).strict();
    const parsed = schema.safeParse(request.body);
    if (!parsed.success) {
      response.status(400).json({
        error: {
          code: "VALIDATION_ERROR",
          message: "The evidence search request is invalid.",
          details: parsed.error.issues.map((issue) => ({
            field: issue.path.join("."),
            code: issue.code
          }))
        }
      });
      return;
    }
    if (!storage) {
      response.status(503).json({
        error: { code: "SOURCE_EVIDENCE_UNAVAILABLE", message: "Source evidence retrieval is not configured." }
      });
      return;
    }
    try {
      const result = await searchOfficialSourceEvidence({
        pool, storage, query: parsed.data.q,
        limit: parsed.data.limit, maxPages: parsed.data.maxPages
      });
      response.json({ data: result });
    } catch (error) {
      next(error);
    }
  });

  router.get("/:sourceId/versions", async (request, response, next) => {
    const parsedId = sourceIdSchema.safeParse(request.params.sourceId);
    if (!parsedId.success) {
      response.status(404).json({
        error: { code: "NOT_FOUND", message: "The requested source was not found." }
      });
      return;
    }
    try {
      const result = await pool.query(
        `SELECT s.id, s.canonical_url AS "canonicalUrl",
                v.version_number AS "versionNumber", v.source_type AS "sourceType",
                v.category, v.authority_en AS "authorityEn",
                v.authority_ta AS "authorityTa", v.title_en AS "titleEn",
                v.title_ta AS "titleTa", v.summary_en AS "summaryEn",
                v.summary_ta AS "summaryTa", v.caution_en AS "cautionEn",
                v.caution_ta AS "cautionTa", v.jurisdiction,
                v.publication_date AS "publicationDate",
                v.checked_at AS "checkedAt", v.content_status AS "contentStatus",
                v.content_sha256 AS "contentSha256", v.metadata,
                v.created_at AS "versionCreatedAt"
         FROM app.official_sources s
         JOIN app.official_source_versions v ON v.source_id = s.id
         WHERE s.id = $1 AND s.is_active = TRUE
         ORDER BY v.version_number DESC`,
        [parsedId.data]
      );
      if (result.rowCount === 0) {
        response.status(404).json({
          error: { code: "NOT_FOUND", message: "The requested source was not found." }
        });
        return;
      }
      response.json({ data: result.rows });
    } catch (error) {
      next(error);
    }
  });

  return router;
}
