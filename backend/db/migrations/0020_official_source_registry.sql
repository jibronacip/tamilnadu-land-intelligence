BEGIN;

CREATE TABLE app.official_sources (
    id TEXT PRIMARY KEY CHECK (id ~ '^[a-z0-9][a-z0-9-]{2,79}$'),
    canonical_url TEXT NOT NULL CHECK (canonical_url ~ '^https://'),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE app.official_source_versions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    source_id TEXT NOT NULL REFERENCES app.official_sources(id) ON DELETE RESTRICT,
    version_number INTEGER NOT NULL CHECK (version_number > 0),
    source_type TEXT NOT NULL CHECK (source_type IN (
        'official_portal', 'service_catalogue', 'act', 'department_guidance', 'announcement'
    )),
    category TEXT NOT NULL CHECK (category IN (
        'land_records', 'citizen_services', 'law', 'guidance'
    )),
    authority_en TEXT NOT NULL CHECK (length(trim(authority_en)) BETWEEN 1 AND 300),
    authority_ta TEXT NOT NULL CHECK (length(trim(authority_ta)) BETWEEN 1 AND 300),
    title_en TEXT NOT NULL CHECK (length(trim(title_en)) BETWEEN 1 AND 300),
    title_ta TEXT NOT NULL CHECK (length(trim(title_ta)) BETWEEN 1 AND 300),
    summary_en TEXT NOT NULL CHECK (length(trim(summary_en)) BETWEEN 1 AND 2000),
    summary_ta TEXT NOT NULL CHECK (length(trim(summary_ta)) BETWEEN 1 AND 2000),
    caution_en TEXT NOT NULL CHECK (length(trim(caution_en)) BETWEEN 1 AND 2000),
    caution_ta TEXT NOT NULL CHECK (length(trim(caution_ta)) BETWEEN 1 AND 2000),
    jurisdiction TEXT NOT NULL DEFAULT 'Tamil Nadu, India',
    publication_date DATE,
    checked_at DATE NOT NULL,
    search_terms TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
    content_sha256 CHAR(64) CHECK (content_sha256 IS NULL OR content_sha256 ~ '^[0-9a-f]{64}$'),
    content_status TEXT NOT NULL DEFAULT 'metadata_only'
        CHECK (content_status IN ('metadata_only', 'ingested', 'review_required', 'superseded')),
    metadata JSONB NOT NULL DEFAULT '{}'::jsonb CHECK (jsonb_typeof(metadata) = 'object'),
    created_by UUID REFERENCES app.users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (source_id, version_number)
);

CREATE INDEX official_source_versions_lookup_idx
    ON app.official_source_versions (source_id, version_number DESC);
CREATE INDEX official_source_versions_category_idx
    ON app.official_source_versions (category, source_id, version_number DESC);

CREATE FUNCTION app.reject_official_source_version_mutation()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION 'Official source versions are immutable; insert a new version instead'
        USING ERRCODE = '55000';
END;
$$;

CREATE TRIGGER official_source_versions_immutable
BEFORE UPDATE OR DELETE ON app.official_source_versions
FOR EACH ROW EXECUTE FUNCTION app.reject_official_source_version_mutation();

CREATE FUNCTION app.reject_official_source_identity_mutation()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.id <> OLD.id OR NEW.canonical_url <> OLD.canonical_url OR NEW.created_at <> OLD.created_at THEN
        RAISE EXCEPTION 'Official source identity and canonical URL are immutable'
            USING ERRCODE = '55000';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER official_sources_identity_immutable
BEFORE UPDATE ON app.official_sources
FOR EACH ROW EXECUTE FUNCTION app.reject_official_source_identity_mutation();

INSERT INTO app.official_sources (id, canonical_url) VALUES
('tn-land-eservices', 'https://eservices.tn.gov.in/eservicesnew/'),
('tamilnilam-citizen', 'https://tamilnilam.tn.gov.in/citizen'),
('esevai-service-list', 'https://tnesevai.tn.gov.in/citizen/EsevaiServiceList.html'),
('cla-patta-transfer', 'https://cla.tn.gov.in/patta_transfer.html'),
('patta-passbook-act', 'https://www.indiacode.nic.in/handle/123456789/16934'),
('ilr-launch', 'https://tn.nic.in/event/additional-land-records-services-launch-by-honourable-minister-for-revenue-and-disaster-management-tamil-nadu/')
ON CONFLICT (id) DO NOTHING;

