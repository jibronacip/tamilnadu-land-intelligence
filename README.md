# Tamil Nadu Land Intelligence

An evidence-led property and land guidance platform focused on Tamil Nadu, India.

The platform helps citizens understand land records, compare property documents, identify missing information, navigate government processes, and prepare informed next steps. It does not certify title, replace a lawyer, or issue government approvals.

## Project status

Early product-definition and domain-research stage. The repository contains the product vision, master prompt, requirements, domain taxonomy, official-source register, scenario templates, workflows, architecture, security controls, MVP plan, a Flutter UI prototype and an initial Node.js/PostgreSQL backend foundation. The backend now includes an initial OIDC verification adapter and case workspace endpoints, but no real identity provider is configured and the mobile app is not connected end to end.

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
- Integrated Land Record and Patta Transfer History service awareness, subject to live portal verification.
- Encumbrance Certificate (EC) interpretation and limitations.
- Extent, boundary, survey-number, name, and classification mismatch analysis.
- Inheritance, partition, settlement, gift, release, rectification, and purchase scenarios.
- Government workflows such as patta transfer, survey requests, grievance petitions, RTI, and First Appeal.
- Evidence-based question answering, checklists, and action plans.

## Repository map

| Path | Purpose |
|---|---|
| `PROJECT_VISION.md` | Users, problem, principles, and product boundaries |
| `MASTER_PRODUCT_PROMPT.md` | Reusable end-to-end product-design prompt |
| `product/` | Requirements, personas, and roadmap |
| `domain/` | Land-record types, glossary, and authority map |
| `legal/` | Legal research framework and source-verification rules |
| `research/` | Official-source register, verification cautions, [identity provider evaluation](research/identity-provider-evaluation.md), and [spatial data access assessment](research/spatial-data-access-assessment.md) |
| `scenarios/` | Scenario catalogue, template, and real-world examples |
| `workflows/` | Citizen investigation, document review, and patta-transfer guidance |
| `architecture/` | System, data, AI, API, and decision records |
| `implementation/` | MVP plan, test plan, and security checklist |\n| `backend/` | Node.js API foundation, PostgreSQL migrations and backend tests |\n| `compose.yaml` | Local PostgreSQL development service |
| `CONTRIBUTING.md` | Contribution and data-handling rules |
| `.gitignore` | Excludes local data, secrets, and build artefacts |

## Important research findings

- Tamil Nadu's March 2026 government announcement describes an Integrated Land Record (ILR) combining Record of Rights text, FMB/maps, and Chitta information.
- The same announcement describes Patta Transfer History for online transfers from 2016 onwards for private lands.
- The e-Sevai service catalogue lists separate services for full-field patta transfer, joint patta transfer, and subdivision.
- Historical CLA guidance contains references to older GOs and appeal/timeline instructions. The project explicitly avoids treating those historical details as current until checked against later orders and current rules.

See `research/official-source-register.md` for source links and limitations. The identity-provider comparison is in `research/identity-provider-evaluation.md`; Supabase Auth is the selected provider for the invited pilot. Cognito remains a possible later migration option.

## Legal and safety boundary

This platform provides general information and document-organisation support. It does not provide a title certificate, guarantee ownership, determine whether a deed is valid, or replace advice from a Tamil Nadu property lawyer, licensed surveyor, Sub-Registrar, or competent revenue authority. Legal rules and administrative procedures must be checked against current official sources before release.


## Cloud and operational architecture

The project follows a cloud-ready modular approach. The current invited-pilot direction is Supabase Auth/PostgreSQL/PostGIS with Render hosting the Node.js API. AWS remains a later migration option. Free-tier hosting has cold starts and no reliable background-worker capacity, so document processing stays disabled until a worker host is verified. See the [Supabase + Render pilot setup](product/supabase-render-pilot-setup.md), [Cloud-Native Engineering Principles](architecture/cloud-native-engineering-principles.md) and [ADR-006](architecture/decisions/0006-cloud-ready-modular-architecture.md). No cloud deployment has been performed yet.

## Provisional technology direction

Flutter, Node.js/Express, PostgreSQL/PostGIS, Supabase Auth, private S3-compatible object storage, OCR and retrieval-augmented AI with source citations. These choices remain provider-adaptable and should be validated with a thin end-to-end pilot.

## Local development infrastructure

A local PostgreSQL development service is defined in [compose.yaml](compose.yaml). Start with [backend setup instructions](backend/README.md). This is a local development environment, not a cloud deployment or production configuration.

## Development and contributing

See the [Development Guide](DEVELOPMENT.md) for repository structure, setup expectations, reproducible development, quality gates and contributor workflow. See [CONTRIBUTING.md](CONTRIBUTING.md) for contribution rules and the pull-request checklist. The project aims to make each module straightforward to set up and test with synthetic data. Never add real personal property documents or secrets to this repository.

### Recent workflow research

