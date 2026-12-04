BEGIN;

CREATE TABLE app.case_deletion_jobs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    case_id UUID NOT NULL UNIQUE,
    requested_by UUID REFERENCES app.users(id) ON DELETE SET NULL,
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

CREATE INDEX case_deletion_jobs_claim_idx
    ON app.case_deletion_jobs(status, available_at, created_at)
    WHERE status IN ('pending', 'failed');

CREATE INDEX case_deletion_jobs_stale_lease_idx
    ON app.case_deletion_jobs(locked_at)
    WHERE status = 'processing';

COMMENT ON TABLE app.case_deletion_jobs IS
    'Durable case deletion requests. case_id is historical and intentionally has no foreign key so the job survives deletion of the case row.';

COMMIT;
