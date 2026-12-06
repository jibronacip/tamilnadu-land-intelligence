# Engineering Task Tracker

This is the central engineering task tracker. Keep actionable engineering work,
status, priority, dependencies, acceptance criteria, and the next ready task
here. Product scope remains in [product/roadmap.md](product/roadmap.md) and
[implementation/mvp-plan.md](implementation/mvp-plan.md). Link to those sources
instead of copying their detailed requirements.

## Status definitions

- **Ready:** Scope and acceptance criteria are clear, dependencies are met, and
  the task may be planned and executed under `AGENTS.md`.
- **In progress:** Work has started; record the owner/session and current
  blocker or progress in the implementation log.
- **Blocked:** A named dependency or user decision prevents progress. State what
  will unblock it.
- **Done:** Every acceptance criterion passed and evidence is recorded in the
  implementation log.
- **Deferred:** Intentionally out of the current sequence; include the reason
  or condition for reconsideration.

Priority: **P0** release/safety blocker, **P1** foundational or current milestone,
**P2** valuable follow-up, **P3** optional. Priority alone does not imply
approval; only explicitly requested tasks or tasks marked Ready are authorized
for autonomous execution within scope.

## Current task

**Active product task:** PROD-005 remains in progress at the user's direction. REL-002 is now also in progress at the user's direction to prepare a controlled Supabase + Render pilot. The user explicitly asked to move beyond the comparison workflow and begin the next roadmap capability, the grounded assistant. PROD-004 is Deferred by user direction with its remaining comparison-decision persistence and migration validation recorded as follow-up work. PROD-001, PROD-002 and PROD-003 remain In progress in parallel with their identity, infrastructure, benchmark and device-validation gates. The
user has asked to pause project-manager work and focus on the Tamil Nadu Land
Intelligence product. ENG-003 remains Blocked and paused, not the active task.
The backend extraction/review API has passed its automated tests. PROD-005 now includes migration 0023, a dedicated source OCR queue, immutable extraction-run/page/text-region records, permission rechecks at claim and persistence, checksum-bound page/region provenance, derivative and private text-payload cleanup during revocation, and an authenticated exact-page citation-search endpoint backed by the internal retrieval service. The endpoint is not a global index and is gated by display/automated/commercial permissions. Latest backend suite: 232 tests total, 226 passed, 0 failed, 6 expected skips. Flutter now has
case-scoped document listing, authenticated streamed upload, extraction models,
API repositories/providers, a field-review screen with append-only review
history, and multi-page source review that includes pages with no OCR text. The screen is wired into the router and only enables review for
owner/editor/reviewer roles. Flutter 3.50.1 and Dart 3.14.0 are installed in a
project-local user tools directory. Changed Dart files pass formatting, `flutter
analyze` reports no issues, and all 130 tests across 26 test files pass. Backend
checks pass with 179 tests passing, 0 failing and 4 PostGIS-dependent tests
skipped when the real OCR integration flag is enabled. The backend integration
test passes against a disposable migrated PostgreSQL database and local private
storage. It verifies streamed upload, quarantine, a clean-scan queue transition,
real PaddleOCR inference on a synthetic Tamil-English image, page derivatives,
source-linked extraction, append-only correction and raw OCR integrity.
A configured mobile smoke test using a development identity and scanner remains
outstanding because no development identity configuration is available. The
backend OCR queue, lease-based worker, bounded retry policy, page metadata and
source-linked region persistence are now implemented under PROD-002. PaddleOCR
3.7.0 / PP-OCRv5 Tamil-English is the accepted self-hosted baseline. PROD-003
now adds an authenticated, SHA-256-verified private page-preview endpoint and
Flutter source-page OCR bounding-box overlays. The
project-local Python 3.12 runtime and PaddleOCR 3.7.0 model are installed. Real
Tamil-English inference passed on synthetic PNG and PDF fixtures, and a real
upload-to-scan-to-OCR-to-review backend integration test passed. The OCR worker
remains disabled by default until the configured ClamAV service and private
storage deployment are ready. Representative land-record accuracy benchmarking
and the configured mobile identity smoke test remain. Do not mark PROD-001 Done
until the mobile smoke test passes.

## Task queue

