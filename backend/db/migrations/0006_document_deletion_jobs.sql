BEGIN;

CREATE TABLE app.document_deletion_jobs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    case_id UUID REFERENCES app.cases(id) ON DELETE SET NULL,
    document_version_id UUID NOT NULL UNIQUE,
    requested_by UUID REFERENCES app.users(id) ON DELETE SET NULL,
    private_storage_key TEXT,
    derivative_storage_keys JSONB NOT NULL DEFAULT '[]'::jsonb
        CHECK (jsonb_typeof(derivative_storage_keys) = 'array'),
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

CREATE INDEX document_deletion_jobs_claim_idx
    ON app.document_deletion_jobs(status, available_at, created_at)
    WHERE status IN ('pending', 'failed');

CREATE INDEX document_deletion_jobs_stale_lease_idx
    ON app.document_deletion_jobs(locked_at)
    WHERE status = 'processing';

COMMENT ON TABLE app.document_deletion_jobs IS
    'Durable deletion requests. Object keys are retained only until storage and related database records are purged; completed jobs clear their keys.';
COMMENT ON COLUMN app.document_deletion_jobs.document_version_id IS
    'Historical identifier intentionally has no foreign key because successful deletion removes the source version row.';

COMMIT;
