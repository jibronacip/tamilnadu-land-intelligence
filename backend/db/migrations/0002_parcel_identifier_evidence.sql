BEGIN;

CREATE TABLE app.parcel_identifier_review_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    parcel_identifier_id UUID NOT NULL
        REFERENCES app.parcel_identifiers(id) ON DELETE CASCADE,
    reviewer_user_id UUID NOT NULL REFERENCES app.users(id),
    action TEXT NOT NULL
        CHECK (action IN ('confirmed', 'corrected', 'rejected', 'unreadable')),
    submitted_value TEXT,
    reason TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK (action <> 'corrected' OR length(trim(submitted_value)) > 0)
);

CREATE INDEX parcel_identifier_reviews_identifier_idx
    ON app.parcel_identifier_review_events(parcel_identifier_id, created_at DESC);

CREATE TABLE app.parcel_identifier_correlations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    case_id UUID NOT NULL REFERENCES app.cases(id) ON DELETE CASCADE,
    from_identifier_id UUID NOT NULL
        REFERENCES app.parcel_identifiers(id) ON DELETE CASCADE,
    to_identifier_id UUID NOT NULL
        REFERENCES app.parcel_identifiers(id) ON DELETE CASCADE,
    relation TEXT NOT NULL
        CHECK (relation IN (
            'same_as', 'split_into', 'merged_into',
            'renumbered_to', 'partial', 'uncertain'
        )),
    evidence_reference TEXT,
    evidence_summary TEXT NOT NULL
        CHECK (length(trim(evidence_summary)) BETWEEN 1 AND 2000),
    source_document_version_id UUID
        REFERENCES app.document_versions(id) ON DELETE SET NULL,
    status TEXT NOT NULL DEFAULT 'proposed'
        CHECK (status IN ('proposed', 'accepted', 'rejected', 'needs_more_evidence')),
    created_by UUID NOT NULL REFERENCES app.users(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    reviewed_by UUID REFERENCES app.users(id),
    reviewed_at TIMESTAMPTZ,
    CHECK (from_identifier_id <> to_identifier_id),
    CHECK (
        (status = 'proposed' AND reviewed_by IS NULL AND reviewed_at IS NULL)
        OR
        (status <> 'proposed' AND reviewed_by IS NOT NULL AND reviewed_at IS NOT NULL)
    )
);

CREATE INDEX parcel_identifier_correlations_case_idx
    ON app.parcel_identifier_correlations(case_id, created_at DESC);

CREATE INDEX parcel_identifier_correlations_from_idx
    ON app.parcel_identifier_correlations(from_identifier_id);

CREATE INDEX parcel_identifier_correlations_to_idx
    ON app.parcel_identifier_correlations(to_identifier_id);

CREATE TABLE app.parcel_identifier_correlation_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    correlation_id UUID NOT NULL
        REFERENCES app.parcel_identifier_correlations(id) ON DELETE CASCADE,
    reviewer_user_id UUID NOT NULL REFERENCES app.users(id),
    previous_status TEXT NOT NULL
        CHECK (previous_status IN ('proposed', 'accepted', 'rejected', 'needs_more_evidence')),
    new_status TEXT NOT NULL
        CHECK (new_status IN ('accepted', 'rejected', 'needs_more_evidence')),
    reason TEXT NOT NULL
        CHECK (length(trim(reason)) BETWEEN 1 AND 2000),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX parcel_identifier_correlation_events_idx
    ON app.parcel_identifier_correlation_events(correlation_id, created_at DESC);

COMMENT ON TABLE app.parcel_identifier_review_events IS
    'Append-only human review of parcel identifier values. Original identifier text is never overwritten.';
COMMENT ON TABLE app.parcel_identifier_correlations IS
    'Evidence-backed, case-scoped relationships between identifier records. Proposed links are not parcel identity conclusions.';
COMMENT ON TABLE app.parcel_identifier_correlation_events IS
    'Append-only decisions and review history for parcel identifier correlations.';

COMMIT;
