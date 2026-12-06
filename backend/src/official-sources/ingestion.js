import { createReadStream } from "node:fs";
import { lstat, open } from "node:fs/promises";
import { randomUUID } from "node:crypto";
import { z } from "zod";

const manifestSchema = z.object({
  sourceId: z.string().regex(/^[a-z0-9][a-z0-9-]{2,79}$/),
  sourceVersionNumber: z.number().int().positive(),
  sourceDocumentUrl: z.string().url(),
  title: z.string().trim().min(1).max(300),
  documentKind: z.enum(["official_pdf", "official_scan", "official_notice", "authorized_export"]),
  accessMethod: z.enum(["manual_download", "authorized_api", "official_email", "physical_copy"]),
  permissionReference: z.string().trim().min(1).max(300),
  permissionEvidenceSha256: z.string().regex(/^[0-9a-f]{64}$/),
  acquiredBy: z.string().uuid(),
  publicationDate: z.string().date().optional()
}).strict();

const MAX_BYTES = 50 * 1024 * 1024;

export function validateOfficialSourceIngestionManifest(input) {
  const parsed = manifestSchema.safeParse(input);
  if (!parsed.success) {
    return {
      ok: false,
      code: "INVALID_MANIFEST",
      issues: parsed.error.issues.map((issue) => ({
        field: issue.path.join("."),
        code: issue.code
      }))
    };
  }
  const url = new URL(parsed.data.sourceDocumentUrl);
  if (url.protocol !== "https:" || url.username || url.password || url.hash || url.search) {
    return { ok: false, code: "UNSAFE_SOURCE_URL" };
  }
  return { ok: true, value: parsed.data };
}

export async function inspectOfficialSourceFile(filePath) {
  const details = await lstat(filePath);
  if (!details.isFile() || details.isSymbolicLink()) {
    throw Object.assign(new Error("Source document must be a regular, non-symlink file."), {
      code: "SOURCE_FILE_INVALID"
    });
  }
  if (details.size < 8 || details.size > MAX_BYTES) {
    throw Object.assign(new Error("Source document size is outside the permitted range."), {
      code: "SOURCE_FILE_SIZE_INVALID"
    });
  }

  const handle = await open(filePath, "r");
  let signature;
  try {
    const buffer = Buffer.alloc(16);
    const { bytesRead } = await handle.read(buffer, 0, buffer.length, 0);
    signature = buffer.subarray(0, bytesRead);
  } finally {
    await handle.close();
  }

  let mediaType;
  if (signature.subarray(0, 5).toString("ascii") === "%PDF-") {
    mediaType = "application/pdf";
  } else if (signature.subarray(0, 8).equals(Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]))) {
    mediaType = "image/png";
  } else if (signature[0] === 0xff && signature[1] === 0xd8 && signature[2] === 0xff) {
    mediaType = "image/jpeg";
  } else {
    throw Object.assign(new Error("Only PDF, PNG and JPEG source documents are accepted."), {
      code: "SOURCE_MEDIA_TYPE_UNSUPPORTED"
    });
  }
  return { byteSize: details.size, mediaType };
}

function sameOrigin(sourceUrl, canonicalUrl) {
  const source = new URL(sourceUrl);
  const canonical = new URL(canonicalUrl);
  return source.protocol === "https:" &&
    canonical.protocol === "https:" &&
    source.origin === canonical.origin;
}

