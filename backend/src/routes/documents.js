import { createHash, randomUUID } from "node:crypto";
import { Transform } from "node:stream";
import { pipeline } from "node:stream/promises";
import { Router } from "express";
import { z } from "zod";

const MAX_BYTES = 50 * 1024 * 1024;
const MAX_UPLOAD_DURATION_MS = 15 * 60 * 1000;
const reservationSchema = z.object({
  originalFilename: z.string().trim().min(1).max(180),
  declaredMediaType: z.enum(["application/pdf", "image/jpeg", "image/png"]),
  expectedByteSize: z.number().int().min(1).max(MAX_BYTES)
}).strict();
const uuid = z.string().uuid();
const mediaExtensions = {
  "application/pdf": [".pdf"],
  "image/jpeg": [".jpg", ".jpeg"],
  "image/png": [".png"]
};
const signatureTypes = [
  { mediaType: "application/pdf", matches: (bytes) => bytes.subarray(0, 5).toString("ascii") === "%PDF-" },
  { mediaType: "image/jpeg", matches: (bytes) => bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff },
  { mediaType: "image/png", matches: (bytes) => bytes.length >= 8 && bytes.subarray(0, 8).equals(Buffer.from([0x89,0x50,0x4e,0x47,0x0d,0x0a,0x1a,0x0a])) }
];

function sendError(response, status, code, message) {
  response.status(status).json({ error: { code, message } });
}

function safeFilename(value) {
  const cleaned = value.replace(/[\\/]/g, "_").replace(/[\u0000-\u001f\u007f]/g, "").trim();
  return cleaned.slice(0, 180);
}

function memberRole(result) {
  return result.rows[0]?.role;
}

function createVerifier({ expectedBytes, declaredMediaType }) {
  const hash = createHash("sha256");
  let total = 0;
  let prefix = Buffer.alloc(0);
  let detectedMediaType = null;

  const stream = new Transform({
    transform(chunk, _encoding, callback) {
      total += chunk.length;
      if (total > expectedBytes || total > MAX_BYTES) {
        callback(Object.assign(new Error("Upload exceeds its reserved size"), { code: "UPLOAD_SIZE_MISMATCH" }));
        return;
      }
      hash.update(chunk);
      if (prefix.length < 8) prefix = Buffer.concat([prefix, chunk.subarray(0, 8 - prefix.length)]);
      callback(null, chunk);
    },
    flush(callback) {
      if (total !== expectedBytes) {
        callback(Object.assign(new Error("Uploaded byte count does not match the reservation"), { code: "UPLOAD_SIZE_MISMATCH" }));
        return;
      }
      const match = signatureTypes.find((candidate) => candidate.matches(prefix));
      if (!match || match.mediaType !== declaredMediaType) {
        callback(Object.assign(new Error("File signature does not match the declared media type"), { code: "FILE_SIGNATURE_MISMATCH" }));
        return;
      }
      detectedMediaType = match.mediaType;
      callback();
    }
  });

  return {
    stream,
    result: () => ({ byteSize: total, sha256: hash.digest("hex"), detectedMediaType })
  };
}

