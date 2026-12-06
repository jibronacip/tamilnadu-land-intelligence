BEGIN;

ALTER TABLE app.official_source_versions
    ADD CONSTRAINT official_source_versions_source_id_unique UNIQUE (source_id, id);

CREATE TABLE app.official_source_permissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    source_version_id UUID NOT NULL
        REFERENCES app.official_source_versions(id) ON DELETE RESTRICT,
    decision TEXT NOT NULL CHECK (decision IN (
        'link_only', 'permission_pending', 'approved', 'denied', 'revoked'
    )),
    permission_reference TEXT,
    permission_issuer TEXT,
    evidence_sha256 CHAR(64)
        CHECK (evidence_sha256 IS NULL OR evidence_sha256 ~ '^[0-9a-f]{64}$'),
    allowed_store BOOLEAN NOT NULL DEFAULT FALSE,
    allowed_extract BOOLEAN NOT NULL DEFAULT FALSE,
    allowed_derive BOOLEAN NOT NULL DEFAULT FALSE,
    allowed_display BOOLEAN NOT NULL DEFAULT FALSE,
    allowed_redistribute BOOLEAN NOT NULL DEFAULT FALSE,
    automated_access BOOLEAN NOT NULL DEFAULT FALSE,
    commercial_use BOOLEAN NOT NULL DEFAULT FALSE,
    valid_from DATE,
    valid_until DATE,
    reviewed_by UUID REFERENCES app.users(id) ON DELETE RESTRICT,
    reviewed_at TIMESTAMPTZ,
    decision_reason TEXT NOT NULL CHECK (length(trim(decision_reason)) BETWEEN 1 AND 2000),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (id, source_version_id),
    CHECK (valid_until IS NULL OR valid_from IS NULL OR valid_until >= valid_from),
    CHECK (
        decision <> 'approved'
        OR (
            permission_reference IS NOT NULL
            AND permission_issuer IS NOT NULL
            AND evidence_sha256 IS NOT NULL
            AND reviewed_by IS NOT NULL
            AND reviewed_at IS NOT NULL
            AND valid_from IS NOT NULL
            AND (
                allowed_store OR allowed_extract OR allowed_derive
                OR allowed_display OR allowed_redistribute OR automated_access
            )
        )
    )
);

CREATE INDEX official_source_permissions_version_idx
    ON app.official_source_permissions (source_version_id, created_at DESC, id DESC);

CREATE TABLE app.official_source_documents (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    source_id TEXT NOT NULL REFERENCES app.official_sources(id) ON DELETE RESTRICT,
    source_version_id UUID NOT NULL
        REFERENCES app.official_source_versions(id) ON DELETE RESTRICT,
    permission_id UUID NOT NULL,
    document_version_number INTEGER NOT NULL CHECK (document_version_number > 0),
    source_document_url TEXT NOT NULL CHECK (source_document_url ~ '^https://'),
    title TEXT NOT NULL CHECK (length(trim(title)) BETWEEN 1 AND 300),
    document_kind TEXT NOT NULL CHECK (document_kind IN (
        'official_pdf', 'official_scan', 'official_notice', 'authorized_export'
    )),
    access_method TEXT NOT NULL CHECK (access_method IN (
        'manual_download', 'authorized_api', 'official_email', 'physical_copy'
    )),
    media_type TEXT NOT NULL CHECK (media_type IN (
        'application/pdf', 'image/png', 'image/jpeg'
    )),
    byte_size BIGINT NOT NULL CHECK (byte_size > 0 AND byte_size <= 52428800),
    sha256 CHAR(64) NOT NULL CHECK (sha256 ~ '^[0-9a-f]{64}$'),
    private_storage_key TEXT NOT NULL UNIQUE
        CHECK (private_storage_key ~ '^sources/[a-z0-9][a-z0-9-]{2,79}/[a-f0-9-]{36}$'),
    publication_date DATE,
    acquired_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    acquired_by UUID NOT NULL REFERENCES app.users(id) ON DELETE RESTRICT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (source_version_id, document_version_number),
    UNIQUE (source_version_id, sha256),
    UNIQUE (id, source_version_id),
    FOREIGN KEY (permission_id, source_version_id)
        REFERENCES app.official_source_permissions(id, source_version_id)
        ON DELETE RESTRICT,
    FOREIGN KEY (source_id, source_version_id)
        REFERENCES app.official_source_versions(source_id, id)
        ON DELETE RESTRICT
);