| ID | Priority | Status | Area | Task | Depends on | Acceptance criteria |
| --- | --- | --- | --- | --- | --- | --- |
| ENG-000 | P1 | Done | Cross-cutting | Create and review the Codex project manager workflow. | User approval | Five requested files exist; they preserve existing documentation and changes; internal links and consistency are reviewed; `git diff --check` and the new-file whitespace scan pass. |
| ENG-001 | P2 | Deferred | Flutter | Split shared workspace components into focused component files. | Complete ENG-002 first; then re-evaluate priority and approval | Shared components are extracted without changing visible behavior; relevant Flutter tests pass; `dart format` and `flutter analyze` pass; diff review finds no unresolved issues. Deferred until the isolated local environment is validated. |
| ENG-002 | P1 | Deferred | Infrastructure / Backend / Flutter | Validate the isolated local development environment end to end. | Re-evaluate after Phase 1 manager; approval to begin host-side validation; host prerequisites and physical Android device available | See acceptance criteria below. Host installation, privileged operations, secrets, LAN exposure, and destructive actions remain approval-gated. |
| ENG-003 | P1 | Blocked | Cross-cutting / Infrastructure | Implement Project Manager Phase 1: persistent task state, one genuine Codex implementation session, independent review session, bounded loop, recovery and CLI controls. | User authorization in current request; Node.js 22+ and compatible existing Codex CLI authentication | See Phase 1 acceptance criteria below. |
| ENG-004 | P1 | Proposed | Cross-cutting | Phase 2: parallel specialist agents with shared task ownership, dependency/lock management, isolated Git worktrees, handoffs, conflict detection and safe integration. | ENG-003 complete; explicit task authorization | Actual Codex sessions for backend, Flutter, infrastructure, QA and review; no role-only prompts presented as independent agents; concurrent tasks cannot claim the same task; worktrees are isolated and integration is reviewable. |
| ENG-005 | P2 | Proposed | Infrastructure / Cross-cutting | Phase 3: monitoring, dashboard and safe background operation. | ENG-003 complete; define local access and lifecycle expectations | Local dashboard reports progress, active agents/tasks, completed/failed work, approvals, tests and history; pause/resume/stop are reliable; stuck-session detection and recovery are observable; background mode remains bounded and local. |
| ENG-006 | P1 | Proposed | Cross-cutting | Phase 4: end-to-end autonomous engineering roadmap execution and integration. | ENG-003 and ENG-004 complete; ENG-005 controls available; roadmap task criteria and approval policy reviewed | Manager selects eligible tasks, coordinates specialists, validates tests, requests independent review, corrects bounded failures, integrates approved changes, updates tracking and continues; approval gates and resource caps are enforced end to end. |
| PROD-001 | P1 | In progress | Flutter / Backend | Connect Flutter document upload, extraction results and human field review to case-scoped backend documents. | Existing extraction/review API; Flutter 3.50.1 toolchain; authenticated identity and private storage configuration | List case documents; reserve and stream PDF/JPEG/PNG uploads with idempotency and bearer auth; show quarantine/scan status; parse extraction runs, source-page metadata and review history; submit all four review actions; enforce reviewer roles and correction values; refresh after review; preserve raw OCR; Flutter format, analyze, unit/widget tests and a reviewed integration smoke test pass. |
| PROD-002 | P1 | In progress | Backend / OCR / Flutter | Implement the private document page-processing and Tamil-English OCR pipeline that creates persisted extraction runs and source-linked fields after malware clearance. | PROD-001 upload/review API contract established; ADR 0010 accepted; final configured mobile smoke test continues in parallel | Clean documents enter a durable processing queue; only malware-clean files reach OCR; bounded page derivatives are generated with checksums and source coordinates; OCR runs record engine/version/languages; raw text regions retain confidence and exact page geometry; failures retry safely and remain visible; synthetic Tamil/English inference fixtures pass; no title or ownership conclusion is generated; worker tests and a full upload-to-review integration test pass. |
| PROD-003 | P1 | In progress | Backend / Flutter | Serve source-page derivatives securely and display interactive source-linked OCR region overlays during human review. | PROD-002 page derivative and coordinate-frame contract | Preview route requires active case membership and clean/available source version; verifies derivative SHA-256 and enforces private no-store response; Flutter loads preview with bearer auth; API returns every source page, including pages with zero OCR fields; page selector, previous/next controls and a lazy horizontal thumbnail strip navigate actual page numbers; thumbnails use an authenticated 1 MiB-capped endpoint with SHA-256 verification; empty pages show an explicit no-text state; OCR regions align to the canonical source coordinate frame; overlay colours reflect review state; tapping a region selects and highlights its field card; each field card also exposes a keyboard-operable highlight-on-source-page action; Tamil/English UI labels are localized; backend integration, Flutter analyze and widget tests pass. |
| PROD-004 | P1 | Deferred | Flutter / Backend | Replace the static extent comparison sample with a live, source-linked comparison workflow for reviewed document fields. | PROD-001 extraction/review contract; PROD-003 source-page provenance | Implemented live case-scoped comparison, human OCR field classification, source-page links, unreviewed/rejected/unreadable visibility and neutral difference detection. Deferred at the user's direction to advance the roadmap. Follow-up: persist a human comparison outcome and rationale, add end-to-end widget coverage for live grouped data, and validate migration 0019 on a disposable database. |
| PROD-005 | P1 | In progress | Flutter / Backend / Product / Research | Build the source foundation for a grounded Tamil Nadu land-record assistant. | Official source register; source-governance and privacy requirements | Done in this slice: bilingual searchable catalogue; public read-only API; immutable metadata versions/history; six curated metadata-only seeds; API-backed Flutter repository. New: source-version-specific append-only permission decisions; six link-only defaults; manual-file ingestion gated by current storage permission, exact evidence checksum, publisher origin and file signature; private source storage with SHA-256; append-only scan events/outbox; ClamAV source scan worker; source namespace included in orphan reconciliation. Full migration chain 0001-0021 and disposable PostgreSQL + private storage ingestion/clean-scan flow validated. Revocation/deletion slice now adds migration 0022, an internal append-only revocation operation, durable deletion jobs, scan/deletion lease coordination, immutable deletion events and bounded retries. Full migration chain 0001-0023 and backend suite (228 total, 222 passed, 6 expected skips) validated. Migration 0023 adds permission-gated source OCR, immutable page/region provenance and a private checksum-bound text payload; raw OCR text is not stored in database rows. Revocation removes original files, text payloads and page derivatives. Remaining: authenticated human reviewer roles/invocation and revocation-evidence review procedure, real ClamAV deployment, a bounded global retrieval index/search across approved sources, source freshness enforcement, human source review and English/Tamil retrieval evaluation. No seeded source is approved for ingestion. No generated legal answer until all gates pass. |
| REL-001 | P1 | In progress | Flutter / GitHub Actions / Release | Automate verified Android preview distribution and keep local, GitHub source and downloadable builds aligned. | Stable app identity and signing-key setup | Android/iOS IDs aligned; CI uploads debug APK artifacts for 14 days; version tags build signed APKs, publish SHA-256 and create GitHub pre-releases; binaries and keys remain out of Git; release notes enforce demo-only data boundaries. First public release remains blocked until reviewed code reaches main and the four signing secrets are configured. |
| REL-002 | P1 | In progress | Infrastructure / Backend / Flutter / Auth | Prepare the Supabase + Render invited pilot without AWS, preserving a later AWS migration path. | Supabase project created; current backend migrations and Flutter app contracts | Supabase Auth integration in Flutter uses secure session/PKCE storage and password recovery; backend validates Supabase issuer/audience/JWKS/role; Supabase-compatible unversioned S3 adapter; Render Blueprint and migration procedure; all local tests pass. Remaining: confirm region/PostGIS/signing key/redirect allowlist, configure SMTP for external testers, deploy API, run migrations on Supabase, test two-user authorization and document-processing worker hosting. No real land documents until scanning/deletion workers are deployed. |

