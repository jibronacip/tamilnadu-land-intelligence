# Product Requirements

## Core user journey
1. Create a property case with a user-defined nickname and broad location.
2. Describe the question in plain Tamil or English.
3. Answer focused intake questions.
4. Upload selected documents securely.
5. Review OCR-extracted fields and correct them.
6. Compare records and inspect conflicts.
7. Ask questions against the case evidence and verified knowledge base.
8. Receive an action plan with missing evidence, responsible authority, prerequisites, and escalation options.
9. Export a shareable summary with sensitive fields masked by default.

## Functional requirements
- Case and property profiles support multiple survey numbers and owners.
- Document upload supports PDF and common image formats, with file validation.
- OCR supports Tamil and English where feasible; every extracted field has page and bounding-box provenance where available.
- User confirmation is required before extracted values become case facts.
- Document comparison highlights exact matches, differences, and unavailable fields.
- Q&A retrieves only relevant, approved sources and case documents.
- Answers display citations, source dates, uncertainty, and a distinction between evidence and interpretation.
- Workflow guides show prerequisites and official links, not fabricated guarantees.
- Users can delete cases and request deletion of uploaded files and derived data.
- Audit events record access and important user-approved changes.

## Non-functional requirements
- Encryption in transit and at rest.
- Least-privilege access and tenant isolation.
- Secure secret management.
- Retention and deletion controls.
- Tamil and English UX, accessible language, mobile-first layout.
- Observability without logging document contents or sensitive identifiers.
- Tested backup, restore, and incident-response procedures.

## MVP exclusions
- Automated title certification.
- Automated legal validity or fraud verdicts.
- Direct government-system integration without approved APIs and authorization.
- Automatic petition submission.
- Public sharing of property records.
