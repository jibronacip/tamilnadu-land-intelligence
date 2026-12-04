import { createHash } from "node:crypto";
import { Router } from "express";
import { z } from "zod";

const uuid = z.string().uuid();
const checksum = z.string().regex(/^[a-f0-9]{64}$/);
const featureSchema = z.object({
  featureId: z.string().min(1).max(160).refine((value) => value.trim().length > 0),
  status: z.enum(["valid", "invalid"]),
  geometryType: z.string().max(40).nullable(),
  srid: z.number().int().positive().nullable(),
  isEmpty: z.boolean().nullable(),
  reason: z.string().max(500).nullable(),
  reviewState: z.enum(["pending_review", "not_required"])
}).passthrough();

const reportSchema = z.object({
  schemaVersion: z.string().min(1).max(20),
  reportType: z.literal("spatial-geometry-validation"),
  generatedAt: z.string().datetime({ offset: true }),
  dataset: z.object({
    datasetId: z.string().trim().min(3).max(80),
    sourceSha256: checksum,
    sourceType: z.string().min(1).max(40).nullable(),
    sourceTitle: z.string().max(300).nullable(),
    sourceAuthority: z.string().max(300).nullable(),
    accessedAt: z.string().max(80).nullable(),
    sourceCrs: z.string().max(80).nullable(),
    approvalReference: z.string().max(500).nullable()
  }).passthrough(),
  outcome: z.enum(["valid", "review_required", "blocked"]),
  stage: z.enum(["preflight", "topology"]),
  counts: z.object({
    totalFeatures: z.number().int().min(0).max(1000),
    valid: z.number().int().min(0).max(5000),
    invalid: z.number().int().min(0).max(5000),
    preflightIssues: z.number().int().min(0).max(1000)
  }).strict(),
  preflightIssues: z.array(z.object({
    code: z.string().max(100),
    path: z.string().max(300),
    message: z.string().max(300)
  }).passthrough()).max(100),
  features: z.array(featureSchema).max(1000),
  limitations: z.array(z.string().max(500)).max(20)
}).passthrough().superRefine((report, context) => {
  const ids = new Set();
  for (const [index, feature] of report.features.entries()) {
    if (ids.has(feature.featureId)) {
      context.addIssue({ code: "custom", path: ["features", index, "featureId"], message: "Feature IDs must be unique." });
    }
    ids.add(feature.featureId);
    if ((feature.status === "invalid" && feature.reviewState !== "pending_review") ||
        (feature.status === "valid" && feature.reviewState !== "not_required")) {
      context.addIssue({ code: "custom", path: ["features", index, "reviewState"], message: "Review state does not match feature status." });
    }
  }
  const valid = report.features.filter((feature) => feature.status === "valid").length;
  const invalid = report.features.length - valid;
  if (report.counts.totalFeatures !== report.features.length ||
      report.counts.valid !== valid || report.counts.invalid !== invalid ||
      report.counts.preflightIssues !== report.preflightIssues.length) {
    context.addIssue({ code: "custom", path: ["counts"], message: "Report counts do not match the supplied findings." });
  }
  const expectedOutcome = report.stage === "preflight"
    ? "blocked"
    : invalid > 0 ? "review_required" : "valid";
  if (report.outcome !== expectedOutcome ||
      (report.stage === "preflight" && report.features.length !== 0)) {
    context.addIssue({ code: "custom", path: ["outcome"], message: "Report stage and outcome are inconsistent." });
  }
  if (report.dataset.sourceSha256 !== undefined && !checksum.safeParse(report.dataset.sourceSha256).success) {
    context.addIssue({ code: "custom", path: ["dataset", "sourceSha256"], message: "A valid source checksum is required." });
  }
});

const reviewSchema = z.object({
  featureId: z.string().min(1).max(160).refine((value) => value.trim().length > 0),
  decision: z.enum(["confirmed_issue", "source_data_check", "not_actionable", "deferred"]),
  reason: z.string().trim().min(1).max(2000)
}).strict();

function sendNotFound(response) {
  response.status(404).json({ error: { code: "NOT_FOUND", message: "The requested case, report or feature was not found." } });
}

function sendValidationError(response, error) {
  response.status(400).json({
    error: {
      code: "VALIDATION_ERROR",
      message: "The spatial validation report or review is invalid.",
      details: error.issues.map((issue) => ({ field: issue.path.join("."), code: issue.code }))
    }
  });
}

