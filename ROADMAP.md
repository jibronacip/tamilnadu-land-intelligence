# Engineering Roadmap

This roadmap sequences engineering work and operational foundations. It does
not replace the product direction in [Product Roadmap](product/roadmap.md) or
the delivery plan in [MVP Implementation Plan](implementation/mvp-plan.md).
`TASKS.md` is the authoritative, actionable engineering queue.

## Current foundation

- Product, domain, legal-safety, and architecture references are established.
- A Node.js/PostgreSQL backend foundation and a Flutter prototype exist.
- CI, local Compose services, and a Dev Container provide development
  foundations; verify actual local and CI behavior before describing it as
  verified.
- Existing implementation status and unverified work are documented in module
  READMEs and architecture documents.

## Autonomous AI Project Manager milestone

This is a separate engineering milestone that will eventually coordinate the
full product engineering roadmap. Project-manager development is currently
paused at the user's direction. Product implementation takes priority until
the user asks to resume manager work. Phase-level tasks and acceptance criteria
live in `TASKS.md`.

### Phase 1 — Local bounded execution loop (paused)

- Use the official Codex TypeScript SDK with the existing local Codex CLI
  authentication where supported.
- Persist project/task state and actual SDK session IDs.
- Run one implementation session followed by an independent read-only review
  session, with bounded retries, runtime and token use.
- Provide local CLI status, run, resume, pause and stop commands. No elaborate
  dashboard in this phase.

### Phase 2 — Genuine parallel specialists

- Create actual separate Codex sessions for backend, Flutter, infrastructure,
  QA and review.
- Add shared ownership/locks, dependency coordination, structured handoffs,
  isolated Git worktrees and conflict-safe integration.

### Phase 3 — Recovery and dashboard

- Add monitoring, stuck-agent detection, reliable recovery, local dashboard and
  bounded background operation.
- Show project progress, agents/tasks, approvals, test outcomes and execution
  history; provide pause/resume/stop controls.

### Phase 4 — Roadmap execution

- Coordinate ready tasks across the full engineering roadmap, run checks,
  correct bounded failures, obtain independent review, integrate changes and
  update project tracking.
- Preserve all approval gates and resource limits. The manager must not claim
  deployment, publication, data access or task completion without evidence.

## Engineering milestones

### E0 — Reproducible development and quality gates

- Keep backend and Flutter setup reproducible with committed lockfiles and
  documented runtime pins.
- Keep local development services, CI checks, and developer instructions
  aligned.
- Establish a reliable baseline for formatting, static analysis, unit tests,
  integration tests, and mobile builds. Track unavailable checks explicitly.

### E1 — Safe case workspace foundation

- Complete and verify authentication, authorization, case access, and data
  lifecycle behavior across API and client boundaries.
- Preserve auditability and deletion behavior; test tenant/case isolation.
- Do not connect production identity or storage services without the applicable
  architecture, security, and approval gates.

### E2 — Document handling and evidence provenance

- Connect document workflows incrementally across Flutter and backend
  interfaces.
- Preserve immutable originals, provenance, explicit user confirmation, and
  review history for extracted fields.
- Use synthetic fixtures and verify bounded processing, private storage,
  scanning, and deletion before real-data use.

### E3 — Evidence comparison and safe guidance

- Build comparison and guidance around traceable sources, uncertainty, and
  human review.
- Use the relevant synthetic casebooks and safety tests.
- Do not produce title certification, automatic fraud findings, or unsupported
  legal conclusions.

### E4 — Controlled pilot readiness

- Meet the product roadmap release gates for reliability, privacy, security,
  usability, and expert review.
- Complete the cloud and data-source decisions required for the chosen pilot.
- Keep deployment and external submissions behind explicit approval.

## Planning and completion

Create and sequence specific work in `TASKS.md`, linking each task to the
relevant existing specifications and ADRs. A milestone is not complete merely
because a demo works: record evidence against its acceptance criteria and the
release gates in the product roadmap, MVP plan, and applicable test plans.
