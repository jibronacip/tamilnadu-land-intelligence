# Product Roadmap

## Current delivery status

- Stage 1 is in progress. Case-scoped document upload, malware-gated processing, human review APIs and private page previews are implemented in the development worktree. A configured identity provider and production private-storage/scanner deployment remain outstanding.
- Stage 2 has a self-hosted Tamil-English OCR baseline using PaddleOCR 3.7.0 / PP-OCRv5. Real inference and upload-to-review integration pass on synthetic PNG/PDF fixtures. Representative Patta, Chitta, A-Register, FMB, TSLR, EC and registration scans still need an accuracy benchmark before pilot use.
- OCR output remains raw, source-linked evidence. It does not certify ownership, title, parcel identity or legal status. Human review remains required.
- Stage 3 comparisons are partially implemented in the development worktree and remain subject to human-decision persistence and migration validation.
- Stage 4 is in progress: the Flutter prototype reads a bilingual, searchable official-source directory from a public backend registry when configured. Six curated official sources are seeded as metadata-only records. Stable source IDs, immutable metadata versions, a source-version history API, authority, checked/publication dates, links and scope cautions are implemented. Source-version-specific permission decisions, manual private-file ingestion, SHA-256 integrity, append-only scan events, a ClamAV source-scan worker, append-only revocation/deletion, permission-gated Tamil-English OCR, immutable page/region provenance and an internal checksum-verified page-evidence retrieval service with exact citation anchors are implemented. All six seeded sources remain link-only and ingestion is blocked until written permission is recorded. An authenticated exact-page OCR search endpoint returns checksum-verified matching regions with exact citations under explicit automated/commercial source permissions. It is not a global search index and does not generate answers. No seeded source currently grants the permissions needed to return content. An authenticated bounded cross-source evidence search now scans at most 25 permission-approved pages per request and returns checksum-verified OCR regions with exact citations. It is not yet a persistent full-text/vector index. A scalable index, source freshness policy, authenticated human source review, bilingual retrieval evaluation and answer-safety evaluation remain release gates.

## Stage 0: Research foundation
- Build verified source register.
- Define land-record glossary and record schemas.
- Interview citizens, advocates, surveyors, and revenue-process users.
- Create anonymised scenario test set.
- Define legal review and privacy governance.

## Stage 1: Case workspace
- Authentication and case management.
- Property identifiers and parties.
- Secure document upload, deletion, and audit.
- Tamil/English intake.

## Stage 2: First document vertical
Select one or two high-value, available document types after evaluating scan quality and user demand.
- OCR and classification.
- Structured extraction with page provenance.
- Human correction and confirmation.
- Exportable field summary.

## Stage 3: Comparisons
- Deed schedule versus patta/revenue record.
- EC entry extraction and chain timeline.
- Survey identifier and extent comparison.
- Mismatch explanations with neutral alternatives.

## Stage 4: Grounded assistant
- Curated legal and administrative corpus.
- Hybrid retrieval.
- Citation and source freshness checks.
- Refusal and uncertainty tests.
- Tamil and English response evaluation.

## Stage 5: Guided workflows
- Patta transfer and status checks.
- Survey request preparation.
- RTI and First Appeal preparation.
- Document checklist generation.
- No automatic submission without explicit user approval and official integration.

## Stage 6: Controlled pilot
- Expert-reviewed scenarios.
- Security and privacy review.
- Accuracy and usability benchmarks.
- Limited release with clear disclaimers.

## Release gates
No stage advances solely because the demo works. Require evidence of reliability, safe failure behaviour, privacy controls, and user value.
