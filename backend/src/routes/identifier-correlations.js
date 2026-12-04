import { Router } from "express";
import { z } from "zod";

const uuid = z.string().uuid();
const createSchema = z.object({
  fromIdentifierId: uuid,
  toIdentifierId: uuid,
  relation: z.enum(["same_as", "split_into", "merged_into", "renumbered_to", "partial", "uncertain"]),
  evidenceReference: z.string().trim().min(1).max(500).optional(),
  evidenceSummary: z.string().trim().min(1).max(2000),
  sourceDocumentVersionId: uuid.optional(),
  sourceDocumentPageId: uuid.optional(),
  sourceFieldExtractionId: uuid.optional()
}).strict().superRefine((value, context) => {
  if ((value.sourceDocumentPageId || value.sourceFieldExtractionId) && !value.sourceDocumentVersionId) {
    context.addIssue({ code: "custom", path: ["sourceDocumentVersionId"], message: "A source document version is required for page or field provenance" });
  }
}).refine((value) => value.fromIdentifierId !== value.toIdentifierId, {
  path: ["toIdentifierId"],
  message: "A correlation must connect two different identifiers"
});

const reviewSchema = z.object({
  status: z.enum(["accepted", "rejected", "needs_more_evidence"]),
  reason: z.string().trim().min(1).max(2000)
}).strict();

function notFound(response) {
  response.status(404).json({
    error: { code: "NOT_FOUND", message: "The requested case or correlation was not found." }
  });
}

function invalid(response, error) {
  response.status(400).json({
    error: {
      code: "VALIDATION_ERROR",
      message: "The correlation details are invalid.",
      details: error.issues.map((issue) => ({
        field: issue.path.join("."),
        code: issue.code
      }))
    }
  });
}

