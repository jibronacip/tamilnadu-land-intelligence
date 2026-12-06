BEGIN;

ALTER TABLE app.field_review_events
    ADD CONSTRAINT field_review_events_id_field_unique
    UNIQUE (id, field_extraction_id);

CREATE TABLE app.natham_investigation_field_sources (
    investigation_id UUID NOT NULL,
    revision INTEGER NOT NULL CHECK (revision >= 1),
    field_extraction_id UUID NOT NULL
        REFERENCES app.field_extractions(id) ON DELETE CASCADE,
    review_event_id UUID NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (investigation_id, revision, field_extraction_id),
    UNIQUE (investigation_id, revision, review_event_id),
    FOREIGN KEY (review_event_id, field_extraction_id)
        REFERENCES app.field_review_events(id, field_extraction_id)
        ON DELETE CASCADE,
    FOREIGN KEY (investigation_id, revision)
        REFERENCES app.natham_investigation_revisions(investigation_id, revision)
        ON DELETE CASCADE
);

CREATE INDEX natham_investigation_field_sources_field_idx
    ON app.natham_investigation_field_sources(field_extraction_id);

CREATE TRIGGER field_review_events_immutable
    BEFORE UPDATE OR DELETE ON app.field_review_events
    FOR EACH ROW
    EXECUTE FUNCTION app.prevent_spatial_evidence_mutation();

CREATE TRIGGER natham_investigation_field_sources_immutable
    BEFORE UPDATE OR DELETE ON app.natham_investigation_field_sources
    FOR EACH ROW
    EXECUTE FUNCTION app.prevent_spatial_evidence_mutation();

COMMENT ON TABLE app.natham_investigation_field_sources IS
    'Append-only links from a Natham investigation revision to the exact human-reviewed OCR field event. Source deletion cascades remove links without copying document text into investigation snapshots.';

COMMIT;
