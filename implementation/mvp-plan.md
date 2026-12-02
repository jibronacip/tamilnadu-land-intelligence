# MVP Implementation Plan

## MVP objective
Prove one complete and safe journey: a user uploads a small set of property documents, confirms extracted facts, compares selected fields, asks a question, and receives an evidence-linked explanation with clear limitations.

## Suggested phases
### Phase 0: Discovery
- Interview citizens and property professionals.
- Select a small set of common use cases.
- Gather public sample documents and create synthetic/anonymised cases.
- Validate terminology with Tamil Nadu domain experts.

### Phase 1: Foundation
- Flutter case creation and upload UI.
- Node API, PostgreSQL schema, authentication, tenant isolation.
- Private object storage and deletion lifecycle.
- Audit events and security baseline.

### Phase 2: Document intelligence
- Start with searchable PDFs and clear scans.
- OCR and page-level text storage.
- Extract a limited schema from one or two document types.
- Human confirmation and correction UI.

### Phase 3: Evidence comparison
- Compare names, dates, survey references, extent, boundaries, and parent-document references.
- Show differences with source-page links.
- Do not infer legal effect automatically.

### Phase 4: Grounded Q&A
- Curate a small official-source library.
- Hybrid retrieval with source freshness metadata.
- Require citations for legal and process claims.
- Evaluate hallucinations and refusal/uncertainty behaviour.

### Phase 5: Pilot
- Test with anonymised scenarios and expert review.
- Measure extraction accuracy, citation correctness, task completion, latency, and cost.
- Fix high-severity failure modes before adding more document types.

## Initial acceptance criteria
- User can create and delete a case.
- Uploads are private and access-controlled.
- Extracted values show provenance and require confirmation.
- Comparison shows source values side by side.
- Every legal/process answer has verifiable citations or states that verification is unavailable.
- No automated title or fraud verdict is produced.