export async function ingestOfficialSourceDocument({
  pool,
  storage,
  manifest: inputManifest,
  filePath
}) {
  const validated = validateOfficialSourceIngestionManifest(inputManifest);
  if (!validated.ok) {
    throw Object.assign(new Error("The official source ingestion manifest is invalid."), {
      code: validated.code,
      details: validated.issues ?? []
    });
  }
  if (!storage) {
    throw Object.assign(new Error("Private source storage is not configured."), {
      code: "SOURCE_STORAGE_DISABLED"
    });
  }
  const manifest = validated.value;
  const file = await inspectOfficialSourceFile(filePath);
  const client = await pool.connect();
  let storedKey = null;
  let transactionOpen = false;
  try {
    await client.query("BEGIN");
    transactionOpen = true;
    const source = await client.query(
      `SELECT s.id AS "sourceId", s.canonical_url AS "canonicalUrl",
              v.id AS "sourceVersionId", v.version_number AS "sourceVersionNumber",
              permission.id AS "permissionId",
              permission.decision,
              permission.permission_reference AS "permissionReference",
              permission.evidence_sha256 AS "permissionEvidenceSha256",
              permission.allowed_store AS "allowedStore",
              permission.allowed_extract AS "allowedExtract",
              permission.allowed_derive AS "allowedDerive",
              permission.allowed_display AS "allowedDisplay",
              permission.allowed_redistribute AS "allowedRedistribute",
              permission.automated_access AS "automatedAccess",
              permission.commercial_use AS "commercialUse",
              permission.valid_from AS "validFrom",
              permission.valid_until AS "validUntil"
       FROM app.official_sources s
       JOIN app.official_source_versions v ON v.source_id = s.id
       JOIN LATERAL (
         SELECT p.*
         FROM app.official_source_permissions p
         WHERE p.source_version_id = v.id
         ORDER BY p.created_at DESC, p.id DESC
         LIMIT 1
       ) permission ON TRUE
       WHERE s.id = $1 AND v.version_number = $2 AND s.is_active = TRUE
       FOR SHARE OF s, v`,
      [manifest.sourceId, manifest.sourceVersionNumber]
    );
    if (source.rowCount !== 1) {
      throw Object.assign(new Error("The official source version was not found."), {
        code: "SOURCE_VERSION_NOT_FOUND"
      });
    }
    const grant = source.rows[0];
    if (!sameOrigin(manifest.sourceDocumentUrl, grant.canonicalUrl)) {
      throw Object.assign(new Error("The document URL must use the registered official source origin."), {
        code: "SOURCE_URL_ORIGIN_MISMATCH"
      });
    }
    if (
      grant.decision !== "approved" ||
      !grant.allowedStore ||
      grant.permissionReference !== manifest.permissionReference ||
      grant.permissionEvidenceSha256 !== manifest.permissionEvidenceSha256
    ) {
      throw Object.assign(new Error("No current, matching permission to store this source document exists."), {
        code: "SOURCE_STORAGE_NOT_PERMITTED"
      });
    }
    const permissionDates = await client.query(
      `SELECT
         ($1::date <= CURRENT_DATE) AS "isStarted",
         ($2::date IS NULL OR $2::date >= CURRENT_DATE) AS "isCurrent"`,
      [grant.validFrom, grant.validUntil]
    );
    if (!permissionDates.rows[0].isStarted || !permissionDates.rows[0].isCurrent) {
      throw Object.assign(new Error("The source permission is not currently valid."), {
        code: "SOURCE_PERMISSION_EXPIRED"
      });
    }

    await client.query(
      "SELECT pg_advisory_xact_lock(hashtextextended($1, 0))",
      [grant.sourceVersionId]
    );
    const version = await client.query(
      `SELECT COALESCE(MAX(document_version_number), 0)::int + 1 AS "nextVersion"
       FROM app.official_source_documents
       WHERE source_version_id = $1`,
      [grant.sourceVersionId]
    );
    const documentVersionNumber = version.rows[0].nextVersion;
    storedKey = `sources/${manifest.sourceId}/${randomUUID()}`;
    const stored = await storage.putStream(storedKey, createReadStream(filePath));
    if (stored.byteSize !== file.byteSize) {
      throw Object.assign(new Error("Stored source byte count did not match the inspected file."), {
        code: "SOURCE_STORAGE_SIZE_MISMATCH"
      });
    }

    const inserted = await client.query(
      `INSERT INTO app.official_source_documents
         (source_id, source_version_id, permission_id, document_version_number,
          source_document_url, title, document_kind, access_method, media_type,
          byte_size, sha256, private_storage_key, publication_date, acquired_by)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14)
       RETURNING id, document_version_number AS "documentVersionNumber",
                 media_type AS "mediaType", byte_size AS "byteSize",
                 sha256, acquired_at AS "acquiredAt"`,
      [
        manifest.sourceId, grant.sourceVersionId, grant.permissionId,
        documentVersionNumber, manifest.sourceDocumentUrl, manifest.title,
        manifest.documentKind, manifest.accessMethod, file.mediaType,
        stored.byteSize, stored.sha256, storedKey,
        manifest.publicationDate ?? null, manifest.acquiredBy
      ]
    );
    const document = inserted.rows[0];
    await client.query(
      `INSERT INTO app.official_source_document_events
         (source_document_id, event_code, actor_user_id, safe_metadata)
       VALUES ($1, 'received_pending_scan', $2, $3::jsonb)`,
      [
        document.id,
        manifest.acquiredBy,
        JSON.stringify({
          permissionReference: grant.permissionReference,
          extractionPermitted: grant.allowedExtract,
          derivativesPermitted: grant.allowedDerive,
          displayPermitted: grant.allowedDisplay,
          redistributionPermitted: grant.allowedRedistribute,
          automatedAccessPermitted: grant.automatedAccess,
          commercialUsePermitted: grant.commercialUse,
          scanStatus: "pending",
          ingestionMode: "manual_file"
        })
      ]
    );
    await client.query(
      `INSERT INTO app.official_source_processing_outbox
         (source_document_id, event_type)
       VALUES ($1, 'scan_source_document')
       ON CONFLICT (source_document_id, event_type) DO NOTHING`,
      [document.id]
    );
    await client.query("COMMIT");
    transactionOpen = false;
    return {
      id: document.id,
      sourceId: manifest.sourceId,
      sourceVersionNumber: manifest.sourceVersionNumber,
      documentVersionNumber: document.documentVersionNumber,
      mediaType: document.mediaType,
      byteSize: document.byteSize,
      sha256: document.sha256,
      scanStatus: "pending",
      extractionPermitted: grant.allowedExtract
    };
  } catch (error) {
    if (transactionOpen) await client.query("ROLLBACK").catch(() => {});
    if (storedKey) await storage.deleteObject(storedKey).catch(() => {});
    throw error;
  } finally {
    client.release();
  }
}
