import { Router } from "express";
import { z } from "zod";
import { buildNathamInvestigation } from "../domain/natham-investigation.js";

const uuid = z.string().uuid();
const identifierSchema = z.object({
  source: z.enum([
    "natham_a_register", "natham_chitta", "natham_patta", "deed",
    "fmb", "tslr", "other"
  ]),
  system: z.enum([
    "natham_survey", "old_survey", "new_survey", "subdivision",
    "ward", "block", "town_survey", "patta_number", "document_number", "other"
  ]),
  rawValue: z.string().min(1).max(160).refine((value) => value.trim().length > 0)
}).strict();

const classificationEntrySchema = z.object({
  rawText: z.string().min(1).max(160).refine((value) => value.trim().length > 0),
  documentType: z.enum([
    "natham_a_register", "natham_chitta", "natham_adangal", "natham_patta",
    "settlement_register", "fmb_or_sketch", "town_survey_record", "deed", "other"
  ]),
  recordYear: z.number().int().min(1800).max(2100).optional(),
  columnOrRemark: z.string().max(160).optional(),
  sourcePage: z.number().int().min(1).max(10000).optional(),
  sourceState: z.enum(["original", "updated", "digitised", "transcribed", "unknown"]).default("unknown"),
  issuingOffice: z.string().trim().min(1).max(160).optional(),
  sourceReference: z.string().trim().min(1).max(500).optional()
}).strict();

const sourceFieldIdsSchema = z.array(uuid).max(50).default([]).superRefine((ids, context) => {
  if (new Set(ids).size !== ids.length) {
    context.addIssue({
      code: "custom",
      message: "Source field identifiers must be unique."
    });
  }
});

const triageSchema = z.object({
  sourceFieldIds: sourceFieldIdsSchema,
  district: z.string().trim().min(1).max(100).optional(),
  taluk: z.string().trim().min(1).max(100).optional(),
  village: z.string().trim().min(1).max(120).optional(),
  localityType: z.enum(["village", "town", "municipality", "corporation", "chennai_city", "unknown"]).default("unknown"),
  classificationEntries: z.array(classificationEntrySchema).max(20).default([]),
  identifiers: z.array(identifierSchema).max(50).default([]),
  recordsAvailable: z.array(z.enum([
    "natham_a_register", "natham_chitta", "natham_adangal", "natham_patta",
    "settlement_or_assignment_order", "fmb_or_sketch", "town_survey_record",
    "registered_deed", "encumbrance_certificate", "tax_receipt",
    "court_order", "official_correlation_statement", "go221_copy", "go105_amendment_copy", "other"
  ])).max(20).default([]),
  issue: z.enum([
    "record_access", "missing_holder", "classification", "patta_transfer",
    "survey_boundary", "identifier_mismatch", "public_use",
    "competing_claim", "unknown"
  ]).default("unknown"),
  onlineRecordResult: z.enum(["not_checked", "found", "no_result", "service_not_supported"]).default("not_checked"),
  onlineSearch: z.object({
    serviceName: z.string().trim().min(1).max(160),
    searchedAt: z.string().datetime({ offset: true }),
    identifiersUsed: z.array(z.string().min(1).max(160)).min(1).max(10)
  }).strict().optional(),
  aRegisterHolder: z.enum(["present", "missing", "unknown"]).default("unknown"),
  chittaHolder: z.enum(["present", "missing", "unknown"]).default("unknown"),
  pattaPresent: z.boolean().default(false),
  taxReceiptOnly: z.boolean().default(false),
  publicUseReference: z.boolean().default(false),
  governmentClassificationClaim: z.boolean().default(false),
  conditionalOrderPresent: z.boolean().default(false),
  officialCorrelationPresent: z.boolean().default(false),
  go221Cited: z.boolean().default(false),
  officialGoCopyPresent: z.boolean().default(false),
  go105AmendmentCited: z.boolean().default(false),
  officialGo105CopyPresent: z.boolean().default(false),
  chennaiAreaApplicability: z.enum([
    "outside_chennai", "old_chennai_district_exempt_area",
    "post_2018_added_chennai_area", "unknown"
  ]).default("unknown"),
  competingClaim: z.boolean().default(false),
  courtCasePresent: z.boolean().default(false),
  stayPresent: z.boolean().default(false)
}).strict();

const createInvestigationSchema = z.object({
  title: z.string().trim().min(1).max(160).optional(),
  input: triageSchema
}).strict();

const updateInvestigationSchema = z.object({
  expectedVersion: z.number().int().min(1).max(1_000_000),
  title: z.string().trim().min(1).max(160).optional(),
  input: triageSchema
}).strict();

function sendNotFound(response) {
  response.status(404).json({
    error: { code: "NOT_FOUND", message: "The requested case or investigation was not found." }
  });
}

