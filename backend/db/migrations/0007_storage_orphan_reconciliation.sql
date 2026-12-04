BEGIN;

CREATE TABLE app.storage_orphan_cleanup_jobs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    storage_key TEXT NOT NULL UNIQUE,
    object_last_modified TIMESTAMPTZ NOT NULL,
    discovered_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    not_before TIMESTAMPTZ NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending', 'processing', 'failed', 'completed', 'skipped')),
    attempt_count INTEGER NOT NULL DEFAULT 0 CHECK (attempt_count >= 0),
    available_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    locked_at TIMESTAMPTZ,
    lease_token UUID,
    last_error_code TEXT,
    completed_at TIMESTAMPTZ,
    CHECK ((status = 'processing') = (lease_token IS NOT NULL))
);

CREATE INDEX storage_orphan_cleanup_claim_idx
    ON app.storage_orphan_cleanup_jobs(status, available_at, not_before)
    WHERE status IN ('pending', 'failed');

CREATE INDEX storage_orphan_cleanup_stale_lease_idx
    ON app.storage_orphan_cleanup_jobs(locked_at)
    WHERE status = 'processing';

CREATE TABLE app.storage_orphan_scan_state (
    id BOOLEAN PRIMARY KEY DEFAULT TRUE CHECK (id),
    prefix TEXT NOT NULL DEFAULT 'quarantine/'
        CHECK (prefix IN ('quarantine/', 'derivatives/')),
    continuation_token TEXT,
    last_completed_at TIMESTAMPTZ,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

INSERT INTO app.storage_orphan_scan_state (id) VALUES (TRUE);

COMMENT ON TABLE app.storage_orphan_cleanup_jobs IS
    'Delayed, revalidated cleanup candidates for unreferenced private storage objects. Never stores document content.';
COMMENT ON TABLE app.storage_orphan_scan_state IS
    'Checkpoint for paginated private object inventory. Contains only an opaque provider cursor.';

COMMIT;