export function createIdentifierCorrelationRouter({ pool }) {
  const router = Router({ mergeParams: true });

  router.use((request, response, next) => {
    const parsed = uuid.safeParse(request.params.caseId);
    if (!parsed.success) {
      notFound(response);
      return;
    }
    request.caseId = parsed.data;
    next();
  });

  router.get("/", async (request, response, next) => {
    try {
      const result = await pool.query(
        `SELECT corr.id, corr.case_id AS "caseId",
                corr.from_identifier_id AS "fromIdentifierId",
                corr.to_identifier_id AS "toIdentifierId",
                corr.relation, corr.evidence_reference AS "evidenceReference",
                corr.evidence_summary AS "evidenceSummary",
                corr.source_document_version_id AS "sourceDocumentVersionId",
                corr.source_document_page_id AS "sourceDocumentPageId",
                corr.source_field_extraction_id AS "sourceFieldExtractionId",
                corr.status, corr.created_by AS "createdBy",
                corr.created_at AS "createdAt", corr.reviewed_by AS "reviewedBy",
                corr.reviewed_at AS "reviewedAt",
                COALESCE(
                  (
                    SELECT json_agg(
                      json_build_object(
                        'id', event.id,
                        'previousStatus', event.previous_status,
                        'newStatus', event.new_status,
                        'reason', event.reason,
                        'reviewerUserId', event.reviewer_user_id,
                        'createdAt', event.created_at
                      ) ORDER BY event.created_at, event.id
                    )
                    FROM app.parcel_identifier_correlation_events event
                    WHERE event.correlation_id = corr.id
                  ),
                  '[]'::json
                ) AS "reviewEvents",
                from_id.identifier_system AS "fromSystem",
                from_id.raw_value AS "fromRawValue",
                to_id.identifier_system AS "toSystem",
                to_id.raw_value AS "toRawValue"
         FROM app.parcel_identifier_correlations corr
         JOIN app.case_members cm ON cm.case_id = corr.case_id
         JOIN app.cases c ON c.id = corr.case_id
         JOIN app.parcel_identifiers from_id ON from_id.id = corr.from_identifier_id
         JOIN app.parcel_identifiers to_id ON to_id.id = corr.to_identifier_id
         WHERE corr.case_id = $1 AND cm.user_id = $2 AND c.status <> 'deleted'
         ORDER BY corr.created_at DESC, corr.id`,
        [request.caseId, request.auth.userId]
      );
      response.json({ data: result.rows });
    } catch (error) {
      next(error);
    }
  });

  router.post("/", async (request, response, next) => {
    const parsed = createSchema.safeParse(request.body);
    if (!parsed.success) {
      invalid(response, parsed.error);
      return;
    }

    let client;
    try {
      client = await pool.connect();
      await client.query("BEGIN");
      const member = await client.query(
        `SELECT cm.role FROM app.case_members cm
         JOIN app.cases c ON c.id = cm.case_id
         WHERE cm.case_id = $1 AND cm.user_id = $2 AND c.status <> 'deleted'
         FOR SHARE OF cm, c`,
        [request.caseId, request.auth.userId]
      );
      if (member.rowCount === 0) {
        await client.query("ROLLBACK");
        notFound(response);
        return;
      }
      if (!["owner", "editor"].includes(member.rows[0].role)) {
        await client.query("ROLLBACK");
        response.status(403).json({
          error: { code: "FORBIDDEN", message: "Your case role does not allow proposing correlations." }
        });
        return;
      }

      const value = parsed.data;
      const identifiers = await client.query(
        `SELECT pi.id
         FROM app.parcel_identifiers pi
         JOIN app.parcels p ON p.id = pi.parcel_id
         WHERE p.case_id = $1 AND pi.id = ANY($2::uuid[])
         GROUP BY pi.id`,
        [request.caseId, [value.fromIdentifierId, value.toIdentifierId]]
      );
      if (identifiers.rowCount !== 2) {
        await client.query("ROLLBACK");
        notFound(response);
        return;
      }

      if (value.sourceDocumentVersionId) {
        const document = await client.query(
          `SELECT dv.id
           FROM app.document_versions dv
           JOIN app.documents d ON d.id = dv.document_id
           WHERE dv.id = $1 AND d.case_id = $2
             AND (
               $3::uuid IS NULL OR EXISTS (
                 SELECT 1 FROM app.document_pages page
                 WHERE page.id = $3 AND page.document_version_id = dv.id
               )
             )
             AND (
               $4::uuid IS NULL OR EXISTS (
                 SELECT 1
                 FROM app.field_extractions field
                 JOIN app.extraction_runs run ON run.id = field.extraction_run_id
                 WHERE field.id = $4
                   AND run.document_version_id = dv.id
                   AND ($3::uuid IS NULL OR field.document_page_id = $3)
               )
             )`,
          [value.sourceDocumentVersionId, request.caseId,
            value.sourceDocumentPageId ?? null, value.sourceFieldExtractionId ?? null]
        );
        if (document.rowCount === 0) {
          await client.query("ROLLBACK");
          notFound(response);
          return;
        }
      }

      const created = await client.query(
        `INSERT INTO app.parcel_identifier_correlations
           (case_id, from_identifier_id, to_identifier_id, relation,
            evidence_reference, evidence_summary, source_document_version_id,
            source_document_page_id, source_field_extraction_id, created_by)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
         RETURNING id, case_id AS "caseId",
                   from_identifier_id AS "fromIdentifierId",
                   to_identifier_id AS "toIdentifierId", relation,
                   evidence_reference AS "evidenceReference",
                   evidence_summary AS "evidenceSummary",
                   source_document_version_id AS "sourceDocumentVersionId",
                   source_document_page_id AS "sourceDocumentPageId",
                   source_field_extraction_id AS "sourceFieldExtractionId",
                   status, created_at AS "createdAt"`,
        [
          request.caseId, value.fromIdentifierId, value.toIdentifierId,
          value.relation, value.evidenceReference ?? null, value.evidenceSummary,
          value.sourceDocumentVersionId ?? null,
          value.sourceDocumentPageId ?? null,
          value.sourceFieldExtractionId ?? null,
          request.auth.userId
        ]
      );
      await client.query(
        `INSERT INTO app.audit_events
           (case_id, actor_user_id, action_code, target_type, target_id, safe_metadata)
         VALUES ($1, $2, 'parcel_identifier.correlation_proposed',
                 'parcel_identifier_correlation', $3, $4::jsonb)`,
        [
          request.caseId, request.auth.userId, created.rows[0].id,
          JSON.stringify({ relation: value.relation, hasSourceDocument: Boolean(value.sourceDocumentVersionId) })
        ]
      );
      await client.query("COMMIT");
      response.status(201).json({ data: created.rows[0] });
    } catch (error) {
      if (client) await client.query("ROLLBACK").catch(() => {});
      next(error);
    } finally {
      client?.release();
    }
  });

  router.post("/:correlationId/reviews", async (request, response, next) => {
    const correlationId = uuid.safeParse(request.params.correlationId);
    const parsed = reviewSchema.safeParse(request.body);
    if (!correlationId.success) {
      notFound(response);
      return;
    }
    if (!parsed.success) {
      invalid(response, parsed.error);
      return;
    }

    let client;
    try {
      client = await pool.connect();
      await client.query("BEGIN");
      const member = await client.query(
        `SELECT cm.role FROM app.case_members cm
         JOIN app.cases c ON c.id = cm.case_id
         WHERE cm.case_id = $1 AND cm.user_id = $2 AND c.status <> 'deleted'
         FOR SHARE OF cm, c`,
        [request.caseId, request.auth.userId]
      );
      if (member.rowCount === 0) {
        await client.query("ROLLBACK");
        notFound(response);
        return;
      }
      if (!["owner", "editor", "reviewer"].includes(member.rows[0].role)) {
        await client.query("ROLLBACK");
        response.status(403).json({
          error: { code: "FORBIDDEN", message: "Your case role does not allow correlation review." }
        });
        return;
      }

      const current = await client.query(
        `SELECT corr.id, corr.status, corr.evidence_reference,
                corr.source_document_version_id
         FROM app.parcel_identifier_correlations corr
         WHERE corr.id = $1 AND corr.case_id = $2
         FOR UPDATE`,
        [correlationId.data, request.caseId]
      );
      if (current.rowCount === 0) {
        await client.query("ROLLBACK");
        notFound(response);
        return;
      }

      const value = parsed.data;
      if (value.status === "accepted" &&
          !current.rows[0].evidence_reference &&
          !current.rows[0].source_document_version_id) {
        await client.query("ROLLBACK");
        response.status(400).json({
          error: {
            code: "EVIDENCE_REQUIRED",
            message: "Add an official reference or a source document before accepting this correlation."
          }
        });
        return;
      }

      const previousStatus = current.rows[0].status;
      const updated = await client.query(
        `UPDATE app.parcel_identifier_correlations
         SET status = $1, reviewed_by = $2, reviewed_at = now()
         WHERE id = $3
         RETURNING id, status, reviewed_by AS "reviewedBy",
                   reviewed_at AS "reviewedAt"`,
        [value.status, request.auth.userId, correlationId.data]
      );
      await client.query(
        `INSERT INTO app.parcel_identifier_correlation_events
           (correlation_id, reviewer_user_id, previous_status, new_status, reason)
         VALUES ($1, $2, $3, $4, $5)`,
        [correlationId.data, request.auth.userId, previousStatus, value.status, value.reason]
      );
      await client.query(
        `INSERT INTO app.audit_events
           (case_id, actor_user_id, action_code, target_type, target_id, safe_metadata)
         VALUES ($1, $2, 'parcel_identifier.correlation_reviewed',
                 'parcel_identifier_correlation', $3, $4::jsonb)`,
        [
          request.caseId, request.auth.userId, correlationId.data,
          JSON.stringify({ previousStatus, newStatus: value.status })
        ]
      );
      await client.query("COMMIT");
      response.json({ data: updated.rows[0] });
    } catch (error) {
      if (client) await client.query("ROLLBACK").catch(() => {});
      next(error);
    } finally {
      client?.release();
    }
  });

  return router;
}
