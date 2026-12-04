# ADR 0009: Spatial data and parcel geometry

- Status: Proposed design. No production geometry schema or authoritative cadastral dataset selected.
- Date: 2026-12-04
- Scope: Parcel mapping, geographic search and spatial evidence for Tamil Nadu Land Intelligence.
- Related: [Cloud provider evaluation for India](0008-cloud-provider-evaluation-india.md), [Cloud-ready modular architecture](0006-cloud-ready-modular-architecture.md).

## Context

The current parcel model stores case-scoped parcel descriptions and identifiers. It does not store parcel boundaries or authoritative spatial geometry. PostGIS is used only in local development and CI for synthetic topology validation. No PostGIS production schema or authoritative spatial dataset has been selected.

The product must distinguish:
- A parcel identity derived from revenue or registration records.
- A boundary represented in an official or digitized spatial source.
- An approximate user-drawn location or map marker.
- A visual overlay from satellite or basemap imagery.

These are different evidence types. A map shape must never be presented as proof of ownership, title, legal boundary or possession.

## Principles

1. Preserve the source. Never replace an original map, survey extract or source geometry with a transformed derivative.
2. Preserve uncertainty. A digitized or georeferenced boundary must retain its source, method, coordinate reference system and accuracy limitations.
3. Separate identity from geometry. Survey number, subdivision, patta reference and geometry are linked through reviewed evidence, not assumed to be identical.
4. Version spatial evidence. New official extracts or corrections create a new version and review event. Do not silently overwrite an earlier boundary.
5. Keep case access controls. Private case geometry inherits case membership rules. Do not publish private parcel coordinates in public search indexes, analytics or logs.
6. Use spatial calculations carefully. Do not calculate parcel area or distances directly from longitude/latitude degrees.
7. Treat map overlays as context. Basemaps and satellite imagery do not establish legal boundaries.

## Proposed data model

When a verified source and CRS are available, add a separate versioned parcel geometry model rather than placing one mutable geometry column directly on app.parcels.

A future geometry record should capture at least:

- id, parcel_id, and a monotonic version number.
- Geometry type and normalized geometry.
- Source type: official vector, official scanned map, georeferenced map, field survey, user sketch or other.
- Source document version and exact page where applicable.
- Source dataset name, issuing authority, stable source reference or URL, retrieval timestamp and source publication/effective date.
- Original coordinate reference system identifier and axis-order details.
- Transformation pipeline and software/version used for reprojection.
- Digitization or capture method, scale/resolution and known positional accuracy.
- Validation status, validity findings and reviewer decision.
- Created-by, reviewed-by and audit references.
- Supersession relationship and reason for correction.

Keep original source coordinates and files immutable in the document/evidence pipeline. Store normalized geometry as a derivative with a traceable transformation record. Use a geometry type and SRID only after the source-coordinate strategy is validated against real Tamil Nadu data.

## Coordinate reference systems

Do not assume all Tamil Nadu cadastral maps share one coordinate system.

Before normalizing a source:
1. Identify the CRS from the issuing authority or map metadata.
2. Confirm axis order, units, datum, zone and any local grid parameters.
3. Verify transformation using known control points and residual error.
4. Record the exact transformation pipeline and its software version.
5. Retain the original coordinates and map artifact.

Use a geographic representation such as WGS 84 only for interchange and map display when the transformation is validated. Use an appropriate projected CRS or geography-aware calculations for distance and area. Select the projected CRS based on the source and geography, not a hard-coded assumption for every district.

If the CRS is unknown or cannot be verified, keep the source as an unreferenced map/document. Do not invent coordinates or silently georeference it.

## Geometry quality and review

A future ingestion pipeline should validate:
- Parseability and declared SRID.
- OGC 2D polygon validity with PostGIS, while treating positional accuracy and Z-coordinate quality as separate checks.
- Geometry type and coordinate ranges.
- Ring closure and polygon validity.
- Empty geometries and duplicate vertices where relevant.
- Self-intersections and invalid holes.
- Unexpected area or extent changes between versions.
- Positional accuracy and control-point residuals when georeferenced.
- Administrative locality consistency, without treating administrative boundaries as cadastral proof.

Geometry repair operations must create a derivative and record the operation. Never silently mutate the source geometry. A topology warning, overlap or gap should create a review finding, not an automatic ownership conclusion. Neighboring parcels can legitimately have disputed, overlapping or incomplete records.

