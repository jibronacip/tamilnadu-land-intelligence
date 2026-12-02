# Security and Privacy Checklist

## Before accepting real documents
- [ ] Threat model completed.
- [ ] Tenant isolation tested at API and database levels.
- [ ] Object storage private by default.
- [ ] Short-lived signed upload/download URLs.
- [ ] Encryption in transit and at rest.
- [ ] Malware scanning and file-type validation.
- [ ] File size, page count, and decompression limits.
- [ ] Secrets stored outside Git and build logs.
- [ ] No personal document content in application logs.
- [ ] Access control and audit events implemented.
- [ ] Retention policy and user deletion flow implemented.
- [ ] Derived OCR text, embeddings, thumbnails, exports and caches included in deletion.
- [ ] Vendor and LLM data-processing terms reviewed.
- [ ] Backups encrypted and restore-tested.
- [ ] Incident response and breach handling documented.
- [ ] Security testing completed before pilot.

## Sensitive information minimisation
Do not collect Aadhaar, PAN, bank details, signatures, or unrelated identity data unless a validated workflow truly requires it. Prefer redaction or local-only handling for unnecessary identifiers. Never ask users to upload OTPs, passwords, or portal credentials.

## Git hygiene
- Keep .env out of Git.
- Use synthetic documents only.
- Run secret scanning before every release.
- If a secret is committed, revoke/rotate it immediately. Deleting the file in a later commit does not revoke the exposed secret.
