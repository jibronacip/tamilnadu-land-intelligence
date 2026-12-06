BEGIN;

CREATE TABLE app.official_source_extraction_outbox (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    source_document_id UUID NOT NULL UNIQUE
        REFERENCES app.official_source_documents(id) ON DELETE RESTRICT,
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

CREATE INDEX official_source_extraction_claim_idx
    ON app.official_source_extraction_outbox (status, available_at, created_at)
    WHERE status IN ('pending', 'failed');

CREATE TABLE app.official_source_extraction_runs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    source_document_id UUID NOT NULL,
    source_version_id UUID NOT NULL,
    document_sha256 CHAR(64) NOT NULL CHECK (document_sha256 ~ '^[0-9a-f]{64}$'),
    text_payload_storage_key TEXT NOT NULL UNIQUE
        CHECK (text_payload_storage_key ~ '^sources/[a-z0-9][a-z0-9-]{2,79}/[a-f0-9-]{36}$'),
    text_payload_sha256 CHAR(64) NOT NULL CHECK (text_payload_sha256 ~ '^[0-9a-f]{64}$'),
    text_payload_byte_size BIGINT NOT NULL CHECK (text_payload_byte_size BETWEEN 1 AND 52428800),
    engine_name TEXT NOT NULL CHECK (length(trim(engine_name)) BETWEEN 1 AND 120),
    engine_version TEXT NOT NULL CHECK (length(trim(engine_version)) BETWEEN 1 AND 120),
    configuration JSONB NOT NULL DEFAULT '{}'::jsonb
        CHECK (jsonb_typeof(configuration) = 'object'),
    languages TEXT[] NOT NULL CHECK (
        cardinality(languages) BETWEEN 1 AND 2
        AND languages <@ ARRAY['ta', 'en']::TEXT[]
    ),
    status TEXT NOT NULL CHECK (status IN ('succeeded', 'partial')),
    page_count INTEGER NOT NULL CHECK (page_count BETWEEN 1 AND 100),
    region_count INTEGER NOT NULL CHECK (region_count BETWEEN 0 AND 5000),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    FOREIGN KEY (source_document_id, source_version_id)
        REFERENCES app.official_source_documents(id, source_version_id)
        ON DELETE RESTRICT,
    UNIQUE (id, source_document_id, source_version_id)
);

CREATE INDEX official_source_extraction_runs_document_idx
    ON app.official_source_extraction_runs (source_document_id, created_at DESC);

CREATE TABLE app.official_source_pages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    extraction_run_id UUID NOT NULL,
    source_document_id UUID NOT NULL,
    source_version_id UUID NOT NULL,
    page_number INTEGER NOT NULL CHECK (page_number BETWEEN 1 AND 100),
    source_width NUMERIC(12,3) NOT NULL CHECK (source_width > 0),
    source_height NUMERIC(12,3) NOT NULL CHECK (source_height > 0),
    dimension_unit TEXT NOT NULL CHECK (dimension_unit IN ('pdf_point', 'pixel')),
    intrinsic_rotation INTEGER NOT NULL DEFAULT 0
        CHECK (intrinsic_rotation IN (0, 90, 180, 270)),
    derivative_storage_key TEXT NOT NULL
        CHECK (derivative_storage_key LIKE 'derivatives/%'),
    derivative_sha256 CHAR(64) NOT NULL CHECK (derivative_sha256 ~ '^[0-9a-f]{64}$'),
    thumbnail_storage_key TEXT NOT NULL
        CHECK (thumbnail_storage_key LIKE 'derivatives/%'),
    thumbnail_sha256 CHAR(64) NOT NULL CHECK (thumbnail_sha256 ~ '^[0-9a-f]{64}$'),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    FOREIGN KEY (extraction_run_id, source_document_id, source_version_id)
        REFERENCES app.official_source_extraction_runs(id, source_document_id, source_version_id)
        ON DELETE RESTRICT,
    UNIQUE (source_document_id, page_number),
    UNIQUE (id, source_document_id, source_version_id)
);

CREATE INDEX official_source_pages_version_idx
    ON app.official_source_pages (source_version_id, source_document_id, page_number);

CREATE TABLE app.official_source_text_regions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    page_id UUID NOT NULL,
    source_document_id UUID NOT NULL,
    source_version_id UUID NOT NULL,
    region_index INTEGER NOT NULL CHECK (region_index BETWEEN 0 AND 4999),
    text_sha256 CHAR(64) NOT NULL CHECK (text_sha256 ~ '^[0-9a-f]{64}$'),
    language_code TEXT CHECK (language_code IS NULL OR language_code IN ('ta', 'en')),
    confidence NUMERIC(6,5) CHECK (confidence IS NULL OR confidence BETWEEN 0 AND 1),
    bbox_left NUMERIC(9,8) NOT NULL CHECK (bbox_left BETWEEN 0 AND 1),
    bbox_top NUMERIC(9,8) NOT NULL CHECK (bbox_top BETWEEN 0 AND 1),
    bbox_width NUMERIC(9,8) NOT NULL CHECK (bbox_width > 0 AND bbox_width <= 1),
    bbox_height NUMERIC(9,8) NOT NULL CHECK (bbox_height > 0 AND bbox_height <= 1),
    coordinate_frame_version TEXT NOT NULL
        CHECK (coordinate_frame_version = 'normalized-top-left-unrotated-v1'),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    FOREIGN KEY (page_id, source_document_id, source_version_id)
        REFERENCES app.official_source_pages(id, source_document_id, source_version_id)
        ON DELETE RESTRICT,
    UNIQUE (page_id, region_index)
);

CREATE INDEX official_source_text_regions_page_idx
    ON app.official_source_text_regions (page_id, region_index);
CREATE INDEX official_source_text_regions_version_idx
    ON app.official_source_text_regions (source_version_id, source_document_id);

CREATE FUNCTION app.reject_official_source_extraction_mutation()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION 'Official source extraction runs, pages and text regions are append-only'
        USING ERRCODE = '55000';
END;
$$;

CREATE TRIGGER official_source_extraction_runs_immutable
BEFORE UPDATE OR DELETE ON app.official_source_extraction_runs
FOR EACH ROW EXECUTE FUNCTION app.reject_official_source_extraction_mutation();

CREATE TRIGGER official_source_pages_immutable
BEFORE UPDATE OR DELETE ON app.official_source_pages
FOR EACH ROW EXECUTE FUNCTION app.reject_official_source_extraction_mutation();

CREATE TRIGGER official_source_text_regions_immutable
BEFORE UPDATE OR DELETE ON app.official_source_text_regions
FOR EACH ROW EXECUTE FUNCTION app.reject_official_source_extraction_mutation();


COMMIT;
