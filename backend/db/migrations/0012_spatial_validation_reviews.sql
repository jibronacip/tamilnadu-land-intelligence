BEGIN;

CREATE TABLE app.spatial_validation_reports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    case_id UUID NOT NULL REFERENCES app.cases(id) ON DELETE CASCADE,
    dataset_id TEXT NOT NULL CHECK (length(trim(dataset_id)) BETWEEN 3 AND 80),
    source_sha256 CHAR(64) NOT NULL CHECK (source_sha256 ~ '^[0-9a-f]{64}$'),
    report_sha256 CHAR(64) NOT NULL CHECK (report_sha256 ~ '^[0-9a-f]{64}$'),
    outcome TEXT NOT NULL CHECK (outcome IN ('valid', 'review_required', 'blocked')),
    stage TEXT NOT NULL CHECK (stage IN ('preflight', 'topology')),
    report JSONB NOT NULL CHECK (jsonb_typeof(report) = 'object'),
    created_by UUID NOT NULL REFERENCES app.users(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (case_id, dataset_id, source_sha256)
);

CREATE INDEX spatial_validation_reports_case_created_idx
    ON app.spatial_validation_reports(case_id, created_at DESC);

CREATE TABLE app.spatial_validation_review_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    report_id UUID NOT NULL REFERENCES app.spatial_validation_reports(id) ON DELETE CASCADE,
    feature_id TEXT NOT NULL CHECK (length(trim(feature_id)) BETWEEN 1 AND 160),
    reviewer_user_id UUID NOT NULL REFERENCES app.users(id),
    decision TEXT NOT NULL CHECK (
        decision IN ('confirmed_issue', 'source_data_check', 'not_actionable', 'deferred')
    ),
    reason TEXT NOT NULL CHECK (length(trim(reason)) BETWEEN 1 AND 2000),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX spatial_validation_review_events_feature_idx
    ON app.spatial_validation_review_events(report_id, feature_id, created_at DESC);

COMMENT ON TABLE app.spatial_validation_reports IS
    'Case-scoped, geometry-free validation report snapshots. A source checksum identifies the exact dataset version.';
COMMENT ON TABLE app.spatial_validation_review_events IS
    'Append-only human review decisions for invalid geometry findings. Decisions do not modify source geometry or validation results.';

COMMIT;
