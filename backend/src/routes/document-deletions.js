import { Router } from "express";
import { z } from "zod";

const uuid = z.string().uuid();

function sendError(response, status, code, message) {
  response.status(status).json({ error: { code, message } });
}

export function createDocumentDeletionRouter({ pool }) {
  const router = Router({ mergeParams: true });

  router.post("/:documentVersionId/deletion-requests", async (request, response, next) => {
    const caseId = uuid.safeParse(request.params.caseId);
    const versionId = uuid.safeParse(request.params.documentVersionId);
    if (!caseId.success || !versionId.success) {
      sendError(response, 404, "NOT_FOUND", "The requested document was not found.");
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
         WHERE cm.case_id = $1 AND cm.user_id = $2 AND c.status = 'active'
         FOR SHARE OF cm, c`,
        [caseId.data, request.auth.userId]
      );
      if (!membership.rowCount) {
        await client.query("ROLLBACK");
        sendError(response, 404, "NOT_FOUND", "The requested document was not found.");
        return;
      }
      if (!["owner", "editor"].includes(membership.rows[0].role)) {
        await client.query("ROLLBACK");
        sendError(response, 403, "FORBIDDEN", "Your case role does not allow document deletion.");
        return;
      }

      const selected = await client.query(
        `SELECT dv.id, dv.document_id, dv.private_storage_key, dv.lifecycle_status,
                COALESCE((
                  SELECT jsonb_agg(asset.storage_key)
                  FROM (
                    SELECT page.derivative_storage_key AS storage_key
                    FROM app.document_pages page
                    WHERE page.document_version_id = dv.id
                    UNION
                    SELECT page.thumbnail_storage_key AS storage_key
                    FROM app.document_pages page
                    WHERE page.document_version_id = dv.id
                  ) asset
                  WHERE asset.storage_key IS NOT NULL
                ), '[]'::jsonb) AS derivative_storage_keys
         FROM app.document_versions dv
         JOIN app.documents d ON d.id = dv.document_id
         WHERE d.case_id = $1 AND dv.id = $2
         FOR UPDATE OF dv`,
        [caseId.data, versionId.data]
      );
      if (!selected.rowCount) {
        await client.query("ROLLBACK");
        sendError(response, 404, "NOT_FOUND", "The requested document was not found.");
        return;
      }

      const version = selected.rows[0];
      const existing = await client.query(
        "SELECT id, status FROM app.document_deletion_jobs WHERE document_version_id = $1",
        [versionId.data]
      );
      if (existing.rowCount) {
        await client.query("COMMIT");
        response.status(202).json({ data: { deletionJobId: existing.rows[0].id, status: existing.rows[0].status } });
        return;
      }
      if (version.lifecycle_status === "deleted") {
        await client.query("ROLLBACK");
        sendError(response, 404, "NOT_FOUND", "The requested document was not found.");
        return;
      }

      await client.query(
        "UPDATE app.document_versions SET lifecycle_status = 'deletion_pending' WHERE id = $1",
        [versionId.data]
      );
      const created = await client.query(
        `INSERT INTO app.document_deletion_jobs
           (case_id, document_version_id, requested_by, private_storage_key, derivative_storage_keys)
         VALUES ($1,$2,$3,$4,$5::jsonb)
         RETURNING id, status`,
        [caseId.data, versionId.data, request.auth.userId, version.private_storage_key,
          JSON.stringify(version.derivative_storage_keys)]
      );
      await client.query(
        `INSERT INTO app.audit_events
           (case_id, actor_user_id, action_code, target_type, target_id, safe_metadata)
         VALUES ($1,$2,'document.deletion_requested','document_version',$3,$4::jsonb)`,
        [caseId.data, request.auth.userId, versionId.data,
          JSON.stringify({ deletionJobId: created.rows[0].id })]
      );
      await client.query("COMMIT");
      response.status(202).json({ data: { deletionJobId: created.rows[0].id, status: created.rows[0].status } });
    } catch (error) {
      if (client) await client.query("ROLLBACK").catch(() => {});
      next(error);
    } finally {
      client?.release();
    }
  });

  return router;
}
