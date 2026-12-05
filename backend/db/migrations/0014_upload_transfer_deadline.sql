BEGIN;

ALTER TABLE app.document_upload_sessions
    ADD COLUMN upload_started_at TIMESTAMPTZ;

-- Give any transfer already in progress a fresh, bounded recovery window.
UPDATE app.document_upload_sessions
SET upload_started_at = now()
WHERE status = 'uploading';

ALTER TABLE app.document_upload_sessions
    ADD CONSTRAINT document_upload_sessions_upload_started_check
    CHECK ((status = 'uploading') = (upload_started_at IS NOT NULL));

COMMENT ON COLUMN app.document_upload_sessions.upload_started_at IS
    'Start time of the active streaming transfer. Used with the enforced upload deadline to distinguish in-flight transfers from abandoned sessions.';

COMMIT;
