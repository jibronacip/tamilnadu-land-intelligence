# Provisional System Architecture

## Proposed components
- Flutter mobile client, with responsive web support considered later.
- Node.js/Express API.
- PostgreSQL for cases, users, structured metadata, source registry, and audit events.
- Private object storage for originals and derived document artefacts.
- OCR worker for Tamil and English document processing.
- Search and retrieval layer for approved legal and administrative sources.
- LLM orchestration layer with strict evidence and citation requirements.
- Background queue for OCR, indexing, and long-running comparisons.

## Processing flow
1. Client uploads to a short-lived, scoped upload target.
2. API validates file type, size, ownership, and malware scan status.
3. Original is stored encrypted and assigned a document ID.
4. OCR worker extracts text and layout metadata.
5. Extraction model produces typed candidate fields with page-level provenance.
6. User reviews and confirms fields.
7. Confirmed fields enter the case evidence model.
8. Comparison and retrieval services generate evidence-linked results.
9. API returns answer, citations, uncertainty, and suggested actions.

## Security boundaries
- Tenant isolation at every query and object access.
- Private buckets and short-lived signed URLs.
- No document text in application logs or analytics.
- Encryption in transit and at rest.
- Secrets stored outside source control.
- Explicit consent and retention policy for AI processing.
- Audit access to sensitive case records.
- Deletion workflow for originals, OCR text, embeddings, caches, and exports.

## Architecture decisions to validate
- OCR provider and Tamil handwriting/print accuracy.
- Local versus hosted model trade-offs.
- Vector search choice and hybrid keyword retrieval.
- Queue and worker deployment model.
- Hosting region, data residency obligations, and vendor processing terms.
- Cost per document and response latency.


## Visualisation subsystem

The Flutter client owns product navigation, accessibility, design tokens and interaction state. Rich visualisation is isolated behind app-owned interfaces:
- DocumentCanvas for page navigation, zoom and source-region highlighting.
- MapSurface for sourced map layers and parcel feature selection.
- SpatialScene for optional 3D assets and camera controls.

Rendering adapters must not own parcel identity, evidence state or legal rules. Start with Flutter's native rendering. Evaluate fragment shaders and Rive for selected interactions. Evaluate MapLibre behind a map adapter when spatial workflows are ready. A dedicated 3D engine remains a separately tested future module.

See [Rendering and Spatial Architecture](rendering-and-spatial-architecture.md).
