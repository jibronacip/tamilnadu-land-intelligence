import { Router } from "express";
import { z } from "zod";

const createCaseSchema = z.object({
  title: z.string().trim().min(1).max(160),
  goalCode: z.string().trim().max(80).optional(),
  goalDescription: z.string().trim().max(2_000).optional(),
  preferredLanguage: z.enum(["en", "ta"]).optional()
}).strict();

const uuidSchema = z.string().uuid();

export function createCaseRouter({ pool, storage = null }) {
  const router = Router();

  router.get("/", async (request, response, next) => {
    try {
      const result = await pool.query(
        `SELECT c.id, c.title, c.goal_code AS "goalCode",
                c.goal_description AS "goalDescription",
                c.preferred_language AS "preferredLanguage",
                c.status, c.created_at AS "createdAt", c.updated_at AS "updatedAt",
                cm.role
         FROM app.case_members cm
         JOIN app.cases c ON c.id = cm.case_id
         WHERE cm.user_id = $1 AND c.status <> 'deleted'
         ORDER BY c.updated_at DESC, c.id`,
        [request.auth.userId]
      );
      response.json({ data: result.rows });
    } catch (error) {
      next(error);
    }
  });

  router.post("/", async (request, response, next) => {
    const parsed = createCaseSchema.safeParse(request.body);
    if (!parsed.success) {
      response.status(400).json({
        error: {
          code: "VALIDATION_ERROR",
          message: "The case details are invalid.",
          details: parsed.error.issues.map((issue) => ({
            field: issue.path.join("."),
            code: issue.code
          }))
        }
      });
      return;
    }

    const client = await pool.connect();
    try {
      await client.query("BEGIN");
      const values = parsed.data;
      const created = await client.query(
        `INSERT INTO app.cases
           (owner_user_id, title, goal_code, goal_description, preferred_language)
         VALUES ($1, $2, $3, $4, $5)
         RETURNING id, title, goal_code AS "goalCode",
                   goal_description AS "goalDescription",
                   preferred_language AS "preferredLanguage",
                   status, created_at AS "createdAt", updated_at AS "updatedAt"`,
        [
          request.auth.userId,
          values.title,
          values.goalCode ?? null,
          values.goalDescription ?? null,
          values.preferredLanguage ?? request.auth.preferredLanguage
        ]
      );
      const createdCase = created.rows[0];

      await client.query(
        `INSERT INTO app.case_members (case_id, user_id, role, added_by)
         VALUES ($1, $2, 'owner', $2)`,
        [createdCase.id, request.auth.userId]
      );
      await client.query(
        `INSERT INTO app.audit_events
           (case_id, actor_user_id, action_code, target_type, target_id, safe_metadata)
         VALUES ($1, $2, 'case.created', 'case', $1, $3::jsonb)`,
        [createdCase.id, request.auth.userId, JSON.stringify({ preferredLanguage: createdCase.preferredLanguage })]
      );
      await client.query("COMMIT");

      response.status(201).json({ data: { ...createdCase, role: "owner" } });
    } catch (error) {
      await client.query("ROLLBACK").catch(() => {});
      next(error);
    } finally {
      client.release();
    }
  });

  router.get("/:caseId", async (request, response, next) => {
    const parsedId = uuidSchema.safeParse(request.params.caseId);
    if (!parsedId.success) {
      response.status(404).json({ error: { code: "NOT_FOUND", message: "The requested case was not found." } });
      return;
    }

    try {
      const result = await pool.query(
        `SELECT c.id, c.title, c.goal_code AS "goalCode",
                c.goal_description AS "goalDescription",
                c.preferred_language AS "preferredLanguage",
                c.status, c.created_at AS "createdAt", c.updated_at AS "updatedAt",
                cm.role
         FROM app.case_members cm
         JOIN app.cases c ON c.id = cm.case_id
         WHERE cm.case_id = $1 AND cm.user_id = $2 AND c.status <> 'deleted'`,
        [parsedId.data, request.auth.userId]
      );

      if (result.rowCount === 0) {
        response.status(404).json({ error: { code: "NOT_FOUND", message: "The requested case was not found." } });
        return;
      }
      response.json({ data: result.rows[0] });
    } catch (error) {
      next(error);
    }
  });


  router.delete("/:caseId", async (request, response, next) => {
    const parsedId = uuidSchema.safeParse(request.params.caseId);
    if (!parsedId.success) {
      response.status(404).json({ error: { code: "NOT_FOUND", message: "The requested case was not found." } });
      return;
    }
    if (!storage) {
      response.status(503).json({ error: { code: "DOCUMENT_STORAGE_UNAVAILABLE", message: "Private storage must be configured before case deletion." } });
      return;
    }

    let client;
    try {
      client = await pool.connect();
      await client.query("BEGIN");
      const selected = await client.query(
        `SELECT c.owner_user_id, c.status, cm.role
         FROM app.cases c
         JOIN app.case_members cm ON cm.case_id = c.id
         WHERE c.id = $1 AND cm.user_id = $2
         FOR UPDATE OF c, cm`,
        [parsedId.data, request.auth.userId]
      );
      if (!selected.rowCount || selected.rows[0].status === "deleted") {
        await client.query("ROLLBACK");
        response.status(404).json({ error: { code: "NOT_FOUND", message: "The requested case was not found." } });
        return;
      }
      if (selected.rows[0].role !== "owner" || selected.rows[0].owner_user_id !== request.auth.userId) {
        await client.query("ROLLBACK");
        response.status(403).json({ error: { code: "FORBIDDEN", message: "Only the case owner can request case deletion." } });
        return;
      }

      const existing = await client.query(
        "SELECT id, status FROM app.case_deletion_jobs WHERE case_id = $1",
        [parsedId.data]
      );
      if (existing.rowCount) {
        await client.query("COMMIT");
        response.status(202).json({
          data: { deletionJobId: existing.rows[0].id, status: existing.rows[0].status }
        });
        return;
      }

      await client.query(
        "UPDATE app.cases SET status = 'deletion_pending', updated_at = now() WHERE id = $1",
        [parsedId.data]
      );
      await client.query(
        "UPDATE app.document_upload_sessions SET status = 'expired' WHERE case_id = $1 AND status = 'reserved'",
        [parsedId.data]
      );
      await client.query(
        `UPDATE app.document_versions dv
         SET lifecycle_status = 'deletion_pending'
         FROM app.documents d
         WHERE d.id = dv.document_id AND d.case_id = $1
           AND dv.lifecycle_status <> 'deletion_pending'`,
        [parsedId.data]
      );
      await client.query(
        `INSERT INTO app.document_deletion_jobs
           (case_id, document_version_id, requested_by, private_storage_key, derivative_storage_keys)
         SELECT d.case_id, dv.id, $2, dv.private_storage_key,
                COALESCE(
                  jsonb_agg(DISTINCT page.derivative_storage_key)
                    FILTER (WHERE page.derivative_storage_key IS NOT NULL),
                  '[]'::jsonb
                ) || COALESCE(
                  jsonb_agg(DISTINCT page.thumbnail_storage_key)
                    FILTER (WHERE page.thumbnail_storage_key IS NOT NULL),
                  '[]'::jsonb
                )
         FROM app.documents d
         JOIN app.document_versions dv ON dv.document_id = d.id
         LEFT JOIN app.document_pages page ON page.document_version_id = dv.id
         WHERE d.case_id = $1
         GROUP BY d.case_id, dv.id, dv.private_storage_key
         ON CONFLICT (document_version_id) DO NOTHING`,
        [parsedId.data, request.auth.userId]
      );
      const created = await client.query(
        `INSERT INTO app.case_deletion_jobs (case_id, requested_by)
         VALUES ($1,$2)
         RETURNING id, status`,
        [parsedId.data, request.auth.userId]
      );
      await client.query(
        `INSERT INTO app.audit_events
           (case_id, actor_user_id, action_code, target_type, target_id, safe_metadata)
         VALUES ($1,$2,'case.deletion_requested','case',$1,$3::jsonb)`,
        [parsedId.data, request.auth.userId,
          JSON.stringify({ deletionJobId: created.rows[0].id })]
      );
      await client.query("COMMIT");
      response.status(202).json({
        data: { deletionJobId: created.rows[0].id, status: created.rows[0].status }
      });
    } catch (error) {
      if (client) await client.query("ROLLBACK").catch(() => {});
      next(error);
    } finally {
      client?.release();
    }
  });

  return router;
}
