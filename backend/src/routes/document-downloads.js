import { randomUUID } from "node:crypto";
import { Router } from "express";
import { pipeline } from "node:stream/promises";
import { z } from "zod";

const uuid = z.string().uuid();

export function createDocumentDownloadRouter({ pool, storage }) {
  const router = Router({ mergeParams: true });

  router.get("/:documentVersionId/content", async (request, response, next) => {
    const caseId = uuid.safeParse(request.params.caseId);
    const versionId = uuid.safeParse(request.params.documentVersionId);
    if (!caseId.success || !versionId.success || !storage) {
      response.status(404).json({ error: { code: "NOT_FOUND", message: "The requested document was not found." } });
      return;
    }

    try {
      const result = await pool.query(
        `SELECT dv.private_storage_key, dv.original_filename, dv.byte_size
         FROM app.document_versions dv
         JOIN app.documents d ON d.id = dv.document_id
         JOIN app.case_members cm ON cm.case_id = d.case_id
         JOIN app.cases c ON c.id = d.case_id
         WHERE d.case_id = $1 AND dv.id = $2 AND cm.user_id = $3
           AND c.status = 'active'
           AND dv.malware_scan_status = 'clean'
           AND dv.lifecycle_status = 'available'`,
        [caseId.data, versionId.data, request.auth.userId]
      );
      if (!result.rowCount) {
        response.status(404).json({ error: { code: "NOT_FOUND", message: "The requested document was not found." } });
        return;
      }

      const document = result.rows[0];
      const storedObject = await storage.statObject(document.private_storage_key);
      if (storedObject.byteSize !== Number(document.byte_size)) {
        throw Object.assign(new Error("Stored document size does not match its verified metadata"), { code: "STORAGE_SIZE_MISMATCH" });
      }
      await pool.query(
        `INSERT INTO app.audit_events
           (case_id, actor_user_id, action_code, target_type, target_id, safe_metadata)
         VALUES ($1,$2,'document.download_authorized','document_version',$3,$4::jsonb)`,
        [caseId.data, request.auth.userId, versionId.data, JSON.stringify({ delivery: "authenticated_stream" })]
      );
      const filename = document.original_filename
        .replace(/[\\/"]/g, "_")
        .replace(/[\\u0000-\\u001f\\u007f]/g, "")
        .slice(0, 160) || "document";
      const asciiFilename = filename.replace(/[^\\x20-\\x7e]/g, "_");
      const encodedFilename = encodeURIComponent(filename).replace(/['()*]/g, (character) =>
        `%${character.charCodeAt(0).toString(16).toUpperCase()}`);

      const readable = await storage.openReadStream(document.private_storage_key);
      response.status(200);
      response.setHeader("Content-Type", "application/octet-stream");
      response.setHeader("Content-Length", String(document.byte_size));
      response.setHeader("Content-Disposition", `attachment; filename="${asciiFilename}"; filename*=UTF-8''${encodedFilename}`);
      response.setHeader("Cache-Control", "private, no-store, max-age=0");
      response.setHeader("Pragma", "no-cache");
      response.setHeader("X-Content-Type-Options", "nosniff");
      response.setHeader("X-Download-Options", "noopen");
      response.setHeader("X-Request-Id", request.id ?? randomUUID());

      try {
        await pipeline(readable, response);
      } catch (error) {
        request.log?.error({ documentVersionId: versionId.data, errorCode: error.code ?? "STORAGE_READ_FAILED" }, "Authorized document download failed");
        if (!response.headersSent) next(error);
        else response.destroy(error);
      }
    } catch (error) {
      next(error);
    }
  });

  return router;
}