CREATE INDEX official_source_documents_source_idx
    ON app.official_source_documents (source_id, source_version_id, document_version_number DESC);

CREATE TABLE app.official_source_document_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    source_document_id UUID NOT NULL
        REFERENCES app.official_source_documents(id) ON DELETE RESTRICT,
    event_code TEXT NOT NULL CHECK (event_code IN (
        'received_pending_scan', 'scan_clean', 'scan_rejected', 'scan_error',
        'extraction_queued', 'extraction_succeeded', 'extraction_failed',
        'review_approved', 'review_rejected', 'superseded',
        'deletion_requested', 'deleted'
    )),
    actor_user_id UUID REFERENCES app.users(id) ON DELETE RESTRICT,
    safe_metadata JSONB NOT NULL DEFAULT '{}'::jsonb
        CHECK (jsonb_typeof(safe_metadata) = 'object'),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX official_source_document_events_latest_idx
    ON app.official_source_document_events (source_document_id, created_at DESC, id DESC);

CREATE TABLE app.official_source_processing_outbox (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    source_document_id UUID NOT NULL REFERENCES app.official_source_documents(id) ON DELETE RESTRICT,
    event_type TEXT NOT NULL CHECK (event_type IN ('scan_source_document')),
    status TEXT NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending', 'processing', 'failed', 'completed')),
    attempt_count INTEGER NOT NULL DEFAULT 0 CHECK (attempt_count >= 0),
    available_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    locked_at TIMESTAMPTZ,
    lease_token UUID,
    last_error_code TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    completed_at TIMESTAMPTZ,
    UNIQUE (source_document_id, event_type),
    CHECK ((status = 'processing') = (lease_token IS NOT NULL))
);

CREATE INDEX official_source_processing_claim_idx
    ON app.official_source_processing_outbox (status, available_at, created_at)
    WHERE status IN ('pending', 'failed');

CREATE FUNCTION app.reject_official_source_ingestion_mutation()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION 'Official source permission, document and event records are append-only'
        USING ERRCODE = '55000';
END;
$$;

CREATE TRIGGER official_source_permissions_immutable
BEFORE UPDATE OR DELETE ON app.official_source_permissions
FOR EACH ROW EXECUTE FUNCTION app.reject_official_source_ingestion_mutation();

CREATE TRIGGER official_source_documents_immutable
BEFORE UPDATE OR DELETE ON app.official_source_documents
FOR EACH ROW EXECUTE FUNCTION app.reject_official_source_ingestion_mutation();

CREATE TRIGGER official_source_document_events_immutable
BEFORE UPDATE OR DELETE ON app.official_source_document_events
FOR EACH ROW EXECUTE FUNCTION app.reject_official_source_ingestion_mutation();

INSERT INTO app.official_source_permissions (
    source_version_id, decision, decision_reason
)
SELECT id, 'link_only',
       'No explicit permission for private storage, extraction, derivative creation, display or redistribution is recorded. Link to the publisher only.'
FROM app.official_source_versions
ON CONFLICT DO NOTHING;

ALTER TABLE app.storage_orphan_scan_state
    DROP CONSTRAINT IF EXISTS storage_orphan_scan_state_prefix_check;
ALTER TABLE app.storage_orphan_scan_state
    ADD CONSTRAINT storage_orphan_scan_state_prefix_check
    CHECK (prefix IN ('quarantine/', 'derivatives/', 'sources/'));

COMMIT;