function sendForbidden(response) {
  response.status(403).json({
    error: { code: "FORBIDDEN", message: "Your case role does not allow this investigation action." }
  });
}

function sendValidationError(response, error, message = "The Natham investigation details are invalid.") {
  response.status(400).json({
    error: {
      code: "VALIDATION_ERROR",
      message,
      details: error.issues.map((issue) => ({
        field: issue.path.join("."),
        code: issue.code
      }))
    }
  });
}

function sendVersionConflict(response, currentVersion) {
  response.status(409).json({
    error: {
      code: "VERSION_CONFLICT",
      message: "The investigation changed since it was loaded. Reload it before saving.",
      currentVersion
    }
  });
}

function sendSourceFieldsUnavailable(response) {
  response.status(422).json({
    error: {
      code: "SOURCE_FIELD_REVIEW_REQUIRED",
      message: "Only the latest confirmed or corrected fields from available, clean documents can be linked."
    }
  });
}

async function findReviewedSourceFields(queryable, caseId, fieldIds) {
  if (fieldIds.length === 0) return [];
  const result = await queryable.query(
    `SELECT field.id AS "fieldExtractionId",
            review.id AS "reviewEventId",
            document.id AS "documentId",
            version.id AS "documentVersionId",
            document.original_filename AS "documentName",
            page.page_number AS "pageNumber",
            field.field_key AS "fieldKey",
            field.raw_text AS "rawText",
            field.parsed_value AS "parsedValue",
            field.normalized_value AS "normalizedValue",
            field.confidence,
            review.action AS "reviewAction",
            CASE WHEN review.action = 'corrected'
              THEN review.submitted_value
              ELSE COALESCE(field.normalized_value, field.parsed_value, to_jsonb(field.raw_text))
            END AS "reviewedValue",
            review.created_at AS "reviewedAt",
            run.engine_name AS "engineName",
            run.engine_version AS "engineVersion"
     FROM app.field_extractions field
     JOIN app.extraction_runs run ON run.id = field.extraction_run_id
     JOIN app.document_pages page ON page.id = field.document_page_id
     JOIN app.document_versions version ON version.id = run.document_version_id
     JOIN app.documents document ON document.id = version.document_id
     JOIN LATERAL (
       SELECT event.id, event.action, event.submitted_value, event.created_at
       FROM app.field_review_events event
       WHERE event.field_extraction_id = field.id
       ORDER BY event.created_at DESC, event.id DESC
       LIMIT 1
     ) review ON true
     WHERE field.id = ANY($2::uuid[])
       AND document.case_id = $1
       AND page.document_version_id = version.id
       AND version.lifecycle_status = 'available'
       AND version.malware_scan_status = 'clean'
       AND run.status IN ('succeeded', 'partial')
       AND review.action IN ('confirmed', 'corrected')
     ORDER BY field.id`,
    [caseId, fieldIds]
  );
  return result.rows;
}

async function insertSourceFieldLinks(queryable, investigationId, revision, sourceFields) {
  for (const source of sourceFields) {
    await queryable.query(
      `INSERT INTO app.natham_investigation_field_sources
         (investigation_id, revision, field_extraction_id, review_event_id)
       VALUES ($1, $2, $3, $4)`,
      [investigationId, revision, source.fieldExtractionId, source.reviewEventId]
    );
  }
}

async function listInvestigationSourceFields(queryable, investigationId, revision) {
  const result = await queryable.query(
    `SELECT field.id AS "fieldExtractionId",
            review.id AS "reviewEventId",
            document.id AS "documentId",
            version.id AS "documentVersionId",
            document.original_filename AS "documentName",
            page.page_number AS "pageNumber",
            field.field_key AS "fieldKey",
            field.raw_text AS "rawText",
            field.parsed_value AS "parsedValue",
            field.normalized_value AS "normalizedValue",
            field.confidence,
            review.action AS "reviewAction",
            CASE WHEN review.action = 'corrected'
              THEN review.submitted_value
              ELSE COALESCE(field.normalized_value, field.parsed_value, to_jsonb(field.raw_text))
            END AS "reviewedValue",
            review.created_at AS "reviewedAt",
            run.engine_name AS "engineName",
            run.engine_version AS "engineVersion"
     FROM app.natham_investigation_field_sources source
     JOIN app.field_extractions field ON field.id = source.field_extraction_id
     JOIN app.field_review_events review
       ON review.id = source.review_event_id
      AND review.field_extraction_id = field.id
     JOIN app.extraction_runs run ON run.id = field.extraction_run_id
     JOIN app.document_pages page ON page.id = field.document_page_id
     JOIN app.document_versions version ON version.id = run.document_version_id
     JOIN app.documents document ON document.id = version.document_id
     WHERE source.investigation_id = $1
       AND source.revision = $2
       AND version.lifecycle_status = 'available'
       AND version.malware_scan_status = 'clean'
     ORDER BY page.page_number, field.field_key, field.id`,
    [investigationId, revision]
  );
  return result.rows;
}

