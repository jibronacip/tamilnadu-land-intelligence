import { Router } from "express";
import { z } from "zod";

const uuid = z.string().uuid();
const reviewSchema = z.object({
  action: z.enum(["confirmed", "corrected", "rejected", "unreadable"]),
  submittedValue: z.unknown().optional(),
  reason: z.string().trim().min(1).max(1000).optional(),
  fieldKey: z.enum([
    "ocr_text", "owner_name", "survey_number", "subdivision_number",
    "extent", "document_date", "registration_number", "village",
    "taluk", "district", "patta_number", "tslr_number"
  ]).optional()
}).strict().superRefine((value, context) => {
  const hasSubmittedValue = Object.hasOwn(value, "submittedValue");
  if (value.action === "corrected" && !hasSubmittedValue) {
    context.addIssue({
      code: "custom",
      path: ["submittedValue"],
      message: "A corrected review must include the replacement value."
    });
  }
  if (value.action !== "corrected" && hasSubmittedValue) {
    context.addIssue({
      code: "custom",
      path: ["submittedValue"],
      message: "Only a corrected review accepts a replacement value."
    });
  }
  if (hasSubmittedValue) {
    let serialized;
    try {
      serialized = JSON.stringify(value.submittedValue);
    } catch {
      serialized = undefined;
    }
    if (serialized === undefined || Buffer.byteLength(serialized, "utf8") > 8192) {
      context.addIssue({
        code: "custom",
        path: ["submittedValue"],
        message: "The replacement value must be valid JSON under 8 KiB."
      });
    }
  }
});

function sendNotFound(response) {
  response.status(404).json({
    error: { code: "NOT_FOUND", message: "The requested case, document or extraction was not found." }
  });
}

function sendValidationError(response, error) {
  response.status(400).json({
    error: {
      code: "VALIDATION_ERROR",
      message: "The field review is invalid.",
      details: error.issues.map((issue) => ({
        field: issue.path.join("."),
        code: issue.code
      }))
    }
  });
}

function sendForbidden(response) {
  response.status(403).json({
    error: { code: "FORBIDDEN", message: "Your case role does not allow field review." }
  });
}

