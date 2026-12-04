import { Router } from "express";
import { z } from "zod";

const uuidSchema = z.string().uuid();
const identifierSystems = [
  "survey_number",
  "subdivision",
  "old_survey_number",
  "tslr_number",
  "ward_block_town_survey",
  "patta_number",
  "registration_document_number",
  "other"
];

const optionalRaw = (max) => z.string()
  .max(max)
  .refine((value) => value.trim().length > 0, "Value must not be blank")
  .optional();

const dateSchema = z.string()
  .regex(/^(?!0000)\d{4}-\d{2}-\d{2}$/)
  .refine((value) => {
    const date = new Date(`${value}T00:00:00.000Z`);
    return !Number.isNaN(date.valueOf()) && date.toISOString().slice(0, 10) === value;
  });

const identifierSchema = z.object({
  system: z.enum(identifierSystems),
  rawValue: z.string().max(120).refine((value) => value.trim().length > 0),
  normalizedValue: z.string().max(120).nullable().optional(),
  validFrom: dateSchema.nullable().optional(),
  validTo: dateSchema.nullable().optional()
}).strict().superRefine((value, context) => {
  if (value.validFrom && value.validTo && value.validTo < value.validFrom) {
    context.addIssue({
      code: "custom",
      path: ["validTo"],
      message: "validTo must not be earlier than validFrom"
    });
  }
});

const identifierReviewSchema = z.object({
  action: z.enum(["confirmed", "corrected", "rejected", "unreadable"]),
  submittedValue: z.string().max(120).optional(),
  reason: z.string().trim().max(1000).optional(),
  sourceDocumentVersionId: uuidSchema.optional(),
  sourceDocumentPageId: uuidSchema.optional(),
  sourceFieldExtractionId: uuidSchema.optional()
}).strict().superRefine((value, context) => {
  if (value.action === "corrected" && !value.submittedValue?.trim()) {
    context.addIssue({ code: "custom", path: ["submittedValue"], message: "A corrected value is required" });
  }
  if ((value.sourceDocumentPageId || value.sourceFieldExtractionId) && !value.sourceDocumentVersionId) {
    context.addIssue({
      code: "custom",
      path: ["sourceDocumentVersionId"],
      message: "A source document version is required for page or field provenance"
    });
  }
});

const createParcelSchema = z.object({
  localityType: z.enum(["rural", "urban", "unknown"]).optional(),
  district: optionalRaw(120),
  taluk: optionalRaw(120),
  revenueVillage: optionalRaw(160),
  town: optionalRaw(160),
  ward: optionalRaw(80),
  block: optionalRaw(80),
  description: z.string().max(2_000).optional(),
  identifiers: z.array(identifierSchema).max(30).optional()
}).strict().superRefine((value, context) => {
  const seen = new Set();
  for (const [index, identifier] of (value.identifiers ?? []).entries()) {
    const key = JSON.stringify([identifier.system, identifier.rawValue]);
    if (seen.has(key)) {
      context.addIssue({
        code: "custom",
        path: ["identifiers", index],
        message: "Duplicate identifier in this parcel submission"
      });
    }
    seen.add(key);
  }
});

function validationError(response, error) {
  response.status(400).json({
    error: {
      code: "VALIDATION_ERROR",
      message: "The parcel details are invalid.",
      details: error.issues.map((issue) => ({
        field: issue.path.join("."),
        code: issue.code
      }))
    }
  });
}

function notFound(response) {
  response.status(404).json({
    error: { code: "NOT_FOUND", message: "The requested case or parcel was not found." }
  });
}

