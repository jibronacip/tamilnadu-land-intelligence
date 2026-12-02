# First MVP Scope and Release Gates

## MVP objective

Prove that a citizen can upload a small set of Tamil Nadu land documents, review extracted facts with source-page provenance, see meaningful cross-document differences and leave with a safe, useful next-step plan.

## One supported end-to-end scenario

A citizen wants to understand an existing parcel and uploads:
- Patta / Chitta or ILR
- FMB or applicable survey map
- Registered deed

An EC can be added as an optional fourth document with an explicit search period and SRO context.

## MVP must deliver

1. Create a private case.
2. Capture district, taluk, village/town and known survey identifiers.
3. Upload PDF and image files securely.
4. Classify document type with user confirmation.
5. Render page images and OCR text.
6. Extract a limited set of critical fields.
7. Link every field to page and bounding box.
8. Ask the user to confirm or correct critical values.
9. Compare confirmed facts across documents.
10. Show missing evidence and source limitations.
11. Generate a short action plan with source links.
12. Export a masked evidence summary.
13. Delete the case and derived data according to policy.

## Initial supported fields

- Document type
- Issuing / originating authority where legible
- Issue / execution / registration date, clearly typed
- District, taluk, village/town
- Survey number and subdivision
- Patta number
- Recorded name(s), preserved exactly
- Extent and original unit
- Classification / remarks as separate raw fields
- Deed number, year and SRO
- Boundary descriptions

Do not attempt full legal interpretation of every clause in a deed in MVP.

## Explicit exclusions

- All possible property types and special tenure regimes.
- Automated heirship or succession share determination.
- Automatic title-chain certification.
- Live government integrations without approved interfaces.
- Automatic legal deadline calculation.
- Fraud/forgery detection.
- Automated geospatial boundary adjudication.
- Automatic application or petition submission.
- Property valuation or buy/sell recommendation.

## Pilot cohort

Start with a small, consent-based set of users and synthetic fixtures. Include Tamil and English documents, rural and urban identifiers, phone photographs and multi-page scans. Do not use real user documents for model training by default.

## Release gates

### Gate 1: Data safety
- Tenant isolation and access control tested.
- Encryption and short-lived file access.
- Malware and file validation.
- Deletion and retention tested.
- No sensitive contents in logs.

### Gate 2: Extraction integrity
- Critical identifiers preserve raw text and punctuation.
- Tamil and English evaluation sets measured separately.
- Every critical extraction has source page/region.
- Low-confidence fields require review.
- No silent auto-confirmation.

### Gate 3: Comparison integrity
- No parcel merge without sourced correlation.
- Units and date types are not conflated.
- Missing, unavailable and no-result states remain distinct.
- Contradictions are preserved.

### Gate 4: Legal safety
- No title verdict or safe-to-buy score.
- No automatic fraud finding.
- No legal deadline without verified current source and date basis.
- Contested ownership / succession triggers professional review.
- Official sources show date and scope.

### Gate 5: User comprehension
- Users can explain what is extracted versus confirmed.
- Users can identify which documents support each issue.
- Users understand that the output is not a title certificate.
- Tamil-first and English-first participants complete the flow.
- Accessibility testing covers screen reader, text scaling and contrast.

## Build sequence

1. Static mobile-first UI with synthetic data.
2. Case and document APIs.
3. Secure file storage and page rendering.
4. OCR and extraction pipeline.
5. Human review and immutable correction events.
6. Rule-based comparisons.
7. Action plan generation using curated sources.
8. Export, deletion and audit.
9. Pilot usability and safety evaluation.

## Go / no-go

Do not launch a public pilot if critical identifiers are silently altered, users mistake extraction for official verification, a cross-tenant access test succeeds, or the system produces a definitive title/forgery/legal conclusion from incomplete evidence.
