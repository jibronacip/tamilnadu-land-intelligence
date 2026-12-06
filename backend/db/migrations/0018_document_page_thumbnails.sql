BEGIN;

ALTER TABLE app.document_pages
    ADD COLUMN thumbnail_storage_key TEXT,
    ADD COLUMN thumbnail_sha256 CHAR(64)
        CHECK (thumbnail_sha256 IS NULL OR thumbnail_sha256 ~ '^[0-9a-f]{64}$');

ALTER TABLE app.document_pages
    ADD CONSTRAINT document_pages_thumbnail_pair_check
    CHECK (
        (thumbnail_storage_key IS NULL AND thumbnail_sha256 IS NULL)
        OR
        (thumbnail_storage_key IS NOT NULL AND thumbnail_sha256 IS NOT NULL)
    );

COMMENT ON COLUMN app.document_pages.thumbnail_storage_key IS
    'Private, bounded JPEG thumbnail derivative used only for authenticated page navigation.';
COMMENT ON COLUMN app.document_pages.thumbnail_sha256 IS
    'SHA-256 digest of the private page thumbnail derivative.';

COMMIT;
