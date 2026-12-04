# Spatial Data Access Assessment: Tamil Nadu

- Research date: 4 December 2026
- Status: Initial official-source assessment. No government dataset has been downloaded, copied or ingested.
- Product context: Tamil Nadu Land Intelligence is intended to become a commercial citizen-facing product. Government data terms therefore matter before technical integration.

## Executive findings

1. TNGIS publishes GIS services and describes WMS, WFS and API integration. It also states that data ownership remains with the contributing departments.
2. TNGIS terms state that GIS data is informational, not for legal use, and that commercial use requires prior approval from TNeGA. Sharing or publishing downloaded data also requires prior approval from the relevant data owner and TNGIS/TNeGA.
3. TNGIS says generic APIs are available to the public and departments, while specific APIs for department applications require approval. API documentation is not equivalent to a commercial-use license.
4. Tamil Nadu NIC describes Tamil Nilam as the state's authoritative land-record data source and describes spatial map georeferencing through Collabland and textual data through Tamil Nilam APIs. This is an architecture description, not an API contract or third-party access grant.
5. Tamil Nadu's 2025-26 IT Policy describes a substantial TNGIS layer catalogue and a subset of downloadable layers. It does not override the TNGIS terms or prove that parcel-level cadastral data is available for commercial reuse.
6. DILRMP's public reporting has multiple versions. Older district tables report map digitisation, but digitisation does not prove georeferencing, RoR linkage, currentness, parcel-level coverage or permission to reuse.
7. No government cadastral geometry will enter the product until the relevant data owner confirms permitted access, commercial processing, derivative creation, storage, display, caching, redistribution and retention in writing.

## Source-by-source assessment

| Source | What official material says | Product use at this stage |
| --- | --- | --- |
| TNGIS portal | More than 100 spatial layers are described; standard WMS/WFS/API protocols are supported | Discovery and technical evaluation only |
| TNGIS FAQ and terms | Downloadable layers are listed in a portal section; registration is required to browse; sharing requires prior approval; commercial use requires TNeGA approval | Do not use in commercial production without written approval |
| TNGIS API page | Generic APIs are described; some specific APIs require approval; the page warns about possible unverified mapping | No production integration until API contract, data authority and rights are confirmed |
| Tamil Nilam / Collabland | NIC describes textual and spatial systems and API-based georeferencing | Treat as government-operated systems, not open public APIs |
| Integrated Land Record (ILR) | Government announcement describes a document combining textual RoR, FMB/maps and Chitta | Citizen workflow reference; no bulk ingestion or API right inferred |
| TNGLMS | Portal describes phased integration across RoR, cadastral maps, registration, encumbrance, property tax and court systems | Monitor as a future ecosystem source; verify each live connector |
| DILRMP MIS | Publishes progress on digitisation, georeferencing, RoR linkage and ULPIN | Coverage research only; not a geometry download source or license |

## Chengalpattu and Tambaram pilot relevance

DILRMP's older public district table reports 168,930 cadastral maps/FMBs/Tippans digitized out of 168,930 for Chengalpattu, and 640 villages in its district row. This is a reported programme-progress snapshot, not a guarantee that each record is georeferenced, linked to a current RoR, accessible, accurate or reusable. The legacy MIS page now redirects to the newer MIS login, so current district figures must be rechecked in MIS 4.0 before product planning.

The district administration separately publishes urban survey-correlation statements for Tambaram and Pallavaram wards. These are useful document-level sources for testing old-to-new survey-number lineage. They are not a substitute for parcel geometry and must be inspected row-by-row with the relevant ward and source page.

Use the [TNGIS spatial data access request template](templates/tngis-spatial-data-access-request.md) to seek written permission. It is a draft only and has not been sent.

## Permission checklist

Obtain a written response from TNeGA and the relevant data-owning department covering each item separately:

