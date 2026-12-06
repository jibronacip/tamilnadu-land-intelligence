BEGIN;

ALTER TABLE app.document_processing_outbox
    DROP CONSTRAINT document_processing_outbox_event_type_check;

ALTER TABLE app.document_processing_outbox
    ADD CONSTRAINT document_processing_outbox_event_type_check
    CHECK (event_type IN ('scan_document', 'process_document_ocr'));

ALTER TABLE app.document_versions
    ADD COLUMN ocr_processing_status TEXT NOT NULL DEFAULT 'pending'
        CHECK (ocr_processing_status IN (
            'pending', 'queued', 'processing', 'succeeded', 'partial', 'failed', 'skipped'
        )),
    ADD COLUMN ocr_last_error_code TEXT
        CHECK (ocr_last_error_code IS NULL OR ocr_last_error_code ~ '^[A-Z0-9_]{1,64}$'),
    ADD COLUMN ocr_completed_at TIMESTAMPTZ;

CREATE INDEX document_ocr_queue_claim_idx
    ON app.document_processing_outbox(status, available_at, created_at)
    WHERE event_type = 'process_document_ocr' AND status IN ('pending', 'failed');

-- Existing malware-clean documents are eligible for the new OCR queue too.
INSERT INTO app.document_processing_outbox (case_id, document_version_id, event_type)
SELECT d.case_id, dv.id, 'process_document_ocr'
FROM app.documents d
JOIN app.document_versions dv ON dv.document_id = d.id
WHERE dv.malware_scan_status = 'clean'
  AND dv.lifecycle_status = 'available'
ON CONFLICT (document_version_id, event_type) DO NOTHING;

UPDATE app.document_versions dv
SET ocr_processing_status = 'queued'
WHERE dv.malware_scan_status = 'clean'
  AND dv.lifecycle_status = 'available'
  AND EXISTS (
      SELECT 1
      FROM app.document_processing_outbox outbox
      WHERE outbox.document_version_id = dv.id
        AND outbox.event_type = 'process_document_ocr'
        AND outbox.status IN ('pending', 'failed', 'processing')
  );

COMMENT ON COLUMN app.document_versions.ocr_processing_status IS
    'OCR pipeline state. It records processing only, never a title, ownership or legal conclusion.';

COMMENT ON COLUMN app.document_versions.ocr_last_error_code IS
    'Safe machine-readable OCR processing failure code. Never store OCR text or document contents here.';

COMMENT ON TABLE app.document_processing_outbox IS
    'Transactional outbox for malware scanning and source-linked OCR processing.';

COMMIT;
