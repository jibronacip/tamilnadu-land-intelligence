# Architecture Decision Log

Record decisions with context, options, trade-offs, and revisit triggers. No decision is final until tested.

## ADR-001: Mobile-first client
- Status: Proposed
- Context: Citizens need to capture and review documents on phones.
- Decision: Start with Flutter, given the existing project skillset; evaluate web support for professional workflows.
- Trade-offs: Mobile-first helps capture but document comparison may need a larger screen.
- Revisit when: Pilot feedback shows substantial desktop-first usage.

## ADR-002: PostgreSQL as system of record
- Status: Proposed
- Context: Cases, parties, documents, evidence, and source metadata are relational and require transactional integrity.
- Decision: Use PostgreSQL for structured metadata and relationships.
- Trade-offs: Search/vector features may require extensions or separate services.
- Revisit when: Search scale or operational requirements justify a separate index.

## ADR-003: Human-confirmed extraction
- Status: Proposed
- Context: OCR and LLM extraction errors in legal documents can cause material harm.
- Decision: Treat model output as candidate extraction until a user confirms it.
- Trade-offs: Adds interaction time but improves provenance and reduces silent errors.
- Revisit when: Only for low-risk fields with demonstrated accuracy and clear rollback.

## ADR-004: Evidence-grounded generation
- Status: Proposed
- Context: Legal/process answers must be traceable.
- Decision: Use retrieval over curated sources and case evidence, with citations and explicit uncertainty.
- Trade-offs: Requires source maintenance and evaluation infrastructure.
- Revisit when: Never remove citation and uncertainty requirements for high-stakes claims.
