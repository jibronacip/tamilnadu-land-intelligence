BEGIN;

CREATE OR REPLACE FUNCTION app.prevent_spatial_evidence_mutation()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'UPDATE' THEN
        RAISE EXCEPTION '% is immutable; create a new evidence version instead', TG_TABLE_NAME
            USING ERRCODE = '55000';
    END IF;

    IF TG_OP = 'DELETE' AND pg_trigger_depth() <= 1 THEN
        RAISE EXCEPTION '% is immutable; delete its parent case to invoke the approved cascade', TG_TABLE_NAME
            USING ERRCODE = '55000';
    END IF;

    RETURN OLD;
END;
$$;

CREATE TRIGGER spatial_validation_reports_immutable
    BEFORE UPDATE OR DELETE ON app.spatial_validation_reports
    FOR EACH ROW
    EXECUTE FUNCTION app.prevent_spatial_evidence_mutation();

CREATE TRIGGER spatial_validation_review_events_immutable
    BEFORE UPDATE OR DELETE ON app.spatial_validation_review_events
    FOR EACH ROW
    EXECUTE FUNCTION app.prevent_spatial_evidence_mutation();

COMMENT ON FUNCTION app.prevent_spatial_evidence_mutation() IS
    'Rejects direct mutation of spatial evidence. Parent-driven foreign-key cascades remain available for approved case deletion.';

COMMIT;
