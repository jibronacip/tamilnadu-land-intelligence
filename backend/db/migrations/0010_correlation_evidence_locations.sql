BEGIN;

ALTER TABLE app.parcel_identifier_correlations
    ADD COLUMN source_document_page_id UUID
        REFERENCES app.document_pages(id) ON DELETE SET NULL,
    ADD COLUMN source_field_extraction_id UUID
        REFERENCES app.field_extractions(id) ON DELETE SET NULL;

CREATE INDEX parcel_identifier_correlations_source_page_idx
    ON app.parcel_identifier_correlations(source_document_page_id)
    WHERE source_document_page_id IS NOT NULL;

CREATE INDEX parcel_identifier_correlations_source_field_idx
    ON app.parcel_identifier_correlations(source_field_extraction_id)
    WHERE source_field_extraction_id IS NOT NULL;

COMMENT ON COLUMN app.parcel_identifier_correlations.source_document_page_id IS
    'Optional exact page containing the cited evidence. Null after source-page deletion.';
COMMENT ON COLUMN app.parcel_identifier_correlations.source_field_extraction_id IS
    'Optional extracted field supporting the relationship. This is provenance, not proof of parcel identity.';

COMMIT;