async function findActiveMember(pool, caseId, userId) {
  const result = await pool.query(
    `SELECT cm.role
     FROM app.case_members cm
     JOIN app.cases c ON c.id = cm.case_id
     WHERE cm.case_id = $1 AND cm.user_id = $2 AND c.status = 'active'`,
    [caseId, userId]
  );
  return result.rows[0] ?? null;
}

export function createNathamInvestigationRouter({ pool }) {
  const router = Router({ mergeParams: true });

  router.use((request, response, next) => {
    const parsed = uuid.safeParse(request.params.caseId);
    if (!parsed.success) {
      sendNotFound(response);
      return;
    }
    request.caseId = parsed.data;
    next();
  });

  router.get("/", async (request, response, next) => {
    try {
      const member = await findActiveMember(pool, request.caseId, request.auth.userId);
      if (!member) {
        sendNotFound(response);
        return;
      }
      const result = await pool.query(
        `SELECT id, title, issue_code AS "issue", status, revision,
                created_at AS "createdAt", updated_at AS "updatedAt"
         FROM app.natham_investigations
         WHERE case_id = $1
         ORDER BY updated_at DESC, id`,
        [request.caseId]
      );
      response.json({ data: result.rows });
    } catch (error) {
      next(error);
    }
  });

  router.post("/", async (request, response, next) => {
    const parsed = createInvestigationSchema.safeParse(request.body);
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
      if (!["owner", "editor"].includes(member.rows[0].role)) {
        await client.query("ROLLBACK");
        sendForbidden(response);
        return;
      }

      const input = parsed.data.input;
      const sourceFields = await findReviewedSourceFields(
        client,
        request.caseId,
        input.sourceFieldIds
      );
      if (sourceFields.length !== input.sourceFieldIds.length) {
        await client.query("ROLLBACK");
        sendSourceFieldsUnavailable(response);
        return;
      }
      const result = buildNathamInvestigation(input);
      const title = parsed.data.title ?? "Natham investigation";
      const inputJson = JSON.stringify(input);
      const resultJson = JSON.stringify(result);
      const created = await client.query(
        `INSERT INTO app.natham_investigations
           (case_id, created_by, title, issue_code, status,
            input_snapshot, result_snapshot)
         VALUES ($1, $2, $3, $4, $5, $6::jsonb, $7::jsonb)
         RETURNING id, title, issue_code AS "issue", status, revision,
                   input_snapshot AS input, result_snapshot AS result,
                   created_at AS "createdAt", updated_at AS "updatedAt"`,
        [request.caseId, request.auth.userId, title, input.issue, result.status, inputJson, resultJson]
      );
      const investigation = created.rows[0];
      await client.query(
        `INSERT INTO app.natham_investigation_revisions
           (investigation_id, revision, actor_user_id, input_snapshot, result_snapshot)
         VALUES ($1, $2, $3, $4::jsonb, $5::jsonb)`,
        [investigation.id, investigation.revision, request.auth.userId, inputJson, resultJson]
      );
      await insertSourceFieldLinks(
        client,
        investigation.id,
        investigation.revision,
        sourceFields
      );
      await client.query(
        `INSERT INTO app.audit_events
           (case_id, actor_user_id, action_code, target_type, target_id, safe_metadata)
         VALUES ($1, $2, 'natham.investigation_created',
                 'natham_investigation', $3, $4::jsonb)`,
        [request.caseId, request.auth.userId, investigation.id,
          JSON.stringify({
            issue: input.issue,
            status: result.status,
            revision: investigation.revision,
            sourceFieldCount: sourceFields.length
          })]
      );
      await client.query("COMMIT");
      response.status(201).json({ data: investigation });
    } catch (error) {
      if (client) await client.query("ROLLBACK").catch(() => {});
      next(error);
    } finally {
      client?.release();
    }
  });

  router.get("/:investigationId", async (request, response, next) => {
    const parsedId = uuid.safeParse(request.params.investigationId);
    if (!parsedId.success) {
      sendNotFound(response);
      return;
    }
    try {
      const member = await findActiveMember(pool, request.caseId, request.auth.userId);
      if (!member) {
        sendNotFound(response);
        return;
      }
      const selected = await pool.query(
        `SELECT id, title, issue_code AS "issue", status, revision,
                input_snapshot AS input, result_snapshot AS result,
                created_at AS "createdAt", updated_at AS "updatedAt"
         FROM app.natham_investigations
         WHERE id = $1 AND case_id = $2`,
        [parsedId.data, request.caseId]
      );
      if (!selected.rowCount) {
        sendNotFound(response);
        return;
      }
      const history = await pool.query(
        `SELECT revision, created_at AS "createdAt"
         FROM app.natham_investigation_revisions
         WHERE investigation_id = $1
         ORDER BY revision DESC`,
        [parsedId.data]
      );
      const sourceFields = await listInvestigationSourceFields(
        pool,
        parsedId.data,
        selected.rows[0].revision
      );
      response.json({
        data: {
          ...selected.rows[0],
          history: history.rows,
          sourceFields
        }
      });
    } catch (error) {
      next(error);
    }
  });

  router.patch("/:investigationId", async (request, response, next) => {
    const parsedId = uuid.safeParse(request.params.investigationId);
    const parsed = updateInvestigationSchema.safeParse(request.body);
    if (!parsedId.success) {
      sendNotFound(response);
      return;
    }
    if (!parsed.success) {
      sendValidationError(response, parsed.error, "The Natham investigation update is invalid.");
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
         FOR UPDATE OF cm, c`,
        [request.caseId, request.auth.userId]
      );
      if (!member.rowCount) {
        await client.query("ROLLBACK");
        sendNotFound(response);
        return;
      }
      if (!["owner", "editor"].includes(member.rows[0].role)) {
        await client.query("ROLLBACK");
        sendForbidden(response);
        return;
      }

      const existing = await client.query(
        `SELECT id, title, revision
         FROM app.natham_investigations
         WHERE id = $1 AND case_id = $2
         FOR UPDATE`,
        [parsedId.data, request.caseId]
      );
      if (!existing.rowCount) {
        await client.query("ROLLBACK");
        sendNotFound(response);
        return;
      }
      if (existing.rows[0].revision !== parsed.data.expectedVersion) {
        await client.query("ROLLBACK");
        sendVersionConflict(response, existing.rows[0].revision);
        return;
      }

      const input = parsed.data.input;
      const sourceFields = await findReviewedSourceFields(
        client,
        request.caseId,
        input.sourceFieldIds
      );
      if (sourceFields.length !== input.sourceFieldIds.length) {
        await client.query("ROLLBACK");
        sendSourceFieldsUnavailable(response);
        return;
      }
      const result = buildNathamInvestigation(input);
      const inputJson = JSON.stringify(input);
      const resultJson = JSON.stringify(result);
      const nextRevision = parsed.data.expectedVersion + 1;
      const updated = await client.query(
        `UPDATE app.natham_investigations
         SET title = $4, issue_code = $5, status = $6,
             input_snapshot = $7::jsonb, result_snapshot = $8::jsonb,
             revision = $3 + 1, updated_at = now()
         WHERE id = $1 AND case_id = $2 AND revision = $3
         RETURNING id, title, issue_code AS "issue", status, revision,
                   input_snapshot AS input, result_snapshot AS result,
                   created_at AS "createdAt", updated_at AS "updatedAt"`,
        [parsedId.data, request.caseId, parsed.data.expectedVersion,
          parsed.data.title ?? existing.rows[0].title, input.issue, result.status, inputJson, resultJson]
      );
      if (!updated.rowCount) {
        await client.query("ROLLBACK");
        sendVersionConflict(response, existing.rows[0].revision);
        return;
      }
      await client.query(
        `INSERT INTO app.natham_investigation_revisions
           (investigation_id, revision, actor_user_id, input_snapshot, result_snapshot)
         VALUES ($1, $2, $3, $4::jsonb, $5::jsonb)`,
        [parsedId.data, nextRevision, request.auth.userId, inputJson, resultJson]
      );
      await insertSourceFieldLinks(
        client,
        parsedId.data,
        nextRevision,
        sourceFields
      );
      await client.query(
        `INSERT INTO app.audit_events
           (case_id, actor_user_id, action_code, target_type, target_id, safe_metadata)
         VALUES ($1, $2, 'natham.investigation_updated',
                 'natham_investigation', $3, $4::jsonb)`,
        [request.caseId, request.auth.userId, parsedId.data,
          JSON.stringify({
            issue: input.issue,
            status: result.status,
            revision: nextRevision,
            sourceFieldCount: sourceFields.length
          })]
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

  router.post("/triage", async (request, response, next) => {
    const parsed = triageSchema.safeParse(request.body);
    if (!parsed.success) {
      sendValidationError(response, parsed.error);
      return;
    }

    try {
      const member = await findActiveMember(pool, request.caseId, request.auth.userId);
      if (!member) {
        sendNotFound(response);
        return;
      }
      const sourceFields = await findReviewedSourceFields(
        pool,
        request.caseId,
        parsed.data.sourceFieldIds
      );
      if (sourceFields.length !== parsed.data.sourceFieldIds.length) {
        sendSourceFieldsUnavailable(response);
        return;
      }
      response.json({
        data: {
          ...buildNathamInvestigation(parsed.data),
          sourceFields
        }
      });
    } catch (error) {
      next(error);
    }
  });

  return router;
}