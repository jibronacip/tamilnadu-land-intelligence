BEGIN;

CREATE TABLE app.document_upload_sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    case_id UUID NOT NULL REFERENCES app.cases(id) ON DELETE CASCADE,
    requested_by UUID NOT NULL REFERENCES app.users(id),
    idempotency_key TEXT NOT NULL CHECK (length(idempotency_key) BETWEEN 8 AND 128),
    request_fingerprint CHAR(64) NOT NULL CHECK (request_fingerprint ~ '^[0-9a-f]{64}$'),
    original_filename TEXT NOT NULL CHECK (length(original_filename) BETWEEN 1 AND 180),
    declared_media_type TEXT NOT NULL
        CHECK (declared_media_type IN ('application/pdf', 'image/jpeg', 'image/png')),
    expected_byte_size BIGINT NOT NULL CHECK (expected_byte_size BETWEEN 1 AND 52428800),
    private_storage_key TEXT NOT NULL UNIQUE,
    status TEXT NOT NULL DEFAULT 'reserved'
        CHECK (status IN ('reserved', 'uploading', 'received', 'failed', 'expired')),
    document_id UUID REFERENCES app.documents(id) ON DELETE SET NULL,
    document_version_id UUID REFERENCES app.document_versions(id) ON DELETE SET NULL,
    expires_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    uploaded_at TIMESTAMPTZ,
    UNIQUE (case_id, requested_by, idempotency_key),
    CHECK (
      (status = 'received' AND document_id IS NOT NULL AND document_version_id IS NOT NULL AND uploaded_at IS NOT NULL)
      OR
      (status <> 'received')
    )
);

CREATE INDEX document_upload_sessions_expiry_idx
    ON app.document_upload_sessions(status, expires_at)
    WHERE status IN ('reserved', 'failed');

CREATE TABLE app.document_processing_outbox (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    case_id UUID NOT NULL REFERENCES app.cases(id) ON DELETE CASCADE,
    document_version_id UUID NOT NULL REFERENCES app.document_versions(id) ON DELETE CASCADE,
    event_type TEXT NOT NULL CHECK (event_type IN ('scan_document')),
    status TEXT NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending', 'processing', 'completed', 'failed')),
    attempt_count INTEGER NOT NULL DEFAULT 0 CHECK (attempt_count >= 0),
    available_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    locked_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    last_error_code TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (document_version_id, event_type)
);

CREATE INDEX document_processing_outbox_claim_idx
    ON app.document_processing_outbox(status, available_at, created_at)
    WHERE status IN ('pending', 'failed');

COMMENT ON TABLE app.document_upload_sessions IS
    'Idempotent, expiring reservations for streaming uploads. A reservation is not a document and contains no user file bytes.';
COMMENT ON TABLE app.document_processing_outbox IS
    'Transactional outbox for durable document scanning and processing. Pending scan means the original remains quarantined and unavailable.';

COMMIT;