### ENG-003 Phase 1 acceptance criteria

1. Project-isolated Node package uses the official `@openai/codex-sdk`, pinned
   and tested against the existing Codex CLI version. Reuse local CLI
   authentication without requesting, reading, storing or logging credentials;
   document host-local and future Dev Container constraints.
2. Manager startup reads `AGENTS.md`, `ROADMAP.md`, `TASKS.md`,
   `IMPLEMENTATION_LOG.md`, `DECISIONS.md`, and the durable manager goal before
   selecting work. The task selector honors priority, dependencies, status, and
   acceptance criteria in `TASKS.md`.
3. The implementation and reviewer use distinct SDK `Thread` sessions with
   separate persisted IDs. Separate Codex permission profiles constrain the
   implementation to repository workspace writes and the reviewer to reads;
   both use on-request approval and never escalate or disable sandboxing.
4. The bounded loop performs implementation, verifies reported test commands
   against successful SDK `command_execution` events, captures evidence,
   requests independent review, allows at most one correction/re-review cycle,
   and marks a task Done only when all acceptance criteria and review pass.
   Unclear results or approval requests leave the task incomplete.
5. Persistent state records active task, ownership/stage, session IDs, status,
   attempts, elapsed time, token usage when available, and an execution log.
   State writes are atomic and private; concurrent manager runs cannot claim
   the same work.
6. CLI supports status/next, run, resume, pause, and stop. Runtime, turn,
   task, and correction limits are configurable within hard caps. Token usage
   is accumulated from SDK turn-completion events and blocks subsequent turns
   at the configured aggregate threshold; the inability to stop within a turn
   is documented. Interrupted sessions can resume through persisted SDK thread
   IDs when the worktree matches the last completed-turn checkpoint.
7. Enforce a clean-worktree precondition before autonomous code changes;
   prohibit commits, pushes, production actions, secrets, sudo, unrestricted
   host access, destructive filesystem/database operations, and approval
   bypasses. Persist a pending approval/blocker instead of attempting a gated
   operation.