- [Citizen Record Access and Verification](workflows/citizen-record-access-and-verification.md): routes citizens through online extracts, e-Sevai, registration searches, physical record custody, RTI and discrepancy escalation.
- [Tamil Nadu Record Custody and Access Casebook](research/tamil-nadu-record-custody-and-access-casebook.md): maps record types, custody examples, verification evidence classes and synthetic access cases.
- [Tamil Document Intelligence Architecture](architecture/tamil-document-intelligence.md): OCR, Tamil text preservation, critical field review and authenticity controls.
- [Tamil OCR Benchmark and Synthetic Test Corpus](research/tamil-ocr-benchmark-and-test-corpus.md): 120 synthetic page fixtures and evaluation metrics.

For the Chengalpattu pilot, district-published resources include online land services, Tambaram/Pallavaram urban survey correlation statements and a district contact directory. These are routing references, not parcel-level legal determinations.

- [Cross-System Land Evidence Graph](architecture/cross-system-evidence-graph.md): models links between revenue, survey, registration, local-body, planning, government-land and court records without collapsing their legal meaning.
- [Cross-System Land Data Casebook](research/cross-system-land-data-casebook.md): 30 synthetic cases testing parcel linkage, event timelines, contradictions and safe cross-system matching.


### Legal and administrative decision engine

- [Legal and Administrative Decision Engine](architecture/legal-administrative-decision-engine.md): classifies issues, evidence states, route proposals, escalation and legal-safety boundaries.
- [Citizen Decision Routing Workflow](workflows/citizen-decision-routing.md): converts citizen goals into evidence checklists and next actions.
- [Decision Engine Synthetic Casebook](research/decision-engine-synthetic-casebook.md): 40 synthetic tests covering mutation, inheritance, survey, buyer checks, government land, RTI, appeals and court matters.


## Citizen-facing MVP specification

- [Citizen-Facing MVP Journeys](product/citizen-journeys.md): four citizen journeys, screen sequence, accessibility and success measures.
- [Document Review Dashboard Specification](product/document-review-dashboard-spec.md): evidence states, provenance, discrepancy rules, export and privacy controls.
- [First MVP Scope and Release Gates](product/mvp-scope-and-release-gates.md): one end-to-end prototype, exclusions and go/no-go criteria.

The first prototype focuses on Patta/Chitta or ILR, FMB or applicable survey map, and deed. It extracts and compares evidence with page-level provenance, then proposes next steps. It does not issue title clearance.


## Modern visual and spatial direction

The interface will use a modern, accessible Flutter design system from the first screens. Advanced visual features will be added progressively, not forced into the first MVP.

- [Visual Experience Principles](product/visual-experience-principles.md): visual language, reusable components and progressive capability levels.
- [Rendering and Spatial Architecture](architecture/rendering-and-spatial-architecture.md): renderer-independent architecture for shaders, animation, maps and optional 3D.
- [Visual Foundation Plan](implementation/visual-foundation-plan.md): phased delivery and cost discipline.
- [ADR-005: Progressive Visualisation](architecture/adr-005-progressive-visualisation.md): architectural decision and guardrails.

The initial release will be polished 2D. MapLibre and 2.5D are later options. A dedicated 3D engine requires a separate proof-of-concept, device testing and a clear user need. All core tasks must remain usable without 3D.


## Flutter UI prototype

The first synthetic-data application workspace is available in [prototype/flutter_app](prototype/flutter_app/README.md). It includes a responsive case overview, document inventory, evidence comparison and action-plan screens. It is a UI-only prototype; upload, OCR, backend and map integrations are not connected.


## Mobile engineering standards

The Flutter client targets Android and iOS as equal first-class platforms. See [mobile engineering standards](architecture/mobile-engineering-standards.md) and the [Android/iOS CI workflow](.github/workflows/flutter-mobile.yml). Native runner projects are generated from the Flutter package; production readiness is gated on CI builds and real-device verification.


### Mobile document viewer foundation

- [Document Viewer and Evidence Overlay Architecture](architecture/document-viewer-and-evidence-overlay.md): immutable originals, derivatives, page coordinates, review provenance and security boundaries.
- [Document Viewer Acceptance Test Matrix](research/document-viewer-acceptance-test-matrix.md): synthetic cross-platform import, rendering, geometry and failure cases.
- [ADR 0003: Document Rendering and Native File Import](architecture/decisions/0003-document-rendering-and-import.md): pdfrx and native file-selector decision, pending CI/device validation.

## Shareable showcase prototype

- [Showcase Prototype Plan](product/showcase-prototype.md): demo journey, planned modules, data-storage approach, login and upload limitations, AI/OCR boundaries, and incubation-readiness sequence.
- [Flutter UI Prototype](prototype/flutter_app/README.md): current application workspace source.

The showcase is being developed in demo mode with synthetic data. It is not a hosted public demo, and production authentication, secure cloud file storage, OCR and live government integrations are not active.

## Android preview builds

- Pull requests and pushes to `main` build an installable debug APK. Download it from the successful `Flutter mobile quality` workflow run under Artifacts. Artifacts expire after 14 days.
- Version tags create signed Android preview releases on the [GitHub Releases page](https://github.com/jibronacip/tamilnadu-land-intelligence/releases). The first release requires the protected Android upload-keystore secrets described in [Delivery, Data and Cloud Operations](product/delivery-data-operations-plan.md).
- Preview builds are demo-only until hosted authentication and backend services pass their release gates. Use synthetic data only. Do not upload real land records, identity documents or credentials.
