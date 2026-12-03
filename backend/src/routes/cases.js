import { Router } from "express";
import { z } from "zod";

const createCaseSchema = z.object({
  title: z.string().trim().min(1).max(160),
  goalCode: z.string().trim().max(80).optional(),
  goalDescription: z.string().trim().max(2_000).optional(),
  preferredLanguage: z.enum(["en", "ta"]).optional()
}).strict();

const uuidSchema = z.string().uuid();

export function createCaseRouter({ pool }) {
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

  return router;
}