- Dataset name, custodian and official version.
- Coverage, scale, coordinate reference system, metadata and positional accuracy.
- Whether API/WMS/WFS access is permitted for a private commercial application.
- Whether automated queries, bulk download and scheduled refresh are permitted.
- Whether storage of raw data and derivatives is permitted, and for how long.
- Whether geometry transformations, validation, indexing and derived analytics are permitted.
- Whether display in a paid product is permitted.
- Whether caching, offline use and tile generation are permitted.
- Whether any attributes must be suppressed or generalized.
- Whether results, screenshots, extracts or exports may be shared with users.
- Attribution, disclaimer, fee, rate limit, security and audit requirements.
- Revocation, update notification, correction and deletion requirements.
- Whether the permission covers the contributing department's data or only TNGIS-hosted access.

Do not infer that permission to view, download or call an API includes permission to store, transform, display commercially or redistribute the result.

## Technical integration rules

- Keep a source adapter boundary. TNGIS, Tamil Nilam, Collabland, TNGLMS and user-provided records must remain separate connectors with their own permissions and schemas.
- Do not scrape login-only portals or reverse-engineer undocumented endpoints.
- Do not use API keys, browser cookies or personal credentials belonging to a citizen or government employee.
- Capture source authority, source title, stable record reference, accessed timestamp, dataset publication/effective date, CRS, license/permission reference, checksum and transformation history.
- Store source files and approved derivatives separately. Never overwrite an original map or source response.
- Treat missing geometry as unknown, not as evidence that no parcel exists.
- Treat a map overlay as contextual information unless the issuing authority and permitted use support a stronger statement.
- Prevent TNGIS data from entering commercial production until written permission is attached to the dataset manifest and reviewed.
- Keep synthetic geometry for engineering tests. Never label synthetic shapes as official maps or actual parcel boundaries.

## Engineering proof of concept

The first POC is a preflight validator using synthetic GeoJSON only. It checks:
- FeatureCollection structure and allowed geometry types.
- Coordinate array structure, longitude/latitude ranges and closed polygon rings.
- Dataset manifest presence and source metadata.
- Explicit commercial-use, storage, derivative and display approvals.
- A written approval reference for non-synthetic sources.

The preflight validator does not prove topology, survey accuracy, CRS transformation correctness, legal boundary status or ownership. Those checks require an approved source dataset, a documented CRS pipeline and PostGIS integration tests.

## Go / no-go gates

No-go for commercial ingestion until:
1. Dataset owner and TNeGA identify the exact dataset and access path.
2. Written permission explicitly covers commercial processing and intended display.
3. CRS, scale, accuracy, coverage and update cadence are documented.
4. A representative source sample is lawfully provided.
5. Spatial validation and correction workflows are tested.
6. Privacy, retention, backup and deletion rules cover raw and derived spatial data.

## Official references

- TNGIS FAQ and terms: https://tngis.tn.gov.in/faq.html
- TNGIS API information: https://tngis.tn.gov.in/api.html
- TNGIS GeoServer services: https://tngis.tn.gov.in/tngismaps/index.html
- Tamil Nadu IT Policy 2025-26: https://it.tn.gov.in/sites/default/files/2025-08/it_e_pn_2025_26.pdf
- NIC Tamil Nadu land-record architecture description, 6 June 2025: https://informatics.nic.in/news/1550
- Tamil Nadu ILR announcement, 4 March 2026: https://tn.nic.in/news/additional-land-records-services-launch-by-honourable-minister-for-revenue-and-disaster-management-tamil-nadu/
- TNGLMS: https://tnglms.in/
- DILRMP current progress reports: https://dilrmp.gov.in/reports/physical-progress-report
- DILRMP legacy Tamil Nadu district map-digitisation table: https://dilrmp.gov.in/dilrmpold/PhyscialComponent/mapDigitization/district-level/33
- Chengalpattu urban survey-correlation statements: https://chengalpattu.nic.in/survey-correlation-statement-of-urban-land-records/

## Decision

Proceed with a synthetic-data-only engineering POC and formal access requests. Do not ingest or commercially display TNGIS or other government cadastral data until the required written permissions and source-quality evidence are obtained.
