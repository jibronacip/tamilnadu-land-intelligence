BEGIN;

CREATE TABLE app.natham_investigations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    case_id UUID NOT NULL REFERENCES app.cases(id) ON DELETE CASCADE,
    created_by UUID REFERENCES app.users(id) ON DELETE SET NULL,
    title TEXT NOT NULL CHECK (length(trim(title)) BETWEEN 1 AND 160),
    issue_code TEXT NOT NULL
        CHECK (issue_code IN (
            'record_access', 'missing_holder', 'classification', 'patta_transfer',
            'survey_boundary', 'identifier_mismatch', 'public_use',
            'competing_claim', 'unknown'
        )),
    status TEXT NOT NULL
        CHECK (status IN (
            'intake_incomplete', 'evidence_collection',
            'professional_review_required', 'ready_for_human_review'
        )),
    input_snapshot JSONB NOT NULL CHECK (jsonb_typeof(input_snapshot) = 'object'),
    result_snapshot JSONB NOT NULL CHECK (jsonb_typeof(result_snapshot) = 'object'),
    revision INTEGER NOT NULL DEFAULT 1 CHECK (revision >= 1),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX natham_investigations_case_updated_idx
    ON app.natham_investigations(case_id, updated_at DESC, id);

CREATE TABLE app.natham_investigation_revisions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    investigation_id UUID NOT NULL
        REFERENCES app.natham_investigations(id) ON DELETE CASCADE,
    revision INTEGER NOT NULL CHECK (revision >= 1),
    actor_user_id UUID,
    input_snapshot JSONB NOT NULL CHECK (jsonb_typeof(input_snapshot) = 'object'),
    result_snapshot JSONB NOT NULL CHECK (jsonb_typeof(result_snapshot) = 'object'),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (investigation_id, revision)
);

CREATE INDEX natham_investigation_revisions_history_idx
    ON app.natham_investigation_revisions(investigation_id, revision DESC);

CREATE TRIGGER natham_investigations_delete_guard
    BEFORE DELETE ON app.natham_investigations
    FOR EACH ROW
    EXECUTE FUNCTION app.prevent_spatial_evidence_mutation();

CREATE TRIGGER natham_investigation_revisions_immutable
    BEFORE UPDATE OR DELETE ON app.natham_investigation_revisions
    FOR EACH ROW
    EXECUTE FUNCTION app.prevent_spatial_evidence_mutation();

COMMENT ON TABLE app.natham_investigations IS
    'Case-scoped Natham evidence triage workspaces. Snapshots are private case data, not legal conclusions.';
COMMENT ON TABLE app.natham_investigation_revisions IS
    'Append-only input/result snapshots for each Natham investigation revision. Parent-case deletion may cascade.';

COMMIT;
