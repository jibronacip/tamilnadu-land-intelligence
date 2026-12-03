BEGIN;

CREATE SCHEMA IF NOT EXISTS app;

CREATE TABLE app.users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    auth_issuer TEXT NOT NULL,
    auth_subject TEXT NOT NULL,
    display_name TEXT,
    preferred_language TEXT NOT NULL DEFAULT 'en'
        CHECK (preferred_language IN ('en', 'ta')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (auth_issuer, auth_subject)
);

CREATE TABLE app.cases (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_user_id UUID NOT NULL REFERENCES app.users(id),
    title TEXT NOT NULL CHECK (length(trim(title)) BETWEEN 1 AND 160),
    goal_code TEXT,
    goal_description TEXT,
    preferred_language TEXT NOT NULL DEFAULT 'en'
        CHECK (preferred_language IN ('en', 'ta')),
    status TEXT NOT NULL DEFAULT 'active'
        CHECK (status IN ('active', 'archived', 'deletion_pending', 'deleted')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    deleted_at TIMESTAMPTZ
);

CREATE TABLE app.case_members (
    case_id UUID NOT NULL REFERENCES app.cases(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES app.users(id),
    role TEXT NOT NULL CHECK (role IN ('owner', 'editor', 'reviewer', 'viewer')),
    added_by UUID REFERENCES app.users(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (case_id, user_id)
);

CREATE TABLE app.parcels (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    case_id UUID NOT NULL REFERENCES app.cases(id) ON DELETE CASCADE,
    locality_type TEXT NOT NULL DEFAULT 'unknown'
        CHECK (locality_type IN ('rural', 'urban', 'unknown')),
    district_raw TEXT,
    taluk_raw TEXT,
    revenue_village_raw TEXT,
    town_raw TEXT,
    ward_raw TEXT,
    block_raw TEXT,
    user_description TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE app.parcel_identifiers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    parcel_id UUID NOT NULL REFERENCES app.parcels(id) ON DELETE CASCADE,
    identifier_system TEXT NOT NULL
        CHECK (identifier_system IN (
            'survey_number', 'subdivision', 'old_survey_number',
            'tslr_number', 'ward_block_town_survey',
            'patta_number', 'registration_document_number', 'other'
        )),
    raw_value TEXT NOT NULL CHECK (length(trim(raw_value)) > 0),
    normalized_value TEXT,
    valid_from DATE,
    valid_to DATE,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK (valid_to IS NULL OR valid_from IS NULL OR valid_to >= valid_from)
);

CREATE TABLE app.documents (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    case_id UUID NOT NULL REFERENCES app.cases(id) ON DELETE CASCADE,
    uploaded_by UUID NOT NULL REFERENCES app.users(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE app.document_versions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    document_id UUID NOT NULL REFERENCES app.documents(id) ON DELETE CASCADE,
    version_number INTEGER NOT NULL CHECK (version_number > 0),
    original_filename TEXT NOT NULL,
    detected_media_type TEXT NOT NULL,
    byte_size BIGINT NOT NULL CHECK (byte_size > 0 AND byte_size <= 52428800),
    sha256 CHAR(64) NOT NULL CHECK (sha256 ~ '^[0-9a-f]{64}$'),
    private_storage_key TEXT NOT NULL UNIQUE,
    source_kind TEXT NOT NULL DEFAULT 'user_upload'
        CHECK (source_kind IN ('user_upload', 'official_download', 'certified_copy', 'physical_inspection', 'other')),
    malware_scan_status TEXT NOT NULL DEFAULT 'pending'
        CHECK (malware_scan_status IN ('pending', 'clean', 'rejected', 'error')),
    lifecycle_status TEXT NOT NULL DEFAULT 'quarantined'
        CHECK (lifecycle_status IN ('quarantined', 'available', 'deletion_pending', 'deleted')),
    uploaded_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (document_id, version_number)
);

CREATE TABLE app.document_pages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    document_version_id UUID NOT NULL REFERENCES app.document_versions(id) ON DELETE CASCADE,
    page_number INTEGER NOT NULL CHECK (page_number > 0),
    source_width NUMERIC(12, 3) NOT NULL CHECK (source_width > 0),
    source_height NUMERIC(12, 3) NOT NULL CHECK (source_height > 0),
    dimension_unit TEXT NOT NULL CHECK (dimension_unit IN ('pdf_point', 'pixel')),
    intrinsic_rotation SMALLINT NOT NULL DEFAULT 0
        CHECK (intrinsic_rotation IN (0, 90, 180, 270)),
    derivative_storage_key TEXT,
    derivative_sha256 CHAR(64)
        CHECK (derivative_sha256 IS NULL OR derivative_sha256 ~ '^[0-9a-f]{64}$'),
    processing_status TEXT NOT NULL DEFAULT 'pending'
        CHECK (processing_status IN ('pending', 'rendered', 'failed', 'deleted')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (document_version_id, page_number)
);

CREATE TABLE app.extraction_runs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    document_version_id UUID NOT NULL REFERENCES app.document_versions(id) ON DELETE CASCADE,
    engine_name TEXT NOT NULL,
    engine_version TEXT NOT NULL,
    configuration JSONB NOT NULL DEFAULT '{}'::jsonb,
    languages TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
    status TEXT NOT NULL DEFAULT 'queued'
        CHECK (status IN ('queued', 'running', 'succeeded', 'partial', 'failed', 'cancelled')),
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK (completed_at IS NULL OR started_at IS NULL OR completed_at >= started_at)
);

CREATE TABLE app.field_extractions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    extraction_run_id UUID NOT NULL REFERENCES app.extraction_runs(id) ON DELETE CASCADE,
    document_page_id UUID NOT NULL REFERENCES app.document_pages(id) ON DELETE CASCADE,
    field_key TEXT NOT NULL,
    raw_text TEXT NOT NULL,
    parsed_value JSONB,
    normalized_value JSONB,
    language_code TEXT,
    confidence NUMERIC(5, 4) CHECK (confidence IS NULL OR confidence BETWEEN 0 AND 1),
    bbox_left NUMERIC(8, 7),
    bbox_top NUMERIC(8, 7),
    bbox_width NUMERIC(8, 7),
    bbox_height NUMERIC(8, 7),
    coordinate_frame_version TEXT NOT NULL DEFAULT 'page-v1',
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK (
        (bbox_left IS NULL AND bbox_top IS NULL AND bbox_width IS NULL AND bbox_height IS NULL)
        OR (
            bbox_left BETWEEN 0 AND 1 AND bbox_top BETWEEN 0 AND 1
            AND bbox_width > 0 AND bbox_height > 0
            AND bbox_left + bbox_width <= 1
            AND bbox_top + bbox_height <= 1
        )
    )
);

CREATE TABLE app.field_review_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    field_extraction_id UUID NOT NULL REFERENCES app.field_extractions(id) ON DELETE CASCADE,
    reviewer_user_id UUID NOT NULL REFERENCES app.users(id),
    action TEXT NOT NULL CHECK (action IN ('confirmed', 'corrected', 'rejected', 'unreadable')),
    previous_value JSONB,
    submitted_value JSONB,
    reason TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK (action <> 'corrected' OR submitted_value IS NOT NULL)
);

CREATE TABLE app.comparison_runs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    case_id UUID NOT NULL REFERENCES app.cases(id) ON DELETE CASCADE,
    rule_set_version TEXT NOT NULL,
    input_snapshot JSONB NOT NULL,
    status TEXT NOT NULL DEFAULT 'queued'
        CHECK (status IN ('queued', 'running', 'succeeded', 'partial', 'failed')),
    created_by UUID NOT NULL REFERENCES app.users(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    completed_at TIMESTAMPTZ
);

CREATE TABLE app.comparison_findings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    comparison_run_id UUID NOT NULL REFERENCES app.comparison_runs(id) ON DELETE CASCADE,
    finding_code TEXT NOT NULL,
    workflow_priority TEXT NOT NULL DEFAULT 'normal'
        CHECK (workflow_priority IN ('low', 'normal', 'high', 'urgent')),
    outcome TEXT NOT NULL
        CHECK (outcome IN ('match', 'mismatch', 'missing', 'ambiguous', 'not_comparable', 'needs_review')),
    explanation TEXT NOT NULL,
    limitations TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE app.finding_evidence (
    finding_id UUID NOT NULL REFERENCES app.comparison_findings(id) ON DELETE CASCADE,
    field_extraction_id UUID NOT NULL REFERENCES app.field_extractions(id),
    evidence_role TEXT NOT NULL DEFAULT 'supporting'
        CHECK (evidence_role IN ('supporting', 'contradicting', 'context')),
    PRIMARY KEY (finding_id, field_extraction_id, evidence_role)
);

CREATE TABLE app.audit_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    case_id UUID REFERENCES app.cases(id) ON DELETE SET NULL,
    actor_user_id UUID REFERENCES app.users(id) ON DELETE SET NULL,
    action_code TEXT NOT NULL,
    target_type TEXT NOT NULL,
    target_id UUID,
    outcome TEXT NOT NULL DEFAULT 'success'
        CHECK (outcome IN ('success', 'denied', 'failed')),
    safe_metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX cases_owner_status_idx ON app.cases(owner_user_id, status);
CREATE INDEX case_members_user_idx ON app.case_members(user_id, case_id);
CREATE INDEX parcels_case_idx ON app.parcels(case_id);
CREATE INDEX parcel_identifiers_lookup_idx
    ON app.parcel_identifiers(identifier_system, normalized_value);
CREATE INDEX documents_case_idx ON app.documents(case_id);
CREATE INDEX document_versions_document_idx
    ON app.document_versions(document_id, version_number DESC);
CREATE INDEX document_pages_version_idx
    ON app.document_pages(document_version_id, page_number);
CREATE INDEX extraction_runs_version_idx
    ON app.extraction_runs(document_version_id, created_at DESC);
CREATE INDEX field_extractions_page_idx
    ON app.field_extractions(document_page_id, field_key);
CREATE INDEX field_review_events_field_idx
    ON app.field_review_events(field_extraction_id, created_at DESC);
CREATE INDEX comparison_runs_case_idx
    ON app.comparison_runs(case_id, created_at DESC);
CREATE INDEX comparison_findings_run_idx
    ON app.comparison_findings(comparison_run_id, outcome);
CREATE INDEX audit_events_case_time_idx
    ON app.audit_events(case_id, created_at DESC);

COMMENT ON SCHEMA app IS
    'Private application schema. Access only through an authenticated backend service.';
COMMENT ON TABLE app.document_versions IS
    'Immutable source-file versions. Store bytes in private object storage, never in the database.';
COMMENT ON TABLE app.field_extractions IS
    'Append-only OCR/extraction output. Raw text is preserved; corrections belong in field_review_events.';
COMMENT ON TABLE app.field_review_events IS
    'Append-only human review history. Never update an extraction to erase an earlier machine result.';
COMMENT ON TABLE app.comparison_findings IS
    'Evidence comparison results, not legal conclusions or title/fraud verdicts.';
COMMENT ON TABLE app.audit_events IS
    'Metadata-only audit trail. Never place document text, identity numbers, tokens or secrets in safe_metadata.';

COMMIT;
