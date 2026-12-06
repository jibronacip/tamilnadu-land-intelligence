# Showcase Prototype

## Purpose

Build a shareable, interactive demonstration of Tamil Nadu Land Intelligence while the production-oriented application continues to evolve. The showcase should help a citizen, mentor, incubator, potential collaborator or early evaluator understand the problem, the proposed workflow and the product boundaries.

This is a prototype, not a production land-record service. Use synthetic data only. Do not upload real deeds, identity documents, patta extracts, personal information or credentials.

## Demonstration journey

1. Open a sample workspace with a clearly labelled synthetic case.
2. Sign in using a demo-only account or enter a clearly labelled guest demo.
3. Review the case summary, parcel details and outstanding tasks.
4. Add synthetic document files and inspect their upload state.
5. Review extracted sample fields with page-level source references where available.
6. Compare parcel identifiers, extent, names and dates across sample documents.
7. Review possible discrepancies and propose an evidence correlation.
8. Ask the land-intelligence assistant questions about the sample case.
9. View a suggested action checklist with official-source links where those sources have been verified.

## Planned showcase modules

| Module | Demonstration behaviour | Boundary |
|---|---|---|
| Welcome and demo access | Guest/demo entry and simulated sign-in | Not real identity verification |
| Case dashboard | Synthetic case summary, parcel and task status | No live government data |
| Document workspace | Select sample files, list documents and show processing states | Local demo storage only until secure storage is implemented |
| Document understanding | Show sample OCR fields and their source locations | Sample extraction is not a verified OCR result |
| Evidence comparison | Compare selected fields and flag differences for review | No ownership or title verdict |
| Evidence review | Propose and review identifier relationships with reasons | Human review remains mandatory |
| Assistant | Answer from the synthetic case pack and explain terminology | No ungrounded legal advice or claims of official verification |
| Action plan | Show suggested next steps and evidence gaps | Users must verify current procedures with official authorities or qualified professionals |

## Data and storage plan

### Showcase stage

- Case, parcel and evidence metadata should use the existing local PostgreSQL development backend where its API contracts are ready.
- Uploaded sample files should remain in a local, ignored development-storage directory. Do not commit uploaded files to Git.
- Store file metadata and processing status separately from file bytes.
- Use generated synthetic fixtures for sample documents and extracted fields.
- Keep a clearly visible demo-data indicator throughout the experience.
- If an API or storage component is not configured, show a transparent demo state rather than silently implying persistence.

### Production direction

A production deployment requires a separate security and infrastructure review. The intended direction includes managed authentication through Supabase Auth for the invited pilot, with provider-neutral OIDC verification in the API, private object storage, short-lived authorised file access, malware scanning, encryption, audit events, retention and deletion controls, rate limits, backups and monitoring. None of these production services should be represented as active until implemented and tested.

## Login and identity limitations

The Supabase Flutter sign-up/sign-in flow is implemented but remains disabled until the project URL, publishable key, asymmetric signing-key configuration and email redirect allowlist are set and tested. Until then, the showcase remains in demo mode. Never collect real passwords in the demo.

## Document upload limitations

A file-picker experience alone is not secure document storage. Before production use, implement file-size and type validation, content inspection, malware scanning, private storage, access checks, upload/download authorisation, deletion and retention behaviour, and audit trails. Do not retry non-idempotent uploads blindly.

## OCR and assistant limitations

- Tamil and English OCR accuracy must be measured on representative, permissioned documents.
- Preserve original files and raw extracted text. Do not silently normalise away the source value.
- Require human confirmation for critical fields such as survey number, subdivision, extent, names and dates.
- Assistant responses should cite the exact uploaded document/page or verified official source used.
- Clearly distinguish extracted facts, user statements, assumptions, official-source information and legal interpretation.
- If evidence is missing, conflicting or unreadable, say so. Do not invent values or declare ownership.

## Sharing and demonstration safety

- Share the repository documentation and source code as the current public project reference.
- A live public demo requires a separate deployment decision and security review.
- Do not expose a local development server or database to the public internet.
- Use synthetic names, addresses, survey numbers and document images.
- Do not include API keys, tokens, personal records or production credentials in screenshots, fixtures or commits.

## Delivery sequence

1. Complete and retain Android/iOS CI quality gates.
2. Finish the evidence-review workflow against the existing API contracts.
3. Add an explicit demo mode with synthetic case selection and clear data-state indicators.
4. Connect document selection and local-only storage with visible processing states.
5. Add sample extraction review and evidence comparison.
6. Add a constrained assistant grounded only in the synthetic case pack.
7. Prepare a short demonstration script and a limitations page.
8. Consider hosted preview only after the user explicitly approves a hosting provider, data policy and any costs.

## Current status

The Flutter application, backend foundation, OIDC authentication foundation, case/parcel repositories and identifier-correlation repository exist in the codebase. Android and iOS CI passed in workflow run [47381397670](https://github.com/jibronacip/tamilnadu-land-intelligence/actions/runs/47381397670). The full showcase journey described above is not yet implemented or deployed. The app must continue to display demo/sample status until real services are configured and verified.