export function createExtractionRouter({ pool }) {
  const router = Router({ mergeParams: true });

  router.use((request, response, next) => {
    const caseId = uuid.safeParse(request.params.caseId);
    if (!caseId.success) {
      sendNotFound(response);
      return;
    }
    request.caseId = caseId.data;
    next();
  });

  async function findActiveMember(caseId, userId) {
    const result = await pool.query(
      `SELECT cm.role
       FROM app.case_members cm
       JOIN app.cases c ON c.id = cm.case_id
       WHERE cm.case_id = $1 AND cm.user_id = $2 AND c.status = 'active'`,
      [caseId, userId]
    );
    return result.rows[0] ?? null;
  }

  async function findAvailableVersion(caseId, documentVersionId) {
    const result = await pool.query(
      `SELECT dv.id
       FROM app.document_versions dv
       JOIN app.documents d ON d.id = dv.document_id
       WHERE dv.id = $1 AND d.case_id = $2
         AND dv.lifecycle_status = 'available'
         AND dv.malware_scan_status = 'clean'`,
      [documentVersionId, caseId]
    );
    return result.rowCount > 0;
  }

  router.get("/:documentVersionId/extractions", async (request, response, next) => {
    const documentVersionId = uuid.safeParse(request.params.documentVersionId);
    if (!documentVersionId.success) {
      sendNotFound(response);
      return;
    }
    request.documentVersionId = documentVersionId.data;
    try {
      const member = await findActiveMember(request.caseId, request.auth.userId);
      if (!member) {
        sendNotFound(response);
        return;
      }
      if (!(await findAvailableVersion(request.caseId, request.documentVersionId))) {
        sendNotFound(response);
        return;
      }

      const runs = await pool.query(
        `SELECT run.id, run.engine_name AS "engineName",
                run.engine_version AS "engineVersion",
                run.languages, run.status,
                run.started_at AS "startedAt",
                run.completed_at AS "completedAt",
                run.created_at AS "createdAt"
         FROM app.extraction_runs run
         WHERE run.document_version_id = $1
         ORDER BY run.created_at DESC, run.id`,
        [request.documentVersionId]
      );
      const pages = await pool.query(
        `SELECT id, page_number AS "pageNumber",
                source_width AS "sourceWidth",
                source_height AS "sourceHeight",
                dimension_unit AS "dimensionUnit",
                intrinsic_rotation AS "intrinsicRotation",
                processing_status AS "processingStatus",
                (thumbnail_storage_key IS NOT NULL) AS "hasThumbnail"
         FROM app.document_pages
         WHERE document_version_id = $1
         ORDER BY page_number`,
        [request.documentVersionId]
      );
      const fields = await pool.query(
        `SELECT field.id, field.extraction_run_id AS "extractionRunId",
                field.document_page_id AS "documentPageId",
                page.page_number AS "pageNumber",
                page.source_width AS "sourceWidth",
                page.source_height AS "sourceHeight",
                page.dimension_unit AS "dimensionUnit",
                field.field_key AS "fieldKey", field.raw_text AS "rawText",
                field.parsed_value AS "parsedValue",
                field.normalized_value AS "normalizedValue",
                field.language_code AS "languageCode",
                field.confidence, field.bbox_left AS "bboxLeft",
                field.bbox_top AS "bboxTop", field.bbox_width AS "bboxWidth",
                field.bbox_height AS "bboxHeight",
                field.coordinate_frame_version AS "coordinateFrameVersion",
                run.engine_name AS "engineName",
                run.engine_version AS "engineVersion",
                COALESCE((
                  SELECT json_agg(json_build_object(
                    'id', review.id,
                    'action', review.action,
                    'previousValue', review.previous_value,
                    'submittedValue', review.submitted_value,
                    'reason', review.reason,
                    'fieldKey', review.field_key,
                    'reviewerUserId', review.reviewer_user_id,
                    'createdAt', review.created_at
                  ) ORDER BY review.created_at, review.id)
                  FROM app.field_review_events review
                  WHERE review.field_extraction_id = field.id
                ), '[]'::json) AS "reviewEvents"
         FROM app.field_extractions field
         JOIN app.extraction_runs run ON run.id = field.extraction_run_id
         JOIN app.document_pages page ON page.id = field.document_page_id
         WHERE run.document_version_id = $1
           AND page.document_version_id = $1
         ORDER BY page.page_number, field.field_key, field.created_at, field.id`,
        [request.documentVersionId]
      );
      response.json({ data: { runs: runs.rows, pages: pages.rows, fields: fields.rows } });
    } catch (error) {
      next(error);
    }
  });

  router.post("/:documentVersionId/extractions/:extractionRunId/fields/:fieldExtractionId/reviews", async (request, response, next) => {
    const documentVersionId = uuid.safeParse(request.params.documentVersionId);
    const extractionRunId = uuid.safeParse(request.params.extractionRunId);
    const fieldExtractionId = uuid.safeParse(request.params.fieldExtractionId);
    const parsed = reviewSchema.safeParse(request.body);
    if (!documentVersionId.success || !extractionRunId.success || !fieldExtractionId.success) {
      sendNotFound(response);
      return;
    }
    request.documentVersionId = documentVersionId.data;
    if (!parsed.success) {
      sendValidationError(response, parsed.error);
      return;
    }

    let client;
    try {
      client = await pool.connect();
      await client.query("BEGIN");
      const member = await client.query(
        `SELECT cm.role
         FROM app.case_members cm
         JOIN app.cases c ON c.id = cm.case_id
         WHERE cm.case_id = $1 AND cm.user_id = $2 AND c.status = 'active'
         FOR SHARE OF cm, c`,
        [request.caseId, request.auth.userId]
      );
      if (!member.rowCount) {
        await client.query("ROLLBACK");
        sendNotFound(response);
        return;
      }
      if (!["owner", "editor", "reviewer"].includes(member.rows[0].role)) {
        await client.query("ROLLBACK");
        sendForbidden(response);
        return;
      }

      const source = await client.query(
        `SELECT field.id, field.field_key AS "fieldKey",
                field.raw_text AS "rawText", field.parsed_value AS "parsedValue"
         FROM app.field_extractions field
         JOIN app.extraction_runs run ON run.id = field.extraction_run_id
         JOIN app.document_pages page ON page.id = field.document_page_id
         JOIN app.document_versions version ON version.id = run.document_version_id
         JOIN app.documents document ON document.id = version.document_id
         WHERE document.case_id = $1
           AND version.id = $2
           AND version.lifecycle_status = 'available'
           AND version.malware_scan_status = 'clean'
           AND run.id = $3
           AND field.id = $4
           AND page.document_version_id = version.id
         FOR SHARE OF field, run, version`,
        [request.caseId, request.documentVersionId, extractionRunId.data, fieldExtractionId.data]
      );
      if (!source.rowCount) {
        await client.query("ROLLBACK");
        sendNotFound(response);
        return;
      }

      const value = parsed.data;
      const submittedValue = Object.hasOwn(value, "submittedValue")
        ? JSON.stringify(value.submittedValue)
        : null;
      const created = await client.query(
        `INSERT INTO app.field_review_events
           (field_extraction_id, reviewer_user_id, action,
            previous_value, submitted_value, reason, field_key)
         VALUES ($1, $2, $3, COALESCE($4::jsonb, to_jsonb($5::text)), $6::jsonb, $7, $8)
         RETURNING id, field_extraction_id AS "fieldExtractionId",
                   action, previous_value AS "previousValue",
                   submitted_value AS "submittedValue", reason, field_key AS "fieldKey",
                   reviewer_user_id AS "reviewerUserId",
                   created_at AS "createdAt"`,
        [fieldExtractionId.data, request.auth.userId, value.action,
          source.rows[0].parsedValue == null ? null : JSON.stringify(source.rows[0].parsedValue),
          source.rows[0].rawText, submittedValue, value.reason ?? null,
          value.fieldKey ?? "ocr_text"]
      );
      await client.query(
        `INSERT INTO app.audit_events
           (case_id, actor_user_id, action_code, target_type, target_id, safe_metadata)
         VALUES ($1, $2, 'document.field_reviewed',
                 'field_extraction', $3, $4::jsonb)`,
        [request.caseId, request.auth.userId, fieldExtractionId.data,
          JSON.stringify({ action: value.action, fieldKey: value.fieldKey ?? source.rows[0].fieldKey })]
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

  return router;
}