INSERT INTO app.official_source_versions (
    source_id, version_number, source_type, category,
    authority_en, authority_ta, title_en, title_ta,
    summary_en, summary_ta, caution_en, caution_ta,
    publication_date, checked_at, search_terms, metadata
) VALUES
(
'tn-land-eservices', 1, 'official_portal', 'land_records',
'Government of Tamil Nadu · e-Governance', 'தமிழ்நாடு அரசு · மின் ஆளுமை',
'Tamil Nadu land e-Services', 'தமிழ்நாடு நிலம் மின் சேவைகள்',
'Official entry point for Patta, Chitta, A-Register, FMB, TSLR and record verification services.',
'பட்டா, சிட்டா, A-Register, FMB, TSLR மற்றும் பதிவுச் சரிபார்ப்பு சேவைகளுக்கான அதிகாரப்பூர்வ தளம்.',
'Check the parcel, land category, record date and issuing authority on the live service. A portal result is not a title certificate.',
'நேரடி சேவையில் நிலம், வகை, பதிவு தேதி மற்றும் வழங்கிய அதிகாரியைச் சரிபார்க்கவும். இணையதளப் பதிவு உரிமைச் சான்றிதழ் அல்ல.',
NULL, '2026-12-06', ARRAY['patta','chitta','a-register','fmb','tslr','poramboke','பட்டா','சிட்டா'], '{}'::jsonb
),
(
'tamilnilam-citizen', 1, 'official_portal', 'land_records',
'Government of Tamil Nadu · Revenue Department', 'தமிழ்நாடு அரசு · வருவாய்த் துறை',
'Tamil Nilam citizen portal', 'தமிழ்நிலம் குடிமக்கள் தளம்',
'Citizen-facing land record and Patta Transfer History services.',
'குடிமக்களுக்கான நிலப் பதிவு மற்றும் பட்டா மாற்ற வரலாறு சேவைகள்.',
'The 4 March 2026 announcement describes online private-land transfers from 2016 onwards. Do not assume every parcel or older transaction is covered.',
'4 மார்ச் 2026 அறிவிப்பு 2016 முதல் ஆன்லைன் தனியார் நிலப் பட்டா மாற்றங்களை குறிப்பிடுகிறது. எல்லா நிலங்களும் பழைய பரிவர்த்தனைகளும் உள்ளடங்கும் எனக் கருத வேண்டாம்.',
'2026-03-04', '2026-12-06', ARRAY['patta transfer','history','mutation','தமிழ்நிலம்','பட்டா மாற்றம்'], '{}'::jsonb
),
(
'esevai-service-list', 1, 'service_catalogue', 'citizen_services',
'Tamil Nadu e-Governance Agency', 'தமிழ்நாடு மின் ஆளுமை முகமை',
'e-Sevai land service catalogue', 'இ-சேவை நிலச் சேவை பட்டியல்',
'Lists REV-501 full-field Patta transfer, REV-502 joint Patta transfer, REV-503 subdivision, REV-702 A-Register extract and REV-703 Chitta extract.',
'REV-501 முழுப் புல பட்டா மாற்றம், REV-502 கூட்டு பட்டா மாற்றம், REV-503 உட்பிரிவு, REV-702 A-Register மற்றும் REV-703 சிட்டா சுருக்கங்களை பட்டியலிடுகிறது.',
'Catalogue entries do not confirm eligibility, current fees, required documents or processing time. Recheck the live service before applying.',
'சேவைப் பட்டியல் தகுதி, தற்போதைய கட்டணம், தேவையான ஆவணங்கள் அல்லது காலக்கெடுவை உறுதி செய்யாது. விண்ணப்பிக்கும் முன் நேரடி சேவையை மீண்டும் சரிபார்க்கவும்.',
NULL, '2026-12-06', ARRAY['rev-501','rev-502','rev-503','rev-702','rev-703','application','fee','இ-சேவை'], '{}'::jsonb
),
(
'cla-patta-transfer', 1, 'department_guidance', 'guidance',
'Commissionerate of Land Administration, Tamil Nadu', 'தமிழ்நாடு நில நிர்வாக ஆணையரகம்',
'Commissionerate of Land Administration · Patta transfer', 'நில நிர்வாக ஆணையரகம் · பட்டா மாற்றம்',
'Department guidance about Patta transfer and related revenue administration.',
'பட்டா மாற்றம் மற்றும் தொடர்புடைய வருவாய் நிர்வாகம் குறித்த துறை வழிகாட்டுதல்.',
'The page refers to older Government Orders and later changes. Do not rely on its historical timelines or appeal ladder without checking current orders and delegated powers.',
'இந்தப் பக்கம் பழைய அரசாணைகளையும் பின்னர் செய்யப்பட்ட மாற்றங்களையும் குறிப்பிடுகிறது. தற்போதைய அரசாணைகள் மற்றும் அதிகாரப் பகிர்வைச் சரிபார்க்காமல் பழைய காலக்கெடு அல்லது மேல்முறையீட்டு முறையைப் பின்பற்ற வேண்டாம்.',
NULL, '2026-12-06', ARRAY['patta transfer','appeal','revision','tahsildar','பட்டா மாற்றம்','மேல்முறையீடு'], '{}'::jsonb
),
(
'patta-passbook-act', 1, 'act', 'law',
'India Code · Government of India', 'இந்தியா கோடு · இந்திய அரசு',
'Tamil Nadu Patta Pass Book Act, 1983', 'தமிழ்நாடு பட்டா புத்தகச் சட்டம், 1983',
'Official Act record and scanned statutory text for the Tamil Nadu Patta Pass Book Act.',
'தமிழ்நாடு பட்டா புத்தகச் சட்டத்தின் அதிகாரப்பூர்வ பதிவு மற்றும் சட்ட உரையின் ஸ்கேன்.',
'Read the official scan and check amendments, rules and current commencement before relying on a provision. OCR text is not a substitute for the scan.',
'ஒரு பிரிவை நம்புவதற்கு முன் அதிகாரப்பூர்வ ஸ்கேன், திருத்தங்கள், விதிகள் மற்றும் அமலாக்க நிலையைச் சரிபார்க்கவும். OCR உரை ஸ்கேனுக்கு மாற்றாகாது.',
'1986-01-24', '2026-12-06', ARRAY['act','statute','section','patta pass book','சட்டம்','பிரிவு'], '{"actNumber":"4","actYear":1986}'::jsonb
),
(
'ilr-launch', 1, 'announcement', 'guidance',
'National Informatics Centre · Tamil Nadu', 'தேசிய தகவலியல் மையம் · தமிழ்நாடு',
'Integrated Land Record service announcement', 'ஒருங்கிணைந்த நிலப் பதிவு சேவை அறிவிப்பு',
'The 4 March 2026 announcement describes ILR as combining textual Record of Rights, FMB/maps and Chitta.',
'4 மார்ச் 2026 அறிவிப்பு, உரிமைப் பதிவு உரை, FMB/வரைபடங்கள் மற்றும் சிட்டா ஆகியவற்றை ILR ஒருங்கிணைப்பதாகக் குறிப்பிடுகிறது.',
'This is a launch announcement, not proof that a particular parcel is covered or that every component is current. Inspect the live record and its date.',
'இது சேவை தொடக்க அறிவிப்பு மட்டுமே. குறிப்பிட்ட நிலம் உள்ளடங்குகிறது அல்லது எல்லா பகுதிகளும் புதுப்பிக்கப்பட்டுள்ளன என்பதற்கான சான்றல்ல. நேரடி பதிவையும் அதன் தேதியையும் பார்க்கவும்.',
'2026-03-04', '2026-12-06', ARRAY['integrated land record','ilr','fmb','chitta','record of rights','ஒருங்கிணைந்த நிலப் பதிவு'], '{}'::jsonb
)
ON CONFLICT (source_id, version_number) DO NOTHING;

COMMIT;