8. Automated tests cover task selection/dependencies, persistence, locking,
   bounded transitions, review rejection/correction, recovery, and safety
   gates. Documentation explains installation, existing CLI auth reuse, usage,
   limits, state location, and limitations. `git diff --check` and relevant
   package tests pass, and an independent Codex reviewer approves the final
   diff.

**Current blocker:** The SDK now initializes and creates real threads under
the existing sandbox and approval controls. However, the controlled synthetic
run consumed 131,506 reported tokens in one implementation turn, exceeding the
approved 50,000 threshold. The manager stopped before reviewer creation. Token
usage is only available after turn completion. ENG-003 remains Blocked until
the user decides whether to approve a higher aggregate threshold or use a
different supported model/runtime configuration. The independent Codex review
of the manager diff is still outstanding.

### ENG-002 acceptance criteria

This task remains in the tracker for after the manager milestone:

1. Verify host requirements (container engine/client versions, CPU, memory, and
   disk) against `.devcontainer/devcontainer.json` without installing host
   software.
2. Build and open the Dev Container successfully using the committed
   configuration.
3. Verify Node 22, npm 10+, Java 21, Flutter 3.50.1, Dart 3.14.0, Android
   platform-tools, API 36, and build-tools 36.0.0; document discrepancies.
4. Start the existing PostgreSQL/PostGIS service, confirm health and PostGIS
   3.7 availability, and retain the existing named data volume.
5. Apply all pending backend migrations successfully and confirm migration
   state.
6. Run backend `npm run check` and full `npm test`, including applicable
   PostGIS integration tests; report results.
7. Run the documented Flutter format check, `flutter analyze`, and
   `flutter test`; report results.
8. Build and install the debug APK, then validate launch and a documented smoke
   path on a physical Android device. Record device/OS, connection method,
   outcomes, and limitations.
9. Resolve in-scope repository configuration defects and rerun affected checks.
   Do not mark any criterion passed without evidence.
10. Review the final diff, preserve existing data and work, and log evidence and
    follow-ups. If approval is unavailable for a gated operation or no physical
    device is available, leave the task incomplete and record the blocker.

Host installation, privileged operations, secret handling, LAN exposure, and
destructive database or volume actions remain approval-gated.

## Task template

Copy this template into the queue when adding a task. Keep criteria observable
and link relevant existing requirements, test plans, code, and ADRs.

```markdown
| ENG-### | P1 | Proposed | Backend / Flutter / Infrastructure / Cross-cutting | Short outcome | ENG-### or none | 1. Observable criterion. 2. Relevant checks pass. |
```

New tasks should be Proposed until their scope, dependencies, and acceptance
criteria are clear. A task explicitly approved by a user may be marked Ready.
After each completed or blocked task, update statuses and name exactly one next
Ready task, or state that none is ready and identify the next Proposed candidate
if one exists. Do not move a task from Proposed to Ready solely to authorize
yourself to perform it; the user must approve it or it must already be within an
explicit user-authorized scope. A Ready task does not override approval gates
for host installation, privileged operations, secrets, destructive actions,
production changes, or Git pushes.

**Current product focus:** PROD-005 remains the active product implementation task. REL-001 is in progress for delivery automation, app identity and APK distribution. The Android release workflow now builds with the live Render/Supabase public app configuration, but GitHub repository Variables, stable signing Secrets and custom Supabase SMTP are still required before an invited APK can be published. REL-002 is in progress for the Supabase + Render invited pilot. The local worktree remains the implementation source; reviewed code must reach GitHub before CI/release automation runs. **PROD-005 is the active user-authorized roadmap task.** The bilingual Sources workspace reads the public versioned metadata registry when API_BASE_URL is configured. Six official sources are link-only. Source-version-specific permission records, private manual-file ingestion, malware scan queue, append-only revocation/deletion, permission-gated Tamil-English OCR, immutable page/region provenance and an internal checksum-verified citation retrieval service are implemented. The pipeline refuses all current seeded sources because no written reproduction permission is recorded. The revocation operation remains internal. The exact-page search route is OIDC-protected. A new authenticated cross-source search route performs a bounded scan of at most 25 candidate pages and rechecks permission, scan state, deletion state and payload/region checksums before returning cited OCR regions. It returns no generated answer. The six seeded sources remain link-only, so the approved corpus is empty. A persistent retrieval index, freshness policy, authenticated human reviewer roles and evidence-review procedure remain required before production. The assistant remains retrieval-only and does not generate answers. Continue PROD-001/002/003 only on their existing identity, malware/private-storage, OCR benchmark and device-validation gates. PROD-004 is deferred with its remaining comparison-decision persistence and migration validation recorded above. ENG-003 remains Blocked and paused at the user's direction. Do not resume manager work. No separate task is marked Ready. The next PROD-005 candidate is a persistent permission-aware retrieval index, followed by source freshness enforcement, authenticated human source review and English/Tamil retrieval evaluation. Generated answers remain disabled.
