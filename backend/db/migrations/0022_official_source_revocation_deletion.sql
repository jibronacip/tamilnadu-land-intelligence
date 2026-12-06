BEGIN;

CREATE TABLE app.official_source_deletion_jobs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    source_document_id UUID NOT NULL UNIQUE
        REFERENCES app.official_source_documents(id) ON DELETE RESTRICT,
    requested_by UUID NOT NULL REFERENCES app.users(id) ON DELETE RESTRICT,
    reason TEXT NOT NULL CHECK (length(trim(reason)) BETWEEN 1 AND 2000),
    status TEXT NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending', 'processing', 'failed', 'completed')),
    attempt_count INTEGER NOT NULL DEFAULT 0 CHECK (attempt_count >= 0),
    available_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    locked_at TIMESTAMPTZ,
    lease_token UUID,
    last_error_code TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    completed_at TIMESTAMPTZ,
    CHECK ((status = 'processing') = (lease_token IS NOT NULL))
);

CREATE INDEX official_source_deletion_claim_idx
    ON app.official_source_deletion_jobs (status, available_at, created_at)
    WHERE status IN ('pending', 'failed');

CREATE INDEX official_source_deletion_document_idx
    ON app.official_source_deletion_jobs (source_document_id, status);

COMMIT;
