# Product Requirements

## Core user journey
1. Create a private property case with a user-defined nickname.
2. Choose a goal: understand records, transfer patta, correct an entry, survey issue, buyer due diligence, government-record issue, or other.
3. Enter the parcel locator details the user knows.
4. Upload selected documents securely.
5. Review OCR-extracted fields against page images.
6. Confirm or correct critical fields.
7. Compare records and inspect conflicts.
8. Review missing evidence and source limitations.
9. Receive an action plan with prerequisites, authority/professional category and official links.
10. Export a masked evidence summary.

See [Citizen-Facing MVP Journeys](citizen-journeys.md), [Document Review Dashboard Specification](document-review-dashboard-spec.md) and [First MVP Scope and Release Gates](mvp-scope-and-release-gates.md).

## Functional requirements
- Cases support multiple properties, survey identifiers, parties and documents.
- Parcel locators preserve district, taluk, village/town and identifier type.
- Upload supports PDF and common image formats with validation and malware scanning.
- OCR supports Tamil and English where feasible; every extracted field has page and bounding-box provenance where available.
- User confirmation is required before extracted values become confirmed case facts.
- Raw OCR, parsed value, normalised value and user-corrected value remain separate.
- Document comparison highlights matches, differences, missing fields and non-comparable fields.
- Every comparison identifies its sources and matching method.
- Q&A retrieves only relevant, approved sources and case documents.
- Answers display citations, source dates, scope and uncertainty.
- Workflow guides show prerequisites and official links, not fabricated guarantees.
- Users can delete cases and request deletion of uploaded files and derived data.
- Audit events record access and important user-approved changes.
- Exports mask personal identifiers by default.

## Evidence states
Distinguish uploaded, machine-extracted, user-confirmed, user-corrected, official-source-checked and professionally-reviewed information. Never use an unqualified "verified" label.

## Non-functional requirements
- Encryption in transit and at rest.
- Least-privilege access and tenant isolation.
- Secure secret management.
- Retention and deletion controls.
- Tamil and English UX, accessible language, mobile-first layout.
- GIGW 3.0 / WCAG 2.1 AA as an accessibility design target.
- Observability without logging document contents or sensitive identifiers.
- Tested backup, restore and incident-response procedures.
- Short-lived file access and malware scanning.

## MVP exclusions
- Automated title certification.
- Automated legal validity or fraud verdicts.
- Direct government-system integration without approved APIs and authorization.
- Automatic petition submission.
- Public sharing of property records.
- Automated succession or heirship adjudication.
- Legal deadline calculation without current verified rules and service/receipt dates.