Use ST_Covers or an explicitly defined boundary rule for point-in-polygon questions. Avoid relying on ST_Contains where points on polygon boundaries need defined behavior. Add GiST spatial indexes only when query patterns justify them.

## API and product behavior

- Return geometry provenance and quality status alongside any displayed boundary.
- Clearly label indicative shapes, digitized shapes and official-source geometry differently.
- Show source date and review status.
- Do not imply that a basemap, satellite image or drawn outline is a cadastral survey.
- Keep precise coordinates out of ordinary application logs and analytics.
- Apply case membership and role checks before returning geometry.
- Do not expose private parcel geometry through public map tiles or unscoped endpoints.
- Make geometry export an explicit, audited action when it includes private case data.

## Tamil Nadu source discovery

The initial official-source review found useful starting points, but not yet a production-ready parcel geometry feed:

- TNGIS publishes GIS layers and describes WMS/WFS/API integration. Each layer still needs its own authority, scale, metadata, license, update cadence and access review: https://tngis.tn.gov.in/faq.html
- The Tamil Nadu IT Policy 2025-26 describes geo-referenced cadastral boundaries linked with Tamil Nilam for rural areas and registered downloads for selected common layers. Treat this as programme-level evidence. Verify actual layer coverage and terms before ingestion: https://it.tn.gov.in/sites/default/files/2025-08/it_e_pn_2025_26.pdf
- TNGIS warns that maps and datasets are dynamic and should be checked against primary sources: https://tngis.tn.gov.in/data.html
- The Tamil Nadu State GIS Portal describes 1:50,000-scale base-map data. Use it for regional context, not parcel-boundary determination: https://stategisportal.nic.in/stategisportal/Home/State/33
- The official TamilNilam Geo-Info app provides a useful citizen-facing reference for map navigation and survey/subdivision lookup, but it does not establish an API contract or permission to automate access: https://play.google.com/store/apps/details?id=org.tnega.tamil.nilam
- TNGLMS describes planned/ongoing linkage of revenue, cadastral, registration, encumbrance, property-tax and court information. Verify each live connector and data custodian before relying on it: https://tnglms.in/
- TiNAI explicitly says its datasets are not at ground or cadastral scale and are not for site-specific or legal ownership decisions: https://tnslurb.tn.gov.in/tinai-new/

Maintain the detailed source and access notes in [the official source register](../../research/official-source-register.md).

## PostGIS adoption gate

A development/CI proof of concept now uses `postgis/postgis:17-3.7` and runs synthetic topology checks with `ST_IsValid` and `ST_IsValidReason`. The batch validator returns feature-level results and aggregate counts, without persisting parcel geometry. This verifies the extension runtime only. It does not authorize a production geometry schema, data import or cloud deployment.

Before adding PostGIS extension creation to application migrations:
1. Select a cloud provider and database service, or verify the local and CI PostGIS images.
2. Confirm supported PostGIS and PostgreSQL versions across development, CI and target production.
3. Obtain a representative, lawfully usable Tamil Nadu spatial dataset with known CRS and provenance.
4. Validate the CRS and transformation pipeline against control points.
5. Define geometry versioning, review, correction and deletion behavior.
6. Add migration tests and spatial integration tests using real PostGIS, not mocks.
7. Benchmark expected locality, parcel lookup and map viewport queries.
8. Confirm backup, restore, export and privacy controls include spatial data.

## Initial implementation sequence

1. Inventory candidate official spatial datasets and their access, license, update cadence, coverage and source authority.
2. Build a small test corpus for one urban and one rural locality, with source files and documented CRS.
3. Implement an isolated ingestion/validation proof of concept. Preserve original files and produce reviewable derivatives.
4. Compare PostGIS hosting and extension support across the shortlisted cloud providers.
5. Only then add the versioned geometry schema and authenticated spatial APIs.
6. Integrate Flutter map display after API contracts and access controls are tested.

## Non-goals

- Inferring title, ownership, possession, encumbrance or legal boundaries from a map.
- Treating satellite imagery as cadastral evidence.
- Automatically merging parcels based on matching labels or geometry.
- Publishing user-submitted or case-linked coordinates by default.
- Adding a spatial database or map vendor before data quality and product requirements justify them.

## Decision

Adopt this design direction. Defer PostGIS schema and production spatial APIs until authoritative data, CRS and database extension compatibility have been verified.