export function createDocumentRouter({ pool, storage }) {
  const router = Router({ mergeParams: true });

  router.use((request, response, next) => {
    const caseId = uuid.safeParse(request.params.caseId);
    if (!caseId.success) {
      sendError(response, 404, "NOT_FOUND", "The requested case was not found.");
      return;
    }
    request.caseId = caseId.data;
    next();
  });

  router.post("/", async (request, response, next) => {
    const parsed = reservationSchema.safeParse(request.body);
    const idempotencyKey = request.get("Idempotency-Key");
    if (!parsed.success || !idempotencyKey || !/^[a-zA-Z0-9._:-]{8,128}$/.test(idempotencyKey)) {
      sendError(response, 400, "VALIDATION_ERROR", "Provide a valid filename, supported media type, byte size and Idempotency-Key.");
      return;
    }
    if (!storage) {
      sendError(response, 503, "DOCUMENT_STORAGE_UNAVAILABLE", "Private document storage is not configured.");
      return;
    }

    const filename = safeFilename(parsed.data.originalFilename);
    const extension = filename.includes(".") ? filename.slice(filename.lastIndexOf(".")).toLowerCase() : "";
    if (!filename || !mediaExtensions[parsed.data.declaredMediaType].includes(extension)) {
      sendError(response, 400, "FILE_TYPE_NOT_ALLOWED", "The filename extension and declared media type must match an allowed format.");
      return;
    }

    const fingerprint = createHash("sha256").update(JSON.stringify({
      originalFilename: filename,
      declaredMediaType: parsed.data.declaredMediaType,
      expectedByteSize: parsed.data.expectedByteSize
    })).digest("hex");

    let client;
    try {
      client = await pool.connect();
      await client.query("BEGIN");
      const membership = await client.query(
        `SELECT cm.role FROM app.case_members cm
         JOIN app.cases c ON c.id = cm.case_id
         WHERE cm.case_id = $1 AND cm.user_id = $2 AND c.status = 'active'
         FOR SHARE OF cm, c`,
        [request.caseId, request.auth.userId]
      );
      if (membership.rowCount === 0) {
        await client.query("ROLLBACK");
        sendError(response, 404, "NOT_FOUND", "The requested case was not found.");
        return;
      }
      if (!["owner", "editor"].includes(memberRole(membership))) {
        await client.query("ROLLBACK");
        sendError(response, 403, "FORBIDDEN", "Your case role does not allow document uploads.");
        return;
      }

      await client.query(
        "SELECT pg_advisory_xact_lock(hashtextextended($1, 0))",
        [`${request.caseId}:${request.auth.userId}:${idempotencyKey}`]
      );

      const existing = await client.query(
        `SELECT id, request_fingerprint, status, document_id, document_version_id, expires_at
         FROM app.document_upload_sessions
         WHERE case_id = $1 AND requested_by = $2 AND idempotency_key = $3
         FOR UPDATE`,
        [request.caseId, request.auth.userId, idempotencyKey]
      );
      if (existing.rowCount) {
        const session = existing.rows[0];
        await client.query("ROLLBACK");
        if (session.request_fingerprint !== fingerprint) {
          sendError(response, 409, "IDEMPOTENCY_CONFLICT", "This idempotency key was already used for different upload details.");
          return;
        }
        if (session.status === "received") {
          response.status(200).json({ data: { uploadId: session.id, status: "received", documentId: session.document_id, documentVersionId: session.document_version_id } });
          return;
        }
        if (session.status !== "reserved" || new Date(session.expires_at) <= new Date()) {
          sendError(response, 409, "UPLOAD_SESSION_NOT_AVAILABLE", "This upload reservation is no longer available.");
          return;
        }
        response.status(200).json({ data: { uploadId: session.id, status: session.status, expiresAt: session.expires_at } });
        return;
      }

      const storageKey = `quarantine/${randomUUID()}`;
      const created = await client.query(
        `INSERT INTO app.document_upload_sessions
           (case_id, requested_by, idempotency_key, request_fingerprint,
            original_filename, declared_media_type, expected_byte_size,
            private_storage_key, expires_at)
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8,now() + interval '30 minutes')
         RETURNING id, status, expires_at AS "expiresAt"`,
        [request.caseId, request.auth.userId, idempotencyKey, fingerprint,
          filename, parsed.data.declaredMediaType, parsed.data.expectedByteSize, storageKey]
      );
      await client.query(
        `INSERT INTO app.audit_events
           (case_id, actor_user_id, action_code, target_type, target_id, safe_metadata)
         VALUES ($1,$2,'document.upload_reserved','document_upload_session',$3,$4::jsonb)`,
        [request.caseId, request.auth.userId, created.rows[0].id,
          JSON.stringify({ declaredMediaType: parsed.data.declaredMediaType, expectedByteSize: parsed.data.expectedByteSize })]
      );
      await client.query("COMMIT");
      response.status(201).json({ data: { uploadId: created.rows[0].id, status: created.rows[0].status, expiresAt: created.rows[0].expiresAt } });
    } catch (error) {
      if (client) await client.query("ROLLBACK").catch(() => {});
      next(error);
    } finally {
      client?.release();
    }
  });

  router.put("/:uploadId/content", async (request, response, next) => {
    const uploadId = uuid.safeParse(request.params.uploadId);
    if (!uploadId.success) {
      sendError(response, 404, "NOT_FOUND", "The upload reservation was not found.");
      return;
    }
    if (!storage) {
      sendError(response, 503, "DOCUMENT_STORAGE_UNAVAILABLE", "Private document storage is not configured.");
      return;
    }
    if (request.get("Content-Type") !== "application/octet-stream") {
      sendError(response, 415, "UNSUPPORTED_CONTENT_TYPE", "Send the file body as application/octet-stream.");
      return;
    }

    let client;
    let session;
    try {
      client = await pool.connect();
      await client.query("BEGIN");
      const membership = await client.query(
        `SELECT cm.role FROM app.case_members cm
         JOIN app.cases c ON c.id = cm.case_id
         WHERE cm.case_id = $1 AND cm.user_id = $2 AND c.status = 'active'
         FOR SHARE OF cm, c`,
        [request.caseId, request.auth.userId]
      );
      if (!membership.rowCount) {
        await client.query("ROLLBACK");
        sendError(response, 404, "NOT_FOUND", "The upload reservation was not found.");
        return;
      }
      if (!["owner", "editor"].includes(memberRole(membership))) {
        await client.query("ROLLBACK");
        sendError(response, 403, "FORBIDDEN", "Your case role does not allow document uploads.");
        return;
      }
      const selected = await client.query(
        `SELECT id, original_filename, declared_media_type, expected_byte_size,
                private_storage_key, status, expires_at
         FROM app.document_upload_sessions
         WHERE id = $1 AND case_id = $2 AND requested_by = $3
         FOR UPDATE`,
        [uploadId.data, request.caseId, request.auth.userId]
      );
      if (!selected.rowCount) {
        await client.query("ROLLBACK");
        sendError(response, 404, "NOT_FOUND", "The upload reservation was not found.");
        return;
      }
      session = selected.rows[0];
      if (session.status === "received") {
        await client.query("ROLLBACK");
        sendError(response, 409, "UPLOAD_ALREADY_RECEIVED", "This upload has already been received.");
        return;
      }
      if (session.status !== "reserved" || new Date(session.expires_at) <= new Date()) {
        await client.query("ROLLBACK");
        sendError(response, 409, "UPLOAD_SESSION_NOT_AVAILABLE", "This upload reservation has expired or is already in progress.");
        return;
      }
      await client.query(
        `UPDATE app.document_upload_sessions
         SET status = 'uploading', upload_started_at = now()
         WHERE id = $1`,
        [uploadId.data]
      );
      await client.query("COMMIT");
    } catch (error) {
      if (client) await client.query("ROLLBACK").catch(() => {});
      client?.release();
      next(error);
      return;
    }
    client.release();
    client = null;

    const uploadTimeout = setTimeout(() => {
      request.destroy(Object.assign(new Error("Upload exceeded the maximum transfer duration"), { code: "UPLOAD_TIMEOUT" }));
    }, MAX_UPLOAD_DURATION_MS);
    const verifier = createVerifier({
      expectedBytes: Number(session.expected_byte_size),
      declaredMediaType: session.declared_media_type
    });
    // The request may finish before the storage adapter completes its directory setup.
    // Attach an error listener now; the adapter's pipeline still receives and propagates it.
    verifier.stream.on("error", () => {});
    try {
      const storagePromise = storage.putStream(session.private_storage_key, verifier.stream);
      storagePromise.catch(() => {});
      request.once("aborted", () => verifier.stream.destroy(Object.assign(new Error("Upload connection was interrupted"), { code: "UPLOAD_INTERRUPTED" })));
      request.once("error", (error) => verifier.stream.destroy(error));
      request.pipe(verifier.stream);
      const stored = await storagePromise;
      const verified = verifier.result();
      if (stored.byteSize !== verified.byteSize || stored.sha256 !== verified.sha256) {
        throw Object.assign(new Error("Stored byte count did not match the received stream"), { code: "STORAGE_SIZE_MISMATCH" });
      }

      client = await pool.connect();
      await client.query("BEGIN");
      const current = await client.query(
        `SELECT session.status FROM app.document_upload_sessions session
         JOIN app.cases c ON c.id = session.case_id
         WHERE session.id = $1 AND session.case_id = $2
           AND session.requested_by = $3 AND c.status = 'active'
         FOR UPDATE OF session`,
        [uploadId.data, request.caseId, request.auth.userId]
      );
      if (!current.rowCount || current.rows[0].status !== "uploading") {
        throw Object.assign(new Error("Upload reservation changed during transfer"), { code: "UPLOAD_STATE_CONFLICT" });
      }
      const activeCase = await client.query(
        "SELECT id FROM app.cases WHERE id = $1 AND status = 'active' FOR SHARE",
        [request.caseId]
      );
      if (!activeCase.rowCount) {
        throw Object.assign(new Error("Case deletion began during document upload"), { code: "CASE_DELETION_IN_PROGRESS" });
      }

      const document = await client.query(
        `INSERT INTO app.documents (case_id, uploaded_by)
         VALUES ($1,$2) RETURNING id`,
        [request.caseId, request.auth.userId]
      );
      const version = await client.query(
        `INSERT INTO app.document_versions
           (document_id, version_number, original_filename, detected_media_type,
            byte_size, sha256, private_storage_key, malware_scan_status, lifecycle_status)
         VALUES ($1,1,$2,$3,$4,$5,$6,'pending','quarantined')
         RETURNING id`,
        [document.rows[0].id, session.original_filename, verified.detectedMediaType,
          verified.byteSize, verified.sha256, session.private_storage_key]
      );
      await client.query(
        `INSERT INTO app.document_processing_outbox
           (case_id, document_version_id, event_type)
         VALUES ($1,$2,'scan_document')`,
        [request.caseId, version.rows[0].id]
      );
      await client.query(
        `UPDATE app.document_upload_sessions
         SET status = 'received', upload_started_at = NULL,
             document_id = $1, document_version_id = $2, uploaded_at = now()
         WHERE id = $3`,
        [document.rows[0].id, version.rows[0].id, uploadId.data]
      );
      await client.query(
        `INSERT INTO app.audit_events
           (case_id, actor_user_id, action_code, target_type, target_id, safe_metadata)
         VALUES ($1,$2,'document.upload_received','document',$3,$4::jsonb)`,
        [request.caseId, request.auth.userId, document.rows[0].id,
          JSON.stringify({ detectedMediaType: verified.detectedMediaType, byteSize: verified.byteSize, sha256: verified.sha256 })]
      );
      await client.query("COMMIT");
      response.status(202).json({
        data: {
          documentId: document.rows[0].id,
          documentVersionId: version.rows[0].id,
          status: "quarantined",
          malwareScanStatus: "pending"
        }
      });
    } catch (error) {
      if (client) await client.query("ROLLBACK").catch(() => {});
      await storage.deleteObject(session.private_storage_key).catch(() => {});
      await pool.query(
        "UPDATE app.document_upload_sessions SET status = 'failed', upload_started_at = NULL WHERE id = $1 AND status = 'uploading'",
        [uploadId.data]
      ).catch(() => {});
      if (error.code === "UPLOAD_SIZE_MISMATCH" || error.code === "FILE_SIGNATURE_MISMATCH") {
        sendError(response, 400, error.code, error.message);
        return;
      }
      next(error);
    } finally {
      clearTimeout(uploadTimeout);
      client?.release();
    }
  });

  router.get("/", async (request, response, next) => {
    try {
      const result = await pool.query(
        `SELECT d.id, dv.id AS "documentVersionId",
                dv.version_number AS "versionNumber",
                dv.original_filename AS "originalFilename",
                dv.detected_media_type AS "mediaType",
                dv.byte_size AS "byteSize",
                dv.sha256, dv.malware_scan_status AS "malwareScanStatus",
                dv.lifecycle_status AS "lifecycleStatus",
                dv.ocr_processing_status AS "ocrProcessingStatus",
                dv.uploaded_at AS "uploadedAt"
         FROM app.documents d
         JOIN app.document_versions dv ON dv.document_id = d.id
         JOIN app.case_members cm ON cm.case_id = d.case_id
         JOIN app.cases c ON c.id = d.case_id
         WHERE d.case_id = $1 AND cm.user_id = $2 AND c.status = 'active'
         ORDER BY dv.uploaded_at DESC, d.id, dv.version_number DESC`,
        [request.caseId, request.auth.userId]
      );
      response.json({ data: result.rows });
    } catch (error) {
      next(error);
    }
  });

  router.get("/:documentVersionId/pages/:pageNumber/preview", async (request, response, next) => {
    const documentVersionId = uuid.safeParse(request.params.documentVersionId);
    const pageNumber = Number(request.params.pageNumber);
    if (!documentVersionId.success || !Number.isInteger(pageNumber) || pageNumber < 1 || pageNumber > 100) {
      sendError(response, 404, "NOT_FOUND", "The requested document page was not found.");
      return;
    }
    if (!storage) {
      sendError(response, 503, "DOCUMENT_STORAGE_UNAVAILABLE", "Private document storage is not configured.");
      return;
    }

    try {
      const selected = await pool.query(
        `SELECT dp.derivative_storage_key AS "storageKey",
                dp.derivative_sha256 AS "sha256"
         FROM app.document_pages dp
         JOIN app.document_versions dv ON dv.id = dp.document_version_id
         JOIN app.documents d ON d.id = dv.document_id
         JOIN app.case_members cm ON cm.case_id = d.case_id
         JOIN app.cases c ON c.id = d.case_id
         WHERE d.case_id = $1 AND dv.id = $2 AND dp.page_number = $3
           AND cm.user_id = $4 AND c.status = 'active'
           AND dv.lifecycle_status = 'available'
           AND dv.malware_scan_status = 'clean'
           AND dp.processing_status = 'rendered'
           AND dp.derivative_storage_key IS NOT NULL
         LIMIT 1`,
        [request.caseId, documentVersionId.data, pageNumber, request.auth.userId]
      );
      if (!selected.rowCount) {
        sendError(response, 404, "NOT_FOUND", "The requested document page was not found.");
        return;
      }

      const page = selected.rows[0];
      const details = await storage.statObject(page.storageKey);
      if (!Number.isInteger(details.byteSize) || details.byteSize < 1 || details.byteSize > 15 * 1024 * 1024) {
        sendError(response, 404, "NOT_FOUND", "The requested document page was not found.");
        return;
      }
      const hash = createHash("sha256");
      const verifier = new Transform({
        transform(chunk, _encoding, callback) {
          hash.update(chunk);
          callback(null, chunk);
        },
        flush(callback) {
          if (hash.digest("hex") !== page.sha256) {
            callback(Object.assign(new Error("Stored page derivative failed integrity verification."), { code: "DOCUMENT_DERIVATIVE_INTEGRITY_MISMATCH" }));
            return;
          }
          callback();
        }
      });

      response.status(200);
      response.set({
        "Content-Type": "image/jpeg",
        "Content-Length": String(details.byteSize),
        "Cache-Control": "private, no-store",
        "X-Content-Type-Options": "nosniff",
        "Cross-Origin-Resource-Policy": "same-site",
        "Content-Disposition": `inline; filename="page-${pageNumber}.jpg"`
      });
      await pipeline(await storage.openReadStream(page.storageKey), verifier, response);
    } catch (error) {
      if (response.headersSent) {
        response.destroy(error);
        return;
      }
      if (error.code === "ENOENT") {
        sendError(response, 404, "NOT_FOUND", "The requested document page was not found.");
        return;
      }
      next(error);
    }
  });


  router.get("/:documentVersionId/pages/:pageNumber/thumbnail", async (request, response, next) => {
    const documentVersionId = uuid.safeParse(request.params.documentVersionId);
    const pageNumber = Number(request.params.pageNumber);
    if (!documentVersionId.success || !Number.isInteger(pageNumber) || pageNumber < 1 || pageNumber > 100) {
      sendError(response, 404, "NOT_FOUND", "The requested document page was not found.");
      return;
    }
    if (!storage) {
      sendError(response, 503, "DOCUMENT_STORAGE_UNAVAILABLE", "Private document storage is not configured.");
      return;
    }

    try {
      const selected = await pool.query(
        `SELECT dp.thumbnail_storage_key AS "storageKey",
                dp.thumbnail_sha256 AS "sha256"
         FROM app.document_pages dp
         JOIN app.document_versions dv ON dv.id = dp.document_version_id
         JOIN app.documents d ON d.id = dv.document_id
         JOIN app.case_members cm ON cm.case_id = d.case_id
         JOIN app.cases c ON c.id = d.case_id
         WHERE d.case_id = $1 AND dv.id = $2 AND dp.page_number = $3
           AND cm.user_id = $4 AND c.status = 'active'
           AND dv.lifecycle_status = 'available'
           AND dv.malware_scan_status = 'clean'
           AND dp.processing_status = 'rendered'
           AND dp.thumbnail_storage_key IS NOT NULL
         LIMIT 1`,
        [request.caseId, documentVersionId.data, pageNumber, request.auth.userId]
      );
      if (!selected.rowCount) {
        sendError(response, 404, "NOT_FOUND", "The requested document page was not found.");
        return;
      }

      const page = selected.rows[0];
      const details = await storage.statObject(page.storageKey);
      if (!Number.isInteger(details.byteSize) || details.byteSize < 1 || details.byteSize > 1024 * 1024) {
        sendError(response, 404, "NOT_FOUND", "The requested document page was not found.");
        return;
      }
      const hash = createHash("sha256");
      const verifier = new Transform({
        transform(chunk, _encoding, callback) {
          hash.update(chunk);
          callback(null, chunk);
        },
        flush(callback) {
          if (hash.digest("hex") !== page.sha256) {
            callback(Object.assign(new Error("Stored page derivative failed integrity verification."), { code: "DOCUMENT_DERIVATIVE_INTEGRITY_MISMATCH" }));
            return;
          }
          callback();
        }
      });

      response.status(200);
      response.set({
        "Content-Type": "image/jpeg",
        "Content-Length": String(details.byteSize),
        "Cache-Control": "private, no-store",
        "X-Content-Type-Options": "nosniff",
        "Cross-Origin-Resource-Policy": "same-site",
        "Content-Disposition": `inline; filename="page-${pageNumber}-thumb.jpg"`
      });
      await pipeline(await storage.openReadStream(page.storageKey), verifier, response);
    } catch (error) {
      if (response.headersSent) {
        response.destroy(error);
        return;
      }
      if (error.code === "ENOENT") {
        sendError(response, 404, "NOT_FOUND", "The requested document page was not found.");
        return;
      }
      next(error);
    }
  });

  return router;
}
