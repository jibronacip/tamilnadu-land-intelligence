BEGIN;

ALTER TABLE app.document_upload_sessions
    DROP CONSTRAINT document_upload_sessions_document_id_fkey,
    DROP CONSTRAINT document_upload_sessions_document_version_id_fkey;

ALTER TABLE app.document_upload_sessions
    ADD CONSTRAINT document_upload_sessions_document_id_fkey
        FOREIGN KEY (document_id) REFERENCES app.documents(id) ON DELETE CASCADE,
    ADD CONSTRAINT document_upload_sessions_document_version_id_fkey
        FOREIGN KEY (document_version_id) REFERENCES app.document_versions(id) ON DELETE CASCADE;

COMMENT ON TABLE app.document_upload_sessions IS
    'Idempotent, expiring reservations for streaming uploads. Completed upload sessions are removed with their document during deletion.';

COMMIT;
