# Development Guide

This guide defines how to set up, understand, test and extend Tamil Nadu Land Intelligence. It is written for first-time contributors as well as maintainers.

## Project status

This repository is under active development. Some areas contain research, architecture proposals or prototypes rather than production services. Follow the status stated in each module's README. Do not assume a documented design is already implemented.

## Before you start

1. Read the root [README](README.md) for the product mission and boundaries.
2. Read [CONTRIBUTING.md](CONTRIBUTING.md) before changing files.
3. Identify the module you intend to work on and read its local README.
4. Check open issues and existing architecture decisions before proposing a new dependency or parallel implementation.
5. Use synthetic or anonymised data only.

## Repository layout

| Area | Responsibility |
|---|---|
| `product/` | Product requirements, user journeys and release scope |
| `domain/` | Tamil Nadu land concepts, record types and terminology |
| `legal/` and `research/` | Legal research, official sources and verification notes |
| `scenarios/` and `workflows/` | Synthetic citizen cases and process guidance |
| `architecture/` | System design, data contracts and architecture decision records |
| `implementation/` | Delivery plan, test plan and release gates |
| `prototype/flutter_app/` | Flutter mobile application prototype |
| `backend/` | Backend persistence foundation and service implementation |

Keep module-specific setup instructions in that module's README. Keep cross-project engineering standards here.

## Setup expectations

A contributor should be able to identify, before installing anything:

- Supported operating systems and required tool versions.
- Required and optional dependencies.
- Exact commands to install dependencies, configure local settings, run checks and start the module.
- Whether a service such as PostgreSQL, object storage or an identity provider is required.
- How to use synthetic fixtures and reset local development data.
- Known platform limitations and troubleshooting steps.

Do not make contributors guess environment variable names, service ports, database setup or required SDK versions. Provide a committed `.env.example` when a module needs environment variables. Never commit a real `.env` file or secret.

## Reproducible development

The project should progressively adopt these practices as each module becomes executable:

- Pin or constrain supported runtime and SDK versions. Keep version pins consistent across local instructions and CI.
- Use the package manager's lockfile and commit it for applications and services.
- Provide one documented, repeatable path for a clean local setup.
- Prefer local containers or documented disposable services for infrastructure dependencies.
- Provide synthetic seed data and test fixtures. Never require access to real citizen records.
- Make setup, test and cleanup commands safe to repeat.
- Keep generated files, caches, build outputs, credentials and local databases out of Git.
- Document optional tools separately from mandatory prerequisites.

Do not add Docker, a development container, or another tool merely for appearance. Add it when it makes setup more reliable and maintainable, and document how contributors use it.

## Cloud and operational architecture

Read [Cloud-Native Engineering Principles](architecture/cloud-native-engineering-principles.md) and [ADR-006](architecture/decisions/0006-cloud-ready-modular-architecture.md) before introducing cloud services, queues, caches, telemetry, deployment automation or distributed components. Prefer local development paths and measured operational value. Do not introduce infrastructure solely to follow a trend.

## Quality gates

Every executable module should provide:

1. A formatting command.
2. Static analysis or linting.
3. Unit tests for core logic.
4. Integration tests for external boundaries such as databases and storage.
5. A documented local verification command.
6. CI checks that run the same relevant quality gates.
7. Clear failure output and actionable troubleshooting notes.

Changes to data models, OCR, evidence matching, access control, deletion or legal decision logic need focused regression tests. Do not weaken or skip a quality gate to make a build pass.

## Architecture and dependencies

- Reuse existing modules and interfaces before introducing another implementation.
- Record significant decisions in `architecture/decisions/` with context, options, trade-offs and consequences.
- Explain why a new dependency is needed. Prefer maintained, well-supported packages.
- Keep secrets, credentials and personal data out of source code, test output and logs.
- Keep mobile clients separate from direct database access. Server-side authorization must protect every case and document operation.
- Preserve source provenance and uncertainty in all document and evidence workflows.

## Open-source contribution workflow

1. Pick a focused issue or describe the problem before making a broad change.
2. Check existing code, documentation and architecture decisions.
3. Make the smallest coherent change.
4. Add or update tests and documentation.
5. Run the module's documented checks.
6. Open a pull request with the problem, approach, verification performed, limitations and screenshots where useful.
7. Disclose any checks you could not run. Never claim a test passed when it was not run.

A pull request should not combine unrelated refactors, product changes and dependency upgrades unless there is a clear reason.

## Documentation standard

Documentation is part of the implementation. Keep it accurate when behaviour changes.

- Use plain language and explain domain-specific terms.
- Include copyable commands and expected outcomes.
- State whether a feature is planned, prototyped, implemented, CI-verified or device-verified.
- Link to the relevant source, test, issue or architecture decision.
- Explain limitations and known failure modes.
- Avoid claiming production readiness without release evidence.

## Data, privacy and legal safety

- Use invented or properly anonymised land records in examples and tests.
- Never upload real deeds, patta records, identity documents, signatures, addresses or case files to this public repository.
- Do not commit API keys, passwords, tokens, private keys, database dumps or unredacted logs.
- Do not build unauthorised scraping, CAPTCHA bypass or credential-reuse workflows for government portals.
- Treat OCR output as unverified until a person reviews it.
- Keep registered instruments, revenue mutations, current revenue entries and other evidence types distinct.
- Do not turn a mismatch into an automated title, ownership, fraud or encroachment verdict.
- Verify legal and administrative claims against current official sources. High-stakes guidance requires qualified review before public release.

## Current module entry points

- Mobile prototype: [Flutter app README](prototype/flutter_app/README.md)
- Backend foundation: [Backend README](backend/README.md)
- Product scope: [MVP plan](implementation/mvp-plan.md)
- Data model: [Data model](architecture/data-model.md)

This guide is a project standard. Module-specific commands remain in their respective READMEs and must reflect what has been verified.
