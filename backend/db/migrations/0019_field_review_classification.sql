BEGIN;

ALTER TABLE app.field_review_events
    ADD COLUMN field_key TEXT NOT NULL DEFAULT 'ocr_text'
        CHECK (field_key IN (
            'ocr_text', 'owner_name', 'survey_number', 'subdivision_number',
            'extent', 'document_date', 'registration_number', 'village',
            'taluk', 'district', 'patta_number', 'tslr_number'
        ));

COMMENT ON COLUMN app.field_review_events.field_key IS
    'Human-assigned semantic classification for this review event. The original OCR field key and raw text remain unchanged.';

COMMIT;