export function createSpatialValidationRouter({ pool }) {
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
      const result = await pool.query(
        `SELECT id, dataset_id AS "datasetId", source_sha256 AS "sourceSha256",
                outcome, stage, report->'dataset' AS dataset,
                report->'counts' AS counts, created_by AS "createdBy",
                created_at AS "createdAt"
         FROM app.spatial_validation_reports r
         WHERE case_id = $1
           AND EXISTS (
             SELECT 1 FROM app.case_members cm
             JOIN app.cases c ON c.id = cm.case_id
             WHERE cm.case_id = r.case_id AND cm.user_id = $2 AND c.status <> 'deleted'
           )
         ORDER BY created_at DESC, id`,
        [request.caseId, request.auth.userId]
      );
      response.json({ data: result.rows });
    } catch (error) {
      next(error);
    }
  });

  router.post("/", async (request, response, next) => {
    const parsed = reportSchema.safeParse(request.body);
    if (!parsed.success) {
      sendValidationError(response, parsed.error);
      return;
    }
    const report = parsed.data;
    const reportSha256 = createHash("sha256").update(JSON.stringify(report)).digest("hex");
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
        sendNotFound(response);
        return;
      }
      if (!["owner", "editor"].includes(member.rows[0].role)) {
        await client.query("ROLLBACK");
        response.status(403).json({ error: { code: "FORBIDDEN", message: "Your case role cannot register validation reports." } });
        return;
      }
      const inserted = await client.query(
        `INSERT INTO app.spatial_validation_reports
           (case_id, dataset_id, source_sha256, report_sha256, outcome, stage, report, created_by)
         VALUES ($1, $2, $3, $4, $5, $6, $7::jsonb, $8)
         ON CONFLICT (case_id, dataset_id, source_sha256) DO NOTHING
         RETURNING id, dataset_id AS "datasetId", source_sha256 AS "sourceSha256",
                   outcome, stage, created_at AS "createdAt"`,
        [request.caseId, report.dataset.datasetId, report.dataset.sourceSha256,
          reportSha256, report.outcome, report.stage, JSON.stringify(report), request.auth.userId]
      );
      if (inserted.rowCount === 0) {
        await client.query("ROLLBACK");
        response.status(409).json({
          error: { code: "REPORT_VERSION_EXISTS", message: "This dataset version is already registered in this case. Register a new source checksum for a changed dataset." }
        });
        return;
      }
      await client.query(
        `INSERT INTO app.audit_events
           (case_id, actor_user_id, action_code, target_type, target_id, safe_metadata)
         VALUES ($1, $2, 'spatial_validation.report_registered',
                 'spatial_validation_report', $3, $4::jsonb)`,
        [request.caseId, request.auth.userId, inserted.rows[0].id,
          JSON.stringify({ datasetId: report.dataset.datasetId, sourceSha256: report.dataset.sourceSha256, outcome: report.outcome, featureCount: report.counts.totalFeatures })]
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

  router.get("/:reportId", async (request, response, next) => {
    const reportId = uuid.safeParse(request.params.reportId);
    if (!reportId.success) {
      sendNotFound(response);
      return;
    }
    try {
      const result = await pool.query(
        `SELECT r.id, r.dataset_id AS "datasetId", r.source_sha256 AS "sourceSha256",
                r.outcome, r.stage, r.report, r.created_by AS "createdBy",
                r.created_at AS "createdAt",
                COALESCE((
                  SELECT json_agg(json_build_object(
                    'id', e.id, 'featureId', e.feature_id, 'decision', e.decision,
                    'reason', e.reason, 'reviewerUserId', e.reviewer_user_id,
                    'createdAt', e.created_at
                  ) ORDER BY e.created_at, e.id)
                  FROM app.spatial_validation_review_events e
                  WHERE e.report_id = r.id
                ), '[]'::json) AS "reviewEvents"
         FROM app.spatial_validation_reports r
         JOIN app.case_members cm ON cm.case_id = r.case_id
         JOIN app.cases c ON c.id = r.case_id
         WHERE r.id = $1 AND r.case_id = $2
           AND cm.user_id = $3 AND c.status <> 'deleted'`,
        [reportId.data, request.caseId, request.auth.userId]
      );
      if (result.rowCount === 0) {
        sendNotFound(response);
        return;
      }
      response.json({ data: result.rows[0] });
    } catch (error) {
      next(error);
    }
  });

  router.post("/:reportId/reviews", async (request, response, next) => {
    const reportId = uuid.safeParse(request.params.reportId);
    const parsed = reviewSchema.safeParse(request.body);
    if (!reportId.success) {
      sendNotFound(response);
      return;
    }
    if (!parsed.success) {
      sendValidationError(response, parsed.error);
      return;
    }

    let client;
    try {
      client = await pool.connect();
      await client.query("BEGIN");
      const access = await client.query(
        `SELECT cm.role, r.report
         FROM app.spatial_validation_reports r
         JOIN app.case_members cm ON cm.case_id = r.case_id
         JOIN app.cases c ON c.id = r.case_id
         WHERE r.id = $1 AND r.case_id = $2
           AND cm.user_id = $3 AND c.status <> 'deleted'
         FOR SHARE OF cm, c, r`,
        [reportId.data, request.caseId, request.auth.userId]
      );
      if (access.rowCount === 0) {
        await client.query("ROLLBACK");
        sendNotFound(response);
        return;
      }
      if (!["owner", "editor", "reviewer"].includes(access.rows[0].role)) {
        await client.query("ROLLBACK");
        response.status(403).json({ error: { code: "FORBIDDEN", message: "Your case role cannot review spatial findings." } });
        return;
      }
      const features = access.rows[0].report.features;
      const feature = features.find((item) => item.featureId === parsed.data.featureId);
      if (!feature || feature.status !== "invalid") {
        await client.query("ROLLBACK");
        sendNotFound(response);
        return;
      }
      const inserted = await client.query(
        `INSERT INTO app.spatial_validation_review_events
           (report_id, feature_id, reviewer_user_id, decision, reason)
         VALUES ($1, $2, $3, $4, $5)
         RETURNING id, report_id AS "reportId", feature_id AS "featureId",
                   decision, reason, reviewer_user_id AS "reviewerUserId",
                   created_at AS "createdAt"`,
        [reportId.data, parsed.data.featureId, request.auth.userId, parsed.data.decision, parsed.data.reason]
      );
      await client.query(
        `INSERT INTO app.audit_events
           (case_id, actor_user_id, action_code, target_type, target_id, safe_metadata)
         VALUES ($1, $2, 'spatial_validation.feature_reviewed',
                 'spatial_validation_report', $3, $4::jsonb)`,
        [request.caseId, request.auth.userId, reportId.data,
          JSON.stringify({ featureId: parsed.data.featureId, decision: parsed.data.decision })]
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

  return router;
}
