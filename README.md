# Tamil Nadu Land Intelligence

An evidence-led property and land guidance platform focused on Tamil Nadu, India.

The platform helps citizens understand land records, compare property documents, identify missing information, navigate government processes, and prepare informed next steps. It does not certify title, replace a lawyer, or issue government approvals.

## Project status

Early product-definition stage. This repository contains the product vision, requirements, domain map, legal research framework, workflows, scenarios, and provisional architecture. Technical choices remain open to validation through an MVP.

## Core principles

- Evidence before conclusions. Separate user statements, extracted document data, verified facts, assumptions, and legal interpretation.
- Traceability. Link important answers to source documents and verified official sources.
- Uncertainty by design. Explain conflicts and missing evidence. Never turn incomplete records into a definitive ownership verdict.
- Tamil Nadu first. Model local land classifications, revenue records, registration processes, survey records, and administrative routes.
- Human review. Require users to confirm OCR-extracted facts. Recommend qualified legal or survey help when needed.
- Privacy first. Never commit real deeds, identity documents, personal records, credentials, or production data.

## Product scope

- Property document understanding and structured extraction.
- Ownership and transaction history review.
- Patta, Chitta, Adangal, A-Register, TSLR, FMB, survey, and subdivision concepts.
- Encumbrance Certificate (EC) interpretation and limitations.
- Extent, boundary, survey-number, name, and classification mismatch analysis.
- Inheritance, partition, settlement, gift, release, rectification, and purchase scenarios.
- Government workflows such as patta transfer, survey requests, grievance petitions, RTI, and First Appeal.
- Evidence-based question answering, checklists, and action plans.

## Repository map

- `MASTER_PRODUCT_PROMPT.md`: reusable end-to-end product-design prompt.
- `PROJECT_VISION.md`: users, problem, principles, and product boundaries.
- `product/`: requirements, personas, and roadmap.
- `domain/`: Tamil Nadu land-record and document knowledge map.
- `legal/`: legal research framework and source-verification rules.
- `workflows/`: document review and citizen investigation flows.
- `scenarios/`: real-world scenario catalogue and scenario template.
- `architecture/`: provisional system, data, and AI architecture.
- `research/`: official-source research plan and validation log.
- `implementation/`: MVP delivery plan, testing, and security checklist.

## Legal and safety boundary

This platform provides general information and document-organisation support. It does not provide a title certificate, guarantee ownership, determine whether a deed is valid, or replace advice from a Tamil Nadu property lawyer, licensed surveyor, Sub-Registrar, or competent revenue authority. Legal rules and administrative procedures must be checked against current official sources before release.

## Provisional technology direction

Flutter, Node.js/Express, PostgreSQL, object storage, OCR, and retrieval-augmented AI with source citations. These choices are provisional and should be validated with a thin end-to-end MVP.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Never add real personal property documents or secrets to this repository.
