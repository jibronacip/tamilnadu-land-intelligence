BEGIN;

ALTER TABLE app.parcel_identifier_review_events
    ADD COLUMN source_document_version_id UUID
        REFERENCES app.document_versions(id) ON DELETE SET NULL,
    ADD COLUMN source_document_page_id UUID
        REFERENCES app.document_pages(id) ON DELETE SET NULL,
    ADD COLUMN source_field_extraction_id UUID
        REFERENCES app.field_extractions(id) ON DELETE SET NULL;

CREATE INDEX parcel_identifier_reviews_source_version_idx
    ON app.parcel_identifier_review_events(source_document_version_id)
    WHERE source_document_version_id IS NOT NULL;

CREATE INDEX parcel_identifier_reviews_source_page_idx
    ON app.parcel_identifier_review_events(source_document_page_id)
    WHERE source_document_page_id IS NOT NULL;

CREATE INDEX parcel_identifier_reviews_source_field_idx
    ON app.parcel_identifier_review_events(source_field_extraction_id)
    WHERE source_field_extraction_id IS NOT NULL;

COMMENT ON COLUMN app.parcel_identifier_review_events.source_document_version_id IS
    'Optional source document version supporting this review decision.';
COMMENT ON COLUMN app.parcel_identifier_review_events.source_document_page_id IS
    'Optional exact source page. The API verifies it belongs to the cited version.';
COMMENT ON COLUMN app.parcel_identifier_review_events.source_field_extraction_id IS
    'Optional OCR field supporting this review. The API verifies its source version and page.';

COMMIT;
