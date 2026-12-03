BEGIN;

ALTER TABLE app.document_processing_outbox
    ADD COLUMN lease_token UUID;

CREATE INDEX document_processing_outbox_stale_lease_idx
    ON app.document_processing_outbox(locked_at)
    WHERE status = 'processing';

COMMENT ON COLUMN app.document_processing_outbox.lease_token IS
    'Unique claim token. Prevents a worker whose lease expired from completing or failing a job claimed by another worker.';

COMMIT;
