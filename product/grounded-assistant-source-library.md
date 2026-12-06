# Grounded Assistant Source Library

## Purpose

Build a controlled source foundation for later question answering about Tamil Nadu land records and citizen workflows. The first product slice is a searchable source directory. It does not generate answers or claim that listed sources are complete.

## Current prototype slice

The Flutter app exposes a Sources workspace in English and Tamil. Each curated entry contains:
- Stable source identifier.
- Display title and issuing authority.
- Short description of what the source supports.
- Explicit scope and reliance cautions.
- Official HTTPS URL.
- Publication date when established.
- Date the link was checked for this catalogue.
- Search terms and a source category.

Current entries cover the Tamil Nadu land e-Services portal, Tamil Nilam citizen portal, e-Sevai land service catalogue, Commissionerate of Land Administration Patta transfer guidance, the Patta Pass Book Act on India Code, and the NIC Integrated Land Record announcement.

## Source governance

- Prefer issuing-government portals, India Code, official Gazette documents and official court repositories.
- A government-hosted page is evidence of what that page says. It does not automatically establish that a particular parcel is covered or that a process remains current.
- Distinguish an Act, rule, Government Order, department guidance, service catalogue, launch announcement and district information page.
- Preserve publication/effective date separately from the date the product checked the URL.
- Record jurisdiction, land category, locality, custodian, amendments, supersession and access conditions when relevant.
- Do not treat third-party reproductions as authenticated government orders.
- Do not scrape login-only portals or ingest spatial data without written commercial permission where required.
- Never expose a user's private case document to the public source catalogue.

## Next implementation steps

1. Move source metadata into a versioned backend registry with stable IDs and immutable source-version records.
2. Add ingestion jobs for explicitly approved public documents. Store original URL, retrieval time, content hash, MIME type, publisher, publication/effective date, and permitted retention/access status.
3. Extract text with page/section provenance. Keep source bytes and extracted text private to the service.
4. Index approved text for hybrid retrieval. Return only source-version/page/section snippets that support the query.
5. Build an answer API that requires citations for material factual claims, reports source dates and scope, and refuses or states uncertainty when evidence is missing, stale, conflicting or outside jurisdiction.
6. Evaluate English and Tamil retrieval, citation correctness, source freshness, unsupported-claim rate and safe refusal on synthetic/anonymised scenarios.
7. Obtain qualified review for high-impact legal/process explanations before enabling those answer categories.

## Release gates

No generated legal or procedural answer is enabled until versioned ingestion, access controls, source/page citation integrity, freshness handling, evaluation and qualified review are in place. The assistant must not certify title, ownership, parcel identity, boundary location, encroachment or legal status.


## Backend registry slice

Migration `0020_official_source_registry.sql` creates a stable source identity table and append-only metadata-version table. Six curated sources are seeded as `metadata_only`. A database trigger rejects update/delete operations on source-version rows, and a separate trigger prevents mutation of source IDs and canonical URLs. Public API routes expose the latest active version and version history. The API supports bounded search and category filters. No source document bytes or extracted content are stored yet.

The Flutter Sources page uses the public registry when `API_BASE_URL` is configured. It makes a public GET without requesting an access token. In unconfigured demo mode, the six local catalogue entries remain available. When a configured API fails, the UI displays an error and retry action instead of silently using old local metadata.

## Current permissioned ingestion and extraction slice

Migrations 0021-0023 add source-version-specific permission decisions, private manual-file ingestion, malware scanning, append-only revocation, deletion jobs and a separate official-source OCR pipeline. All six seeded source versions remain link-only. No source document has been ingested.

A clean scan queues OCR only when the latest permission decision is approved, within its validity dates, and allows storage, extraction and derivative creation. The OCR worker repeats these checks before it claims work and before it persists results. If permission changes during OCR, it discards generated text and page derivatives.

The database stores immutable extraction-run, page and OCR-region provenance. Each run records the source document checksum, engine/version/configuration, languages and result counts. Each page records its number, dimensions, rotation and derivative checksums. Each region records its text checksum, language, confidence and normalized page coordinates, linked to the exact source document version and page.

Exact OCR text is stored in a private checksum-bound payload object, not in database rows. Revocation removes the original source file, text payload and page derivatives while retaining non-content provenance and audit metadata. The source deletion worker waits for active scan/extraction leases. Orphan reconciliation treats referenced source payloads and derivatives as live objects.

The page-evidence retrieval service verifies the private payload checksum and every region checksum before returning OCR text with source-version, page and region citation identifiers. It requires current display permission. Assistant-purpose reads additionally require explicit automated-access and commercial-use permission. An authenticated `POST /api/v1/sources/evidence/search` endpoint now performs bounded exact-page text matching and returns matching regions with immutable citations. It is not a global corpus search or index. It uses private no-store responses, verifies source permissions and payload integrity on each request, and does not generate answers. No seeded source grants the permissions needed for this route to return content. Source freshness evaluation, authenticated human reviewer roles/procedure and bilingual retrieval evaluation remain release gates.