export function createParcelRouter({ pool }) {
  const router = Router({ mergeParams: true });

  router.use((request, response, next) => {
    const parsed = uuidSchema.safeParse(request.params.caseId);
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
        `SELECT p.id, p.case_id AS "caseId",
                p.locality_type AS "localityType",
                p.district_raw AS district, p.taluk_raw AS taluk,
                p.revenue_village_raw AS "revenueVillage",
                p.town_raw AS town, p.ward_raw AS ward, p.block_raw AS block,
                p.user_description AS description, p.created_at AS "createdAt",
                COALESCE(
                  json_agg(
                    json_build_object(
                      'id', pi.id,
                      'system', pi.identifier_system,
                      'rawValue', pi.raw_value,
                      'normalizedValue', pi.normalized_value,
                      'validFrom', pi.valid_from,
                      'validTo', pi.valid_to,
                      'reviewEvents', (
                        SELECT COALESCE(
                          json_agg(
                            json_build_object(
                              'id', review.id,
                              'action', review.action,
                              'submittedValue', review.submitted_value,
                              'reason', review.reason,
                              'reviewerUserId', review.reviewer_user_id,
                              'sourceDocumentVersionId', review.source_document_version_id,
                              'sourceDocumentPageId', review.source_document_page_id,
                              'sourceFieldExtractionId', review.source_field_extraction_id,
                              'createdAt', review.created_at
                            ) ORDER BY review.created_at, review.id
                          ),
                          '[]'::json
                        )
                        FROM app.parcel_identifier_review_events review
                        WHERE review.parcel_identifier_id = pi.id
                      )
                    ) ORDER BY pi.recorded_at, pi.id
                  ) FILTER (WHERE pi.id IS NOT NULL),
                  '[]'::json
                ) AS identifiers
         FROM app.parcels p
         JOIN app.case_members cm ON cm.case_id = p.case_id
         JOIN app.cases c ON c.id = p.case_id
         LEFT JOIN app.parcel_identifiers pi ON pi.parcel_id = p.id
         WHERE p.case_id = $1 AND cm.user_id = $2 AND c.status <> 'deleted'
         GROUP BY p.id
         ORDER BY p.created_at DESC, p.id`,
        [request.caseId, request.auth.userId]
      );
      response.json({ data: result.rows });
    } catch (error) {
      next(error);
    }
  });

  router.post("/", async (request, response, next) => {
    const parsed = createParcelSchema.safeParse(request.body);
    if (!parsed.success) {
      validationError(response, parsed.error);
      return;
    }

    let client;
    try {
      client = await pool.connect();
      await client.query("BEGIN");
      const membership = await client.query(
        `SELECT cm.role
         FROM app.case_members cm
         JOIN app.cases c ON c.id = cm.case_id
         WHERE cm.case_id = $1 AND cm.user_id = $2
           AND c.status <> 'deleted'
         FOR SHARE OF cm, c`,
        [request.caseId, request.auth.userId]
      );

      if (membership.rowCount === 0) {
        await client.query("ROLLBACK");
        notFound(response);
        return;
      }
      if (!["owner", "editor"].includes(membership.rows[0].role)) {
        await client.query("ROLLBACK");
        response.status(403).json({
          error: { code: "FORBIDDEN", message: "Your case role does not allow parcel changes." }
        });
        return;
      }

      const value = parsed.data;
      const created = await client.query(
        `INSERT INTO app.parcels
           (case_id, locality_type, district_raw, taluk_raw,
            revenue_village_raw, town_raw, ward_raw, block_raw, user_description)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
         RETURNING id, case_id AS "caseId", locality_type AS "localityType",
                   district_raw AS district, taluk_raw AS taluk,
                   revenue_village_raw AS "revenueVillage",
                   town_raw AS town, ward_raw AS ward, block_raw AS block,
                   user_description AS description, created_at AS "createdAt"`,
        [
          request.caseId,
          value.localityType ?? "unknown",
          value.district ?? null,
          value.taluk ?? null,
          value.revenueVillage ?? null,
          value.town ?? null,
          value.ward ?? null,
          value.block ?? null,
          value.description ?? null
        ]
      );
      const parcel = created.rows[0];

      const createdIdentifiers = [];
      for (const identifier of value.identifiers ?? []) {
        const inserted = await client.query(
          `INSERT INTO app.parcel_identifiers
             (parcel_id, identifier_system, raw_value, normalized_value, valid_from, valid_to)
           VALUES ($1, $2, $3, $4, $5, $6)
           RETURNING id, identifier_system AS "system", raw_value AS "rawValue",
                     normalized_value AS "normalizedValue", valid_from AS "validFrom",
                     valid_to AS "validTo"`,
          [
            parcel.id,
            identifier.system,
            identifier.rawValue,
            identifier.normalizedValue ?? null,
            identifier.validFrom ?? null,
            identifier.validTo ?? null
          ]
        );
        createdIdentifiers.push(inserted.rows[0]);
      }

      await client.query(
        `INSERT INTO app.audit_events
           (case_id, actor_user_id, action_code, target_type, target_id, safe_metadata)
         VALUES ($1, $2, 'parcel.created', 'parcel', $3, $4::jsonb)`,
        [
          request.caseId,
          request.auth.userId,
          parcel.id,
          JSON.stringify({
            localityType: parcel.localityType,
            identifierCount: (value.identifiers ?? []).length
          })
        ]
      );
      await client.query("COMMIT");

      response.status(201).json({
        data: {
          ...parcel,
          identifiers: createdIdentifiers
        }
      });
    } catch (error) {
      if (client) await client.query("ROLLBACK").catch(() => {});
      next(error);
    } finally {
      client?.release();
    }
  });

  router.post("/:parcelId/identifiers", async (request, response, next) => {
    const parcelId = uuidSchema.safeParse(request.params.parcelId);
    const parsed = identifierSchema.safeParse(request.body);
    if (!parcelId.success) {
      notFound(response);
      return;
    }
    if (!parsed.success) {
      validationError(response, parsed.error);
      return;
    }

    let client;
    try {
      client = await pool.connect();
      await client.query("BEGIN");
      const access = await client.query(
        `SELECT cm.role
         FROM app.case_members cm
         JOIN app.cases c ON c.id = cm.case_id
         JOIN app.parcels p ON p.case_id = c.id
         WHERE cm.case_id = $1 AND cm.user_id = $2
           AND p.id = $3 AND c.status <> 'deleted'
         FOR SHARE OF cm, c, p`,
        [request.caseId, request.auth.userId, parcelId.data]
      );
      if (access.rowCount === 0) {
        await client.query("ROLLBACK");
        notFound(response);
        return;
      }
      if (!["owner", "editor"].includes(access.rows[0].role)) {
        await client.query("ROLLBACK");
        response.status(403).json({
          error: { code: "FORBIDDEN", message: "Your case role does not allow identifier changes." }
        });
        return;
      }

      const value = parsed.data;
      const inserted = await client.query(
        `INSERT INTO app.parcel_identifiers
           (parcel_id, identifier_system, raw_value, normalized_value, valid_from, valid_to)
         VALUES ($1, $2, $3, $4, $5, $6)
         RETURNING id, identifier_system AS "system", raw_value AS "rawValue",
                   normalized_value AS "normalizedValue", valid_from AS "validFrom",
                   valid_to AS "validTo"`,
        [
          parcelId.data, value.system, value.rawValue, value.normalizedValue ?? null,
          value.validFrom ?? null, value.validTo ?? null
        ]
      );
      await client.query(
        `INSERT INTO app.audit_events
           (case_id, actor_user_id, action_code, target_type, target_id, safe_metadata)
         VALUES ($1, $2, 'parcel_identifier.added', 'parcel_identifier', $3, $4::jsonb)`,
        [
          request.caseId, request.auth.userId, inserted.rows[0].id,
          JSON.stringify({ system: value.system })
        ]
      );
      await client.query("COMMIT");
      response.status(201).json({ data: inserted.rows[0] });
    } catch (error) {
      if (client) await client.query("ROLLBACK").catch(() => {});
      next(error);
    } finally {
      client?.release();
    }
  });

  router.post("/:parcelId/identifiers/:identifierId/reviews", async (request, response, next) => {
    const parcelId = uuidSchema.safeParse(request.params.parcelId);
    const identifierId = uuidSchema.safeParse(request.params.identifierId);
    const parsed = identifierReviewSchema.safeParse(request.body);
    if (!parcelId.success || !identifierId.success) {
      notFound(response);
      return;
    }
    if (!parsed.success) {
      validationError(response, parsed.error);
      return;
    }

    let client;
    try {
      client = await pool.connect();
      await client.query("BEGIN");
      const access = await client.query(
        `SELECT cm.role, pi.id
         FROM app.case_members cm
         JOIN app.cases c ON c.id = cm.case_id
         JOIN app.parcels p ON p.case_id = c.id
         JOIN app.parcel_identifiers pi ON pi.parcel_id = p.id
         WHERE cm.case_id = $1 AND cm.user_id = $2
           AND p.id = $3 AND pi.id = $4 AND c.status <> 'deleted'
         FOR SHARE OF cm, c, p, pi`,
        [request.caseId, request.auth.userId, parcelId.data, identifierId.data]
      );
      if (access.rowCount === 0) {
        await client.query("ROLLBACK");
        notFound(response);
        return;
      }
      if (!["owner", "editor", "reviewer"].includes(access.rows[0].role)) {
        await client.query("ROLLBACK");
        response.status(403).json({
          error: { code: "FORBIDDEN", message: "Your case role does not allow identifier review." }
        });
        return;
      }

      const value = parsed.data;
      if (value.sourceDocumentVersionId) {
        const source = await client.query(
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
          [
            value.sourceDocumentVersionId, request.caseId,
            value.sourceDocumentPageId ?? null, value.sourceFieldExtractionId ?? null
          ]
        );
        if (source.rowCount === 0) {
          await client.query("ROLLBACK");
          notFound(response);
          return;
        }
      }

      const event = await client.query(
        `INSERT INTO app.parcel_identifier_review_events
           (parcel_identifier_id, reviewer_user_id, action, submitted_value, reason,
            source_document_version_id, source_document_page_id, source_field_extraction_id)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
         RETURNING id, parcel_identifier_id AS "identifierId",
                   action, submitted_value AS "submittedValue",
                   reason,
                   source_document_version_id AS "sourceDocumentVersionId",
                   source_document_page_id AS "sourceDocumentPageId",
                   source_field_extraction_id AS "sourceFieldExtractionId",
                   created_at AS "createdAt"`,
        [
          identifierId.data, request.auth.userId, value.action,
          value.submittedValue ?? null, value.reason ?? null,
          value.sourceDocumentVersionId ?? null,
          value.sourceDocumentPageId ?? null,
          value.sourceFieldExtractionId ?? null
        ]
      );
      await client.query(
        `INSERT INTO app.audit_events
           (case_id, actor_user_id, action_code, target_type, target_id, safe_metadata)
         VALUES ($1, $2, 'parcel_identifier.reviewed', 'parcel_identifier', $3, $4::jsonb)`,
        [
          request.caseId, request.auth.userId, identifierId.data,
          JSON.stringify({ action: value.action })
        ]
      );
      await client.query("COMMIT");
      response.status(201).json({ data: event.rows[0] });
    } catch (error) {
      if (client) await client.query("ROLLBACK").catch(() => {});
      next(error);
    } finally {
      client?.release();
    }
  });

  router.get("/:parcelId", async (request, response, next) => {
    const parsedParcelId = uuidSchema.safeParse(request.params.parcelId);
    if (!parsedParcelId.success) {
      notFound(response);
      return;
    }

    try {
      const result = await pool.query(
        `SELECT p.id, p.case_id AS "caseId",
                p.locality_type AS "localityType",
                p.district_raw AS district, p.taluk_raw AS taluk,
                p.revenue_village_raw AS "revenueVillage",
                p.town_raw AS town, p.ward_raw AS ward, p.block_raw AS block,
                p.user_description AS description, p.created_at AS "createdAt",
                COALESCE(
                  json_agg(
                    json_build_object(
                      'id', pi.id,
                      'system', pi.identifier_system,
                      'rawValue', pi.raw_value,
                      'normalizedValue', pi.normalized_value,
                      'validFrom', pi.valid_from,
                      'validTo', pi.valid_to,
                      'reviewEvents', (
                        SELECT COALESCE(
                          json_agg(
                            json_build_object(
                              'id', review.id,
                              'action', review.action,
                              'submittedValue', review.submitted_value,
                              'reason', review.reason,
                              'reviewerUserId', review.reviewer_user_id,
                              'sourceDocumentVersionId', review.source_document_version_id,
                              'sourceDocumentPageId', review.source_document_page_id,
                              'sourceFieldExtractionId', review.source_field_extraction_id,
                              'createdAt', review.created_at
                            ) ORDER BY review.created_at, review.id
                          ),
                          '[]'::json
                        )
                        FROM app.parcel_identifier_review_events review
                        WHERE review.parcel_identifier_id = pi.id
                      )
                    ) ORDER BY pi.recorded_at, pi.id
                  ) FILTER (WHERE pi.id IS NOT NULL),
                  '[]'::json
                ) AS identifiers
         FROM app.parcels p
         JOIN app.case_members cm ON cm.case_id = p.case_id
         JOIN app.cases c ON c.id = p.case_id
         LEFT JOIN app.parcel_identifiers pi ON pi.parcel_id = p.id
         WHERE p.case_id = $1 AND p.id = $2
           AND cm.user_id = $3 AND c.status <> 'deleted'
         GROUP BY p.id`,
        [request.caseId, parsedParcelId.data, request.auth.userId]
      );

      if (result.rowCount === 0) {
        notFound(response);
        return;
      }
      response.json({ data: result.rows[0] });
    } catch (error) {
      next(error);
    }
  });

  return router;
}
