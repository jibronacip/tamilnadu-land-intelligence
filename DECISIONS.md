# Engineering Decisions

This file records project-management decisions and indexes engineering
decisions. Detailed architecture and product decisions stay in their existing
source documents; do not overwrite or copy them here. New significant technical
decisions should use a numbered ADR under `architecture/decisions/` and be
linked below.

## Project management decisions

### PM-001 — Central engineering task tracker

- **Decision:** `TASKS.md` is the single current queue for actionable engineering
  tasks, statuses, dependencies, acceptance criteria, and next-ready selection.
- **Reason:** Keep cross-session execution and progress visible in the
  repository, without depending on chat history.
- **Consequences:** Update the task status and implementation log after each
  task attempt. Product roadmap and MVP scope remain in their existing files.

### PM-002 — Session startup and completion records

- **Decision:** Repository instructions require every Codex session to read
  `AGENTS.md`, `ROADMAP.md`, `TASKS.md`, `IMPLEMENTATION_LOG.md`, and
  `DECISIONS.md`, inspect the working tree, and update tracking after work.
- **Reason:** Make the repository itself the durable handoff between sessions.
- **Consequence:** The workflow depends on Codex honoring the repository
  instructions at session start; these files do not configure the Codex client
  or create an external session hook.

### PM-003 — Specialist labels and actual subagents

- **Decision:** Backend, Flutter, infrastructure, and code-review labels define
  responsibilities. Report a specialist subagent only when one was actually
  spawned; otherwise describe the review as role-based.
- **Reason:** Keep review and delegation reporting accurate.

### PM-004 — Local Codex SDK runtime for the project manager

- **Decision:** Build the first manager as a host-local Node.js package under
  `engineering/project-manager/`, using the official `@openai/codex-sdk` to
  spawn the installed Codex CLI and reuse its existing local authentication.
  Pin the SDK to the locally available CLI version. Keep manager dependencies
  separate from backend and Flutter packages.
- **Evidence:** At implementation planning, the host reports Node.js 26.2.0 and
  `codex-cli 0.174.0`. The Dev Container provides Node.js 22 but does not install
  Codex CLI or mount host authentication. The official TypeScript SDK wraps the
  CLI, supports distinct `startThread`/`resumeThread` sessions and streamed
  events. It does not supply the project's task queue, locks, execution loop,
  worktree coordination or UI.
- **Safety:** Keep credentials inside the existing Codex CLI authentication
  store; do not read or copy credential files or pass arbitrary process
  environment variables. Use separate Codex permission profiles constrained to
  repository workspace-write for implementation and read-only for review, with
  on-request approval, secret-path denials, and bounded execution. Fail closed
  if active user, project, or system config selects legacy sandbox settings
  that would override these profiles. Never use `danger-full-access` or bypass
  approval.
- **Consequence:** The initial manager is host-local. Running it inside the Dev
  Container requires a separately approved, documented Codex CLI/auth setup;
  host credentials will not be mounted automatically.

### PM-005 — SDK token budget is enforced between turns

- **Decision:** Count input and output tokens from each SDK `turn.completed`
  event. Stop before starting another turn once the aggregate configured
  threshold is reached. Do not claim this is a hard per-turn generation cap.
- **Evidence:** The SDK exposes usage with completed-turn events, not a live
  token stream. A controlled local run reported 131,506 tokens in one turn
  against the 50,000 threshold. The manager stopped before starting the
  reviewer.
- **Safety:** Keep the 50,000 default and hard configuration ceiling unless the
  user explicitly approves a change. Never undercount input tokens to make the
  threshold appear enforceable.
- **Consequence:** One SDK turn can exceed the configured aggregate threshold.
  A higher limit or a different supported model/runtime requires an explicit
  user decision. Independent review remains outstanding until the resource
  budget is resolved.

## Existing architecture decision index

- [ADR 0001 — Flutter state and routing](architecture/decisions/0001-flutter-state-and-routing.md)
- [ADR 0002 — Mobile localisation](architecture/decisions/0002-mobile-localisation.md)
- [ADR 0003 — Document rendering and import](architecture/decisions/0003-document-rendering-and-import.md)
- [ADR 0006 — Cloud-ready modular architecture](architecture/decisions/0006-cloud-ready-modular-architecture.md)
- [ADR 0007 — Identity provider](architecture/decisions/0007-identity-provider.md)
- [ADR 0008 — Cloud provider evaluation for India](architecture/decisions/0008-cloud-provider-evaluation-india.md)
- [ADR 0009 — Spatial data and parcel geometry](architecture/decisions/0009-spatial-data-and-parcel-geometry.md)
- [ADR 0010 — Private Tamil-English document OCR pipeline](architecture/decisions/0010-private-tamil-english-document-ocr.md)
- [ADR 0011 — Official-source extraction provenance](architecture/decisions/0011-official-source-extraction-provenance.md)
- [ADR 0012 — Application identity and Android distribution](architecture/decisions/0012-application-identity-and-android-distribution.md)
- [ADR 0013 — Supabase + Render invited pilot](architecture/decisions/0013-supabase-render-invited-pilot.md)

Consult the relevant ADR before implementation. Proposed or deferred choices
remain proposed or deferred; this index does not promote them to accepted
decisions.
