const permissionDecision = `
  SELECT permission.id, permission.decision
  FROM app.official_source_permissions permission
  JOIN app.official_source_versions version
    ON version.id = permission.source_version_id
  JOIN app.official_sources source
    ON source.id = version.source_id
  WHERE source.id = $1 AND version.version_number = $2
  ORDER BY permission.created_at DESC, permission.id DESC
  LIMIT 1
`;

export async function revokeOfficialSourcePermission({
  pool,
  sourceId,
  sourceVersionNumber,
  actorUserId,
  revocationReference,
  revocationIssuer,
  revocationEvidenceSha256,
  reason
}) {
  if (!pool || !sourceId || !Number.isInteger(sourceVersionNumber) ||
      sourceVersionNumber < 1 || typeof actorUserId !== "string" ||
      !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(actorUserId) ||
      typeof revocationReference !== "string" || revocationReference.trim().length < 1 || revocationReference.trim().length > 300 ||
      typeof revocationIssuer !== "string" || revocationIssuer.trim().length < 1 || revocationIssuer.trim().length > 300 ||
      typeof revocationEvidenceSha256 !== "string" || !/^[0-9a-f]{64}$/.test(revocationEvidenceSha256) ||
      typeof reason !== "string" || reason.trim().length < 1 || reason.trim().length > 2000) {
    throw Object.assign(new Error("A valid source version, reviewer, reason and optional revocation reference are required."), {
      code: "INVALID_SOURCE_REVOCATION"
    });
  }

  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    const version = await client.query(
      `SELECT version.id AS "sourceVersionId"
       FROM app.official_sources source
       JOIN app.official_source_versions version ON version.source_id = source.id
       WHERE source.id = $1 AND version.version_number = $2 AND source.is_active = TRUE
       FOR UPDATE OF source, version`,
      [sourceId, sourceVersionNumber]
    );
    if (!version.rowCount) {
      throw Object.assign(new Error("The official source version was not found."), {
        code: "SOURCE_VERSION_NOT_FOUND"
      });
    }
    const latest = await client.query(permissionDecision, [sourceId, sourceVersionNumber]);
    if (!latest.rowCount) {
      throw Object.assign(new Error("The source version has no permission decision."), {
        code: "SOURCE_PERMISSION_NOT_FOUND"
      });
    }
    if (latest.rows[0].decision === "revoked") {
      throw Object.assign(new Error("The source permission is already revoked."), {
        code: "SOURCE_PERMISSION_ALREADY_REVOKED"
      });
    }
    if (latest.rows[0].decision !== "approved") {
      throw Object.assign(new Error("Only an approved source permission can be revoked."), {
        code: "SOURCE_PERMISSION_NOT_ACTIVE"
      });
    }

    await client.query(
      `INSERT INTO app.official_source_permissions
         (source_version_id, decision, permission_reference, permission_issuer,
          evidence_sha256, allowed_store, allowed_extract, allowed_derive,
          allowed_display, allowed_redistribute, automated_access, commercial_use,
          reviewed_by, reviewed_at, decision_reason)
       VALUES ($1, 'revoked', $2, $3, $4, FALSE, FALSE, FALSE, FALSE,
               FALSE, FALSE, FALSE, $5, now(), $6)`,
      [version.rows[0].sourceVersionId, revocationReference.trim(),
        revocationIssuer.trim(), revocationEvidenceSha256, actorUserId, reason.trim()]
    );

    const documents = await client.query(
      `SELECT id FROM app.official_source_documents
       WHERE source_version_id = $1
       ORDER BY id
       FOR UPDATE`,
      [version.rows[0].sourceVersionId]
    );
    for (const document of documents.rows) {
      await client.query(
        `UPDATE app.official_source_processing_outbox
         SET status = 'completed', locked_at = NULL, lease_token = NULL,
             completed_at = now(), last_error_code = 'PERMISSION_REVOKED'
         WHERE source_document_id = $1 AND event_type = 'scan_source_document'
           AND status IN ('pending', 'failed')`,
        [document.id]
      );
      await client.query(
        `UPDATE app.official_source_extraction_outbox
         SET status = 'completed', locked_at = NULL, lease_token = NULL,
             completed_at = now(), last_error_code = 'PERMISSION_REVOKED'
         WHERE source_document_id = $1 AND status IN ('pending', 'failed')`,
        [document.id]
      );
      await client.query(
        `INSERT INTO app.official_source_document_events
           (source_document_id, event_code, actor_user_id, safe_metadata)
         VALUES ($1, 'deletion_requested', $2, $3::jsonb)`,
        [document.id, actorUserId, JSON.stringify({
          reason: reason.trim(),
          revocationReference: revocationReference.trim(),
          revocationIssuer: revocationIssuer.trim(),
          revocationEvidenceSha256
        })]
      );
      await client.query(
        `INSERT INTO app.official_source_deletion_jobs
           (source_document_id, requested_by, reason)
         VALUES ($1, $2, $3)
         ON CONFLICT (source_document_id) DO NOTHING`,
        [document.id, actorUserId, reason.trim()]
      );
    }
    await client.query("COMMIT");
    return {
      sourceId,
      sourceVersionNumber,
      permissionDecision: "revoked",
      documentsQueuedForDeletion: documents.rowCount
    };
  } catch (error) {
    await client.query("ROLLBACK").catch(() => {});
    throw error;
  } finally {
    client.release();
  }
}
