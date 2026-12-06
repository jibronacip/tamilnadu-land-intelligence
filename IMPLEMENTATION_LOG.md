# Implementation Log

This log preserves engineering progress across Codex sessions. Add a dated
entry after each task attempt, including blocked attempts. Update its task status
in [TASKS.md](TASKS.md), and include enough evidence for another session to
resume without relying on chat history.

## Entry format

Each entry should state the task ID and outcome, summary of files/behavior
changed, checks actually run and their results, diff review findings and
resolution, whether an actual specialist subagent participated or only a
role-based review was performed, unresolved follow-ups, and the next ready task
(or state that none is ready). Never claim an unrun check passed.

## Entries

### 2026-12-05 — Create Codex project manager workflow

- **Outcome:** Tracking and operating instructions created; no product
  implementation task was performed.
- **Files:** `AGENTS.md`, `ROADMAP.md`, `TASKS.md`,
  `IMPLEMENTATION_LOG.md`, `DECISIONS.md`.
- **Checks:** `git diff --check` passed for the tracked working-tree diff. A
  trailing-whitespace scan of all five new files also passed (the files are
  untracked, so ordinary `git diff --check` does not include them).
- **Review:** Read all five files and checked their guidance against
  `CONTRIBUTING.md`, `DEVELOPMENT.md`, the existing product roadmap, MVP plan,
  test/security plans, module READMEs, and linked architecture decisions. No
  contradictions or missing internal decision links were found. Existing
  documentation and unrelated working-tree changes were preserved.
- **Agent participation:** No specialist subagents; role-based review by the
  primary agent.
- **Follow-ups:** `ENG-001` is a Flutter refactor, now deferred until local
  environment validation is complete.
- **Next ready task at that time:** None. `ENG-001` was Proposed and needed
  approval; `TASKS.md` now records the current priority and next task.

### 2026-12-05 — Prioritize local environment validation

- **Outcome:** Added `ENG-002` as the P1 end-to-end Dev Container and local
  environment validation task. Deferred the earlier Flutter component refactor
  (`ENG-001`) until after environment validation.
- **Repository review:** Read the manager/tracking files, Dev Container
  configuration and Dockerfile, both Compose files, development guide, backend
  scripts and tests, Flutter README and tests, and backend/Flutter CI workflows.
  The documented pins are Node 22/npm 10+, Java 21, Flutter 3.50.1/Dart 3.14.0,
  Android API 36/build-tools 36.0.0, and PostGIS 17-3.7. The existing docs say
  physical-device validation remains outstanding.
- **Checks:** No host, container, migration, backend test, Flutter, or device
  operations were run, per instruction. This entry records planning only.
- **Approval gates:** Host software installation, privileged operations, local
  secret/password handling, LAN binding, and destructive data/volume actions
  remain explicitly approval-gated. No host operation has been authorized or
  performed.
- **Next actionable task:** `ENG-002`, Proposed and awaiting approval to begin
  host-side validation. No task is Ready for execution yet.

### 2026-12-05 — Project Manager Phase 1 implementation

- **Outcome:** Implemented the isolated local manager package, task/state
  handling, bounded implementation/review loop, SDK adapter, CLI controls,
  safety profiles, recovery fingerprinting, tests, and usage documentation.
  `ENG-003` remains In progress because the controlled live SDK attempt below
  failed before session creation.
- **Files:** Added `engineering/project-manager/` with pinned SDK dependency,
  CLI, manager/state/tracker/runtime modules, tests, and README; updated
  `TASKS.md`, `DECISIONS.md`, and `.gitignore`.
- **Checks:** `npm test` passed (3 test files); `npm run check` passed;
  `npm audit --offline --audit-level=moderate` reported 0 vulnerabilities;
  `git diff --check` passed; trailing-whitespace scan of manager sources, tests,
  docs, and tracking files found none. CLI `status` and `next` both ran; no task
  is Ready.
- **Review:** An actual independent specialist reviewer subagent inspected the
  implementation. It found issues with test-event evidence, crash ordering,
  resume locking, legacy sandbox config, and resume fingerprints. Those were
  corrected and covered by tests. Its final review reported no remaining
  actionable findings.
- **Live execution limitation:** The SDK adapter's `startThread`,
  `resumeThread`, and streamed event integration is covered with a fake SDK
  client. A controlled live attempt is recorded below; it failed before
  creating a session. Local CLI authentication was not inspected.
- **Safety:** No host software installation, privileged operation, credential
  access, deployment, commit, or push was performed. Existing unrelated
  modifications and untracked files were preserved.
- **Next actionable task:** Resolve the Codex CLI app-server initialization
  failure under the current sandbox and approval controls, then resume ENG-003.
  Phase 2 (`ENG-004`) remains Proposed; no task is Ready.

### 2026-12-05 — Controlled live SDK smoke attempt

- **Outcome:** Blocked before SDK session creation. ENG-003 remains In progress.
- **Base and isolation:** Active checkout was dirty and preserved. Its exact
  HEAD/base commit was `7fd0b4acf6f789624eefa63e110a29c8237de9be`; the Phase 1
  manager is untracked at that commit. Created a detached worktree at
  `/tmp/tamilnadu-land-intelligence-pm-smoke-7fd0b4acf6f` at that exact commit.
  The checkout was clean before the attempt and was removed only after status,
  staged diff, and unstaged diff all confirmed no work to preserve.
- **Checks before launch:** Manager config preflight passed. Profile construction
  checks passed for implementation workspace-write and reviewer read-only
  profiles, `on-request` approval, and disabled agent network access. These
  checks confirm configuration values only; they do not prove runtime
  enforcement.
- **Attempt:** Started one SDK implementation turn with a 60-second timeout and
  a one-task/one-turn/4,000-token bound. No SDK events were emitted and no thread
  ID was returned. Codex CLI exited with code 1:
  `failed to initialize in-process app-server client: Read-only file system (os error 30)`.
  It also reported that it could not create PATH aliases because the filesystem
  was read-only. No authentication or quota error was observed. No retry with
  broader permissions was made.
- **Persistence:** The blocked `SMOKE-001` attempt and error were saved at
  `/tmp/tamilnadu-land-intelligence-pm-smoke-state/.codex-project-manager/state.json`.
  Since no thread ID or event existed, interruption, recovery, session resumption,
  report creation, and live reviewer-profile enforcement could not be tested.
- **Cleanup and preservation:** The temporary worktree was clean at the base
  commit and removed. The active checkout retained its pre-existing modified
  and untracked files. No host software, secrets, production systems, commits,
  or pushes were used.
- **Review:** No implementation diff changed during this smoke attempt. The
  prior independent reviewer found no remaining actionable code findings.
- **Next actionable task:** Investigate a sandbox-compatible Codex CLI
  app-server initialization path without weakening the clean-worktree guard or
  bypassing sandbox/approval controls. Do not begin ENG-004.

### 2026-12-06 — ENG-003 manager hardening and controlled SDK validation

- **Outcome:** Manager reliability fixes are integrated into the working
  repository. ENG-003 remains Blocked because a final independent Codex review
  could not run within the approved token threshold.
- **Files:** Updated the manager CLI, SDK runtime adapter, execution loop, state
  store, tests, and README. Updated ENG-003 tracking and recorded PM-005 in
  `DECISIONS.md`.
- **Reliability fixes:** Resolve the installed Codex binary even when
  `~/.local/bin` is absent from the manager process PATH; verify the CLI version
  matches the pinned SDK and confirm existing CLI login without reading
  credentials; check task/turn/token limits before creating a new SDK thread;
  do not abort the child after a completed turn merely because the reported
  token threshold was exceeded; preserve the last completed-turn fingerprint
  after interruption; refuse resume without a trusted matching checkpoint;
  keep task-table Blocked status aligned with persisted state; validate copied
  project state and control-file actions.
- **Checks:** `npm test` passed (27 tests); `npm run check` passed;
  `npm audit --offline --audit-level=moderate` reported 0 vulnerabilities;
  actual CLI preflight verified `codex-cli 0.174.0` and the existing ChatGPT
  login; `git diff --check` passed.
- **Live SDK validation:** The SDK created a real implementation thread in an
  isolated synthetic fixture. The completed turn reported 131,506 tokens
  against the 50,000 threshold. The manager persisted the thread ID, token
  usage, elapsed time, worktree checkpoint and Blocked state, then stopped
  before creating a reviewer session. The implementation agent had edited
  only the synthetic fixture; it returned no structured completion report and
  no test command evidence, so the task was not accepted. A prior isolated
  full-project attempt reported 321,567 tokens in one turn and was also blocked.
- **Limitation:** SDK usage arrives only on `turn.completed`. The configured
  token threshold blocks subsequent turns but cannot prevent a single turn
  from exceeding it. The 50,000 threshold was not increased.
- **Review:** The manager source and tests were inspected locally. The required
  independent Codex review of the final manager diff remains outstanding.
- **Safety:** All live agent runs used isolated temporary projects. The original
  checkout's pre-existing changes were preserved. No credentials were read,
  no sandbox was weakened, and no commits, pushes, deployments or cloud
  resources were created.
- **Next:** Obtain the user's decision on a higher aggregate token threshold or
  an alternative supported model/runtime, then run the independent reviewer
  and complete ENG-003. Do not begin ENG-004 before ENG-003 is accepted.

### 2026-12-06 — PROD-001 Flutter document upload and extraction review integration (in progress)

- **Outcome:** Connected the Flutter Documents screen to case-scoped backend document listing and streamed upload. Added a routed extraction review screen for persisted OCR fields and human review events. PROD-001 remains In progress because Flutter toolchain checks and a full integration smoke test have not run.
- **Files:** Added `prototype/flutter_app/lib/features/documents/data/api_document_repository.dart`, `data/api_document_extraction_repository.dart`, `domain/document_extraction.dart`, `presentation/document_api_providers.dart`, `presentation/document_extraction_providers.dart`, and their tests. Added `presentation/document_extraction_review_page.dart`. Updated `core/network/api_client.dart` with authenticated streaming upload and idempotent JSON reservation retries, and updated `test/core/network/api_client_test.dart`. Updated `workspace/presentation/documents_page.dart`, `app/app_router.dart`, the supported file picker types and Flutter/backend READMEs. Narrowed root `.gitignore` patterns so a directory named `documents` inside Flutter source is not ignored. Added backend `package-lock.json` and copied the matching Flutter `pubspec.lock`.
- **Implementation details:** The upload client streams PDF/JPEG/PNG bytes with a 50 MiB client-side limit, an idempotency key, bearer authentication, exact content length and a 16-minute upload timeout. The Documents screen requires a signed-in session, configured API and a real case; only owner/editor roles see the upload action. Uploaded records show scan state and become navigable only after malware clearance and availability. The extraction screen loads runs, source-page dimensions, field confidence, OCR metadata and review history. Owner/editor/reviewer roles can confirm, correct, reject or mark a field unreadable. Corrections require a value and reason. Each action appends a server-side event; the raw OCR text remains visible and unchanged.
- **Checks:** Backend `npm ci --no-audit --no-fund` passed. Backend `npm test` passed: 167 passed, 0 failed, 3 skipped because `SPATIAL_TEST_DATABASE_URL` and a migrated PostGIS database were not configured. Backend `npm run check` passed. `git diff --check` and whitespace checks passed. Flutter `dart format`, `flutter analyze` and `flutter test` remain unrun because Flutter 3.50.1 and Dart 3.14.0 are not installed and host installation is approval-gated.
- **Known product blocker:** The backend has no document page-processing/OCR worker and no production OCR engine is configured. Uploads are scanned and stored, but they do not automatically generate extraction runs or fields. The app can display and review persisted extraction records once a trusted processor creates them. This is tracked as PROD-002 and requires an explicit Tamil/English OCR engine, data-processing and hosting decision.
- **Review:** Compared the mobile request paths and payloads with `backend/src/routes/documents.js` and `backend/src/routes/extractions.js`. Numeric database fields are parsed from either JSON numbers or decimal strings. The file picker now matches the backend's supported PDF/JPEG/PNG types. Flutter compilation and independent review remain outstanding.
- **Concurrent work preservation:** Separate Natham investigation changes appeared in the product worktree, including `backend/src/routes/natham-investigation.js`, its tests, `backend/docs/natham-investigation-triage.md`, a spatial immutability test, the reviewed-document field provider and migration `0016_natham_investigation_field_sources.sql`. These were not authored or modified as part of PROD-001 and were preserved. The case-scoped document screen and reviewed-field provider are wired into the existing case/Natham workflow.
- **Safety:** No production service, real property document, credential, host installation, privileged command, commit or push was used. Work remains in the isolated `work/product-document-evidence` worktree. The original checkout and its pre-existing changes were preserved.
- **Next:** Obtain the Flutter 3.50.1 toolchain through the approved isolated development environment, run format/analyze/tests, fix any findings, then execute a reviewed upload-to-review smoke test. PROD-002 is the next Proposed task after PROD-001. ENG-003 remains paused at the user's direction.


### 2026-12-06 — PROD-001 Flutter toolchain and validation checkpoint

- **Outcome:** Installed the repository-pinned Flutter 3.50.1 SDK and bundled Dart 3.14.0 in a project-local user tools directory. PROD-001 remains In progress because a reviewed upload-to-review integration smoke test still needs a configured development identity, private storage and an isolated migrated database.
- **Toolchain isolation:** Installed under `$HOME/.local/share/tli-tools/tamilnadu-land-intelligence/flutter-3.50.1`, outside the Git worktree. Verified the official release SHA-256 before extraction. Added a user-local `flutter-env.sh` that prepends this SDK to PATH and sets `PUB_CACHE` to a project-local cache. No global SDK, PATH file, system package, Android SDK or iOS toolchain was installed.
- **Dependency resolution:** `flutter pub get --enforce-lockfile` passed. The generated Flutter localization source files are ignored; the ARB catalogs remain the source of truth. Flutter added the build directory to analyzer exclusions.
- **Flutter checks:** Formatted the 22 changed Dart source and test files. `dart format --output=none --set-exit-if-changed` passed for those files. `flutter analyze` passed with no issues. All 24 test files were run explicitly with `flutter test`; all 121 tests passed. This includes the new streamed document upload and extraction/review repository tests. A stale Documents widget expectation was updated to match the current sign-in gate.
- **Backend checks:** Re-ran backend `npm test` with `DOCUMENT_FLOW_TEST_DATABASE_URL` set: 170 passed, 0 failed, 4 skipped. The skipped tests require a PostGIS-enabled database. `npm run check` passed. `git diff --check` passed.
- **Backend integration smoke:** Added `backend/test/document-flow.integration.test.js`, gated by `DOCUMENT_FLOW_TEST_DATABASE_URL`. Applied all 16 migrations to a disposable PostgreSQL cluster on loopback, then exercised real reservation, streamed PDF upload into local private storage, document listing, simulated clean scan, seeded synthetic OCR extraction, extraction retrieval, append-only correction and raw OCR immutability. The test passed. Scanner and OCR stages were test fixtures, not production workers. The temporary database and storage directory were deleted after the run.
- **Integration blocker:** `SPATIAL_TEST_DATABASE_URL` remains unset and PostGIS is not installed, so four spatial database tests remain skipped. The mobile app's Cognito client remains disabled until a development user pool and callback configuration are supplied; malware scanning also needs a configured ClamAV service for a production-like smoke test. No real property document or production service was used.
- **Platform limits:** Android SDK/build and physical Android device validation remain outstanding. iOS builds/signing require macOS and Xcode. This Arch Linux host was used only for Flutter analysis and tests.
- **Review and safety:** Fixed analyzer findings in the streaming transport type, picker call, nullable reason handling and Natham widget formatting. Preserved the concurrent Natham work and original checkout. No credentials were read, no production changes, commits or pushes were made.
- **Next:** Configure an isolated development identity and private storage, provision a disposable migrated test database, then run the reviewed upload-to-review smoke test. PROD-002 remains Proposed and needs an explicit OCR engine, data-processing, hosting and cost decision before implementation. ENG-003 remains paused at the user's direction.


### 2026-12-06 — PROD-002 private Tamil-English OCR pipeline (in progress)

- Outcome: Implemented a malware-gated OCR outbox, lease-based worker, bounded retry policy, PaddleOCR adapter, PDF/image rendering, private derivative storage and source-linked OCR persistence. The real PaddleOCR model has passed synthetic Tamil-English PNG and PDF inference. A real backend upload → scan fixture → OCR → extraction API → append-only review integration test passes. PROD-002 remains In progress because representative land-record benchmarking and a production-like ClamAV/storage deployment are outstanding.
- Engine decision: Added ADR 0010. PaddleOCR 3.7.0 / PP-OCRv5 Tamil recognition mode is the self-hosted baseline. It supports mixed Tamil/English text. The vendor's 94.2% Tamil score on its own 2,121-image test set is not treated as land-record accuracy. No property document or user data was sent to an OCR provider.
- Isolated runtime: Installed uv under the project-local tli-tools directory, Python 3.12.16 under the matching project tools directory, and an isolated ocr-venv. Pinned PaddlePaddle 3.2.0, PaddleOCR 3.7.0, pypdfium2 5.15.2 and Pillow 13.0.0. Added direct dependency pins and a frozen 71-package requirements lock. uv pip check passed. Model weights are cached under the project-local ocr-model-cache; the worker sets PaddleX's cache environment variable explicitly. No system Python, global package or privileged package installation was changed.
- Pipeline: Migration 0017 adds the OCR outbox event type, OCR processing status and safe error code. Existing malware-clean/available document versions are backfilled into the new queue. A clean ClamAV scan queues OCR in the same transaction; infected files are skipped. The worker uses SKIP LOCKED, row locks on the document and outbox rows, unique lease tokens, stale-lease recovery and five bounded attempts with exponential backoff. The worker verifies stored source byte count and SHA-256 before processing.
- Rendering and OCR: Added bounded PDFium and Pillow rendering with a 50 MiB source cap, 100-page cap, 200 DPI default, 4,096-pixel side cap, 8-million-pixel page cap, 100-million total pixel budget, 5,000 text-region cap, 15-minute processing timeout and four inference threads. Temporary source files use private permissions and are removed. Page derivatives are uploaded to private storage with SHA-256 checksums. Model download is the only external bootstrap traffic; source documents remain local/private.
- Data provenance: OCR output is saved as raw ocr_text fields with page number, dimensions, coordinate frame, language, confidence and normalized bounding box. English/Tamil language codes are inferred from the Unicode script present in each recognized region. Original OCR text remains unchanged after review. The worker does not infer title validity, ownership, parcel identity or legal conclusions.
- UI: Case document metadata now shows OCR state (queued, processing, succeeded, partial, failed or skipped). The extraction review screen continues to use the persisted field and review APIs.
- Tests: Added OCR worker unit tests, processor isolation/integrity tests and a synthetic real-OCR integration test. Full backend suite with real OCR enabled: 179 passed, 0 failed, 4 skipped (PostGIS tests require a PostGIS-enabled test database). npm run check passed. The real OCR integration test recognized Tamil and English on the synthetic PNG, stored page provenance, and appended a human correction without changing raw text. A separate PDFium/PaddleOCR synthetic PDF inference test also passed. Flutter dart format reported no changes for the updated files, flutter analyze reported no issues, and all 121 Flutter tests passed.
- Remaining gates: The actual ClamAV daemon and production private object-storage provider are not configured. The test uses a test-only malware-clean scanner result and local private storage. Representative, permissioned Patta/Chitta/A-Register/FMB/TSLR/EC/registration scans are not available for an accuracy benchmark. The worker remains disabled by default. Do not enable it for citizen documents until those deployment and benchmark gates pass.
- Safety and scope: Used only synthetic generated records. No secrets were read, no system-wide packages installed, no production services used, and no commits or pushes made. Existing Natham work and the original checkout remain preserved.
- Next at this checkpoint: Build source-page image overlays in Flutter. Keep the configured Cognito/mobile smoke test and ClamAV deployment as separate gates. Do not resume Project Manager work.


### 2026-12-06 — PROD-003 authenticated source-page previews and OCR overlays (in progress)

- Outcome: Added a private backend page-preview route and Flutter source-page region overlays. A case member can view a rendered page only when its document version is malware-clean and available. The route checks case membership, page ownership, derivative storage metadata and SHA-256 integrity, limits derivative size to 15 MiB, and sends private no-store/nosniff headers.
- Backend: Added GET /api/v1/cases/:caseId/documents/:documentVersionId/pages/:pageNumber/preview. It streams the derivative from private storage through a SHA-256 verifier. Non-members and missing pages receive 404. The backend integration test now checks response bytes, content type, no-store caching and cross-case denial.
- Flutter: The extraction review screen groups fields by source page, requests the preview using the user's bearer token, and draws bounding boxes in the canonical normalized-top-left-unrotated-v1 frame. Box colours reflect confirmed/corrected, rejected and pending review states. Tapping a region selects it, thickens its outline, displays its text and highlights the matching field card. Added English and Tamil labels for preview states and OCR progress. No public URL or signed storage URL is exposed.
- Validation at this checkpoint: Flutter localization generation, formatting and analysis pass; all 121 Flutter tests pass. Backend integration tests pass on a fresh database migrated through migration 0017. Full backend suite with the real PaddleOCR integration enabled passes 179 tests, 0 failures and 4 PostGIS-dependent skips. npm run check passes.
- Remaining at this checkpoint: Add multi-page review navigation and physical-device validation for bearer-authenticated images, rotation and accessibility. No Android SDK or iOS/macOS Xcode toolchain is configured on this Arch host.
- Safety: All integration data is synthetic. The preview route does not expose object keys or public URLs. No credentials were read; no production service, commit or push was used.


### 2026-12-06 — PROD-003 multi-page source review and navigation (in progress)

- Outcome: Extended the extraction API to return the complete page inventory for a document version, not only pages that have OCR fields. Flutter now presents each page independently with a direct page selector and previous/next controls. Pages with no detected OCR text remain visible and display an explicit empty-page message.
- Backend contract: GET /api/v1/cases/:caseId/documents/:documentVersionId/extractions now returns runs, pages and fields. Each page includes its ID, page number, source dimensions, dimension unit, intrinsic rotation and rendering status. The query is scoped to the already-authorized, clean and available document version.
- Flutter domain: Added strict DocumentPageInfo parsing and DocumentPageSequence, which sorts and de-duplicates actual page numbers, preserves a selected page when possible, and safely falls back when the page list changes. The review screen uses page metadata rather than inferring page existence from OCR fields.
- Navigation component: Extracted DocumentPageNavigator into its own widget. It supports previous/next movement and direct selection of sparse page numbers. Added widget tests for boundary controls, dropdown selection and invalid empty sequences.
- Integration coverage: Expanded the backend upload-to-review fixture to a two-page document. Page 1 has a rendered derivative and zero OCR regions. Page 2 contains a Tamil OCR field. The integration test confirms both pages are returned and both authenticated preview routes stream the correct private derivative bytes.
- Validation: Flutter flutter analyze passes. All 130 Flutter tests across 26 test files pass. Formatting check passes for all 26 changed Dart files. Backend full suite with real PaddleOCR enabled passes 179 tests, 0 failures and 4 PostGIS-dependent skips. npm run check and git diff --check pass. A fresh disposable PostgreSQL cluster was migrated through migration 0017 for integration testing, then stopped and removed.
- Follow-up UX/performance: Added screen-reader semantics to the page selector and source-page preview. Previous/next buttons retain localized tooltips. The selected page image now requests a bounded decode width based on its on-screen size and device pixel ratio, capped at 1,800 pixels. The UI renders only the selected page, not a full-resolution image for every page in the document. This reduces decoded-image memory, but the current preview endpoint still transfers the rendered page derivative; it is not a thumbnail pipeline.
- Validation: Flutter analysis passes and all 131 Flutter tests passed, including the new semantics assertion. The default backend suite passes 177 tests with 0 failures and 6 skips: two database-backed document-flow tests require a disposable configured database, and four spatial tests require PostGIS. The earlier configured PaddleOCR backend run remains 179 passed, 0 failed and 4 PostGIS-dependent skips.
- Remaining: Dedicated lightweight thumbnail derivatives and their authenticated endpoint are not implemented. The source preview's tap targets are not yet independently keyboard-operable; field cards remain the accessible review path. Android build/device checks and iOS/Xcode checks remain unavailable on this Arch Linux host. The development Cognito identity and real ClamAV/private object-storage integration remain separate release gates.
- Safety: The two-page test uses synthetic text and private local test storage. No actual land-record scans, production services, credentials, commits or pushes were used. The original checkout and concurrent Natham changes remain preserved.
- Next: Design and implement a bounded, authenticated thumbnail derivative path, then expose lazy page thumbnails in the navigator. Follow with keyboard-operable region selection, physical-device validation and representative permissioned land-record OCR benchmarking.



### 2026-12-06 — PROD-003 authenticated thumbnails and keyboard field navigation (in progress)

- Outcome: Added a separate thumbnail derivative for each newly OCR-processed page. The OCR renderer creates a JPEG thumbnail with a maximum 480-pixel edge. The processor stores it in the private derivative namespace with a SHA-256 digest and a hard 1 MiB size limit.
- Database/API: Migration 0018 adds paired thumbnail storage-key and digest columns. The extraction API reports hasThumbnail for each page. A new case-member-only thumbnail endpoint verifies the object digest, caps transfer size at 1 MiB and returns private no-store/nosniff headers. It does not expose storage keys or public URLs.
- Flutter: Added a lazy horizontal ListView.builder thumbnail strip. It requests thumbnails only as they enter the viewport, uses the authenticated bearer token, decodes at a small display width and marks the selected page. Page selection works by touch and keyboard through InkWell semantics. Field cards now include a keyboard-operable “Highlight on source page” action, so region selection does not depend on tapping the image overlay.
- Lifecycle safety: Per-document deletion now queues both full-page derivatives and thumbnails. Case-wide deletion includes both key types. Storage-orphan reconciliation treats thumbnail references as live objects, preventing cleanup from deleting a thumbnail still linked to a page.
- Validation: Flutter localization generation, formatting, flutter analyze and all 131 Flutter tests pass. The focused API repository test now checks thumbnail availability metadata. Backend npm run check passes; npm test passes 177 tests with 0 failures and 6 expected skips (two database-backed document-flow tests and four PostGIS tests require configured databases). The synthetic upload-to-review integration passed against a fresh disposable PostgreSQL database migrated through 0018. The real PaddleOCR integration also passed against a synthetic Tamil-English PNG and verified that the persisted thumbnail exists and is under 1 MiB. The isolated Pillow render check produced a 480 × 320 JPEG thumbnail from an 1800 × 1200 fixture.
- Test execution note: The two database integration tests must run sequentially. Running them concurrently against the same disposable database makes their independent scan workers compete for each other's synthetic jobs. Separate sequential runs passed.
- Remaining: Existing OCR pages created before migration 0018 have no thumbnails until their OCR job is safely reprocessed. Android build/device validation, iOS/Xcode validation, real screen-reader checks and full keyboard focus-order checks remain. Development Cognito, real ClamAV and private object-storage deployment remain release gates.
- Safety: Only synthetic fixture documents and disposable local PostgreSQL/storage were used. No actual land records, production services, secrets, commits or pushes were used. The original checkout and concurrent Natham work remain preserved.
- Next: Run end-to-end device checks for page thumbnail loading, field-card keyboard focus and Tamil text scaling. Then proceed with representative permissioned land-record OCR benchmarking and deployment readiness review.


### 2026-12-06 — PROD-003 thumbnail loading states and initial synthetic OCR smoke run (in progress)

- UX refinement: The multi-page thumbnail strip now shows a compact loading state while the access token resolves, an unavailable state when token retrieval fails, a per-thumbnail loading indicator while image bytes arrive, and a bounded broken-image fallback on request failure. The list remains builder-backed, so off-screen thumbnails are not eagerly instantiated.
- Validation: Flutter analysis passes and all 131 Flutter tests pass. The focused UI change is formatted.
- OCR smoke run: PaddleOCR PP-OCRv5 3.7.0 processed the one-page synthetic Tamil-English fixture in approximately 20 seconds with cached model files. It returned five regions matching the five expected synthetic text strings. Reported confidence ranged from 0.9272 to 0.9982. The thumbnail was 6,427 bytes. Results are recorded in `research/tamil-ocr-benchmark-and-test-corpus.md`.
- Limitations: This is a one-fixture pipeline smoke check, not a statistical benchmark. No CER/WER is reported because there is no independently reviewed gold transcription. Tesseract is absent from the isolated environment, so no second-engine comparison was run. No real land records were used.
- Remaining: Test thumbnail strip and field-card interactions on Android hardware/emulator, verify TalkBack/Semantics and Tamil text scaling, and create a reviewed synthetic gold corpus before reporting OCR accuracy. Android SDK/device availability still needs checking; iOS requires macOS/Xcode.
- Safety: Synthetic fixture only. No production services, credentials, global installs, commits, pushes or deployments were used.


### 2026-12-06 — PROD-003 accessibility and synthetic OCR gold fixture (in progress)

- Accessibility review: Confirmed the page thumbnail controls expose localized page labels and selected state through semantics. Thumbnail selection uses InkWell, and extracted-field cards use a standard TextButton for “Highlight on source page”, preserving keyboard activation and focus traversal. The preview remains optional; the field-card action provides a non-image route to select the same region.
- Text scaling review: The review screen does not disable Flutter text scaling. Its compact metadata styles use TextStyle font sizes without a fixed text scaler, so system accessibility text scaling remains active. Critical extracted source text uses SelectableText at a 14 logical-pixel base size. Physical TalkBack/VoiceOver checks remain blocked until a device is available.
- OCR fixture: Added a versioned fixture-author gold manifest at `backend/test/fixtures/documents/synthetic-tamil-record.gold.json`. The real PaddleOCR integration now consumes this manifest rather than maintaining separate inline expected strings. Added a fast backend test to validate the manifest, fixture file and annotation provenance. The manifest explicitly states that it is synthetic and not an independent multi-annotator benchmark.
- Metrics discipline: The smoke run is recorded as 5/5 expected-region checks only. CER/WER remain unreported because OCR region segmentation and line alignment have not been independently reviewed. This is not a corpus accuracy score.
- Remaining: Physical Android accessibility and image-loading checks, iOS VoiceOver checks on macOS, second-engine comparison and representative permissioned document benchmark remain open. Android SDK/device, iOS/Xcode, Tesseract and representative real-document corpus are not available in the isolated environment.
- Safety: No real land records, credentials, production services, global installs, commits, pushes or deployments were used.


### 2026-12-06 — Mobile native runners and document-review widget coverage (in progress)

- Native project setup: Generated and checked in the Flutter Android and iOS runner projects. Android now has Internet permission, minSdk 23, app backup disabled, cleartext traffic disabled in the main manifest, and a debug-only cleartext override. The API client still requires the explicit API_ALLOW_INSECURE_HTTP flag before accepting an HTTP URL. Android AppAuth uses a development callback-scheme placeholder. The iOS runner targets iOS 15.0, includes a CocoaPods Podfile, registers the matching development callback scheme, and displays the product name as “Tamil Nadu Land Intelligence”.
- Build hygiene: Gradle wrapper scripts and JAR are now tracked. Machine-specific android/local.properties remains ignored. Updated mobile CI to verify the checked-in native projects rather than regenerate and overwrite them. CI verifies Android backup/network/minimum SDK settings and the iOS callback registration before building.
- Widget coverage: Added document extraction review page tests for the Tamil OCR text, accessible semantics/tap action on the “Highlight on source page” button, and the Tamil-localized action label at 200% system text scaling in a 360 × 800 logical-pixel viewport.
- Validation: Flutter pub get and localization generation passed. Flutter analyze passed. All 133 Flutter tests passed. Android manifest XML and iOS Info.plist parse successfully. Android security/build settings, iOS URL scheme, iOS 15.0 target, Podfile contents and Gradle wrapper presence were checked. Git diff --check passed at this checkpoint.
- Build limitations: The connected host is Arch Linux with no Android SDK or Android device/emulator, so an APK build and hardware test could not run. iOS compilation requires macOS/Xcode/CocoaPods and was not run here. The Cognito callback scheme is a placeholder, not a production identity configuration.
- Formatting note: The two document-review Dart files touched in this slice are formatted. A whole-tree check using the installed Dart 3.14 formatter reports 50 existing Dart files with formatting differences. They were not mass-reformatted because the worktree includes concurrent product and Natham investigation changes.
- Safety: Native scaffolding and validation stayed inside the isolated worktree. No SDKs or packages were installed system-wide, no credentials or production services were used, and no commits, pushes or deployments were made.


### 2026-12-06 — Multi-page thumbnail accessibility regression coverage (in progress)

- Thumbnail identity: Added stable page-number keys to the semantic page controls so widget tests and accessibility tooling can target individual page selectors reliably.
- Widget coverage: Added an authenticated two-page review test using a synthetic token and HTTPS test API configuration. It verifies both page tiles render, page 1 starts selected, tapping page 2 updates selected semantics, and the unavailable source-preview state does not throw when page derivatives are pending. No real network request or identity provider is used.
- CI hardening: Removed workflow steps that rewrote checked-in Android manifests, Gradle files and iOS deployment settings during CI. The workflow now verifies the checked-in configuration and builds from it. iOS checks explicitly assert the iOS 15.0 Podfile and Xcode deployment targets.
- Validation: Focused document review widget suite passes (3 tests). Full Flutter analysis and test suite are being rerun after these changes. Physical Android/iOS validation remains blocked by the absent Android SDK/device and macOS/Xcode toolchain on this host.
- Safety: Synthetic-only test credentials, no live API calls, no production identity provider, no commits, pushes or deployments.


### 2026-12-06 — Document preview failure handling and native CI verification (in progress)

- Failure-path coverage: Added a widget test for access-token retrieval failure during source-page preview. The review page now has regression coverage confirming it shows the localized unavailable state, preserves extracted OCR text, and does not throw when preview authentication fails.
- Native CI checks: Expanded Android validation to parse the main, debug and profile manifests as XML. It asserts INTERNET permission, disabled backup, cleartext disabled in main/profile, debug-only cleartext, minSdk 23 and the AppAuth development callback scheme. Expanded iOS validation to parse Info.plist and assert the display name, callback scheme, iOS 15 Podfile target and every Xcode deployment target.
- Validation: Focused document review tests pass (4 tests). Full Flutter analysis passes with no issues. Full Flutter test suite passes (135 tests, 0 failures). Android XML and iOS plist/deployment assertions pass locally. `git diff --check` passes. No backend files changed in this slice, so backend test suite was not rerun.
- Limitations: No YAML parser is installed in the isolated host, so the GitHub Actions workflow was reviewed and its embedded Python assertions were run against the checked-in native files, but the workflow itself has not been executed by GitHub Actions. Android/iOS builds and physical-device accessibility checks remain blocked by missing Android SDK/device and macOS/Xcode.
- Safety: All auth test tokens are synthetic and no network request is made. No credentials, production services, global installs, commits, pushes or deployments were used.


### 2026-12-06 — Keyboard activation regression for page thumbnails (in progress)

- Keyboard coverage: Extended the authenticated two-page widget test to focus the second thumbnail, send a Space key event, and assert the selected page changes. The same test then uses pointer input to return to page 1 and verifies the selected semantics update in both directions.
- Result: The page thumbnail strip supports keyboard activation through its InkWell focus/action handling, with an explicit test for focus acquisition and Space activation. This is a widget-level keyboard check, not a physical keyboard or screen-reader certification.
- Safety: Synthetic session and document fixtures only. No real identity provider, API request, production data, commits or pushes.
- Final validation for this slice: Full `flutter analyze` passes and the full Flutter suite passes with 135 tests, 0 failures. The page-thumbnail test now explicitly verifies Space-key activation after focus acquisition, followed by pointer selection. The changed Dart files are formatted and `git diff --check` passes.


### 2026-12-06 — Case-scoped parcel intake UI (PROD-001, in progress)

- Product progress: Moved beyond document-review validation and connected the existing parcel creation API to the live Evidence Review workspace. Case owners and editors now see an Add parcel action in the identifier inventory; read-only roles do not.
- Intake: The form captures locality type, district, taluk, revenue village, urban town/ward/block fields, and an initial identifier. Identifier types cover survey number, subdivision, old survey number, TSLR, ward/block/town survey, patta number and registration document number. It preserves the source value separately from an optional normalized value.
- Data handling: Submission uses the existing case-scoped ParcelRepository and backend role checks. Empty optional locality values are omitted, successful saves refresh the parcel inventory, and failures remain visible without discarding the current list. No title or ownership conclusion is inferred.
- Validation: `dart format` completed for the changed panel. `flutter analyze` reports no issues. The full Flutter suite passes: 135 tests, 0 failures. Existing parcel repository tests cover the API payload and preservation of the raw survey identifier; the new dialog itself still needs focused widget coverage and a configured authenticated API smoke test.
- Safety: No live identity, API or land records were used. Changes remain in `/tmp/tli-product-worktree` on `work/product-document-evidence`. No commit, push or deployment.
- Next: Add focused UI tests for owner/editor visibility, form validation and successful parcel submission. Then move to the next Stage 3 comparison workflow instead of repeating document-review checks.


### 2026-12-06 — PROD-004 live field comparison foundation (in progress)

- Replaced the hard-coded deed/FMB extent sample on the Evidence page with a live case selector and case-scoped comparison panel. The panel reads available document extraction results and links every displayed source value back to its document extraction review page and exact source page.
- Human classification: The OCR pipeline currently emits generic `ocr_text` regions, not reliable semantic field types. Added English and Tamil field-type selectors to the human review dialogs. Supported classifications include owner name, survey number, subdivision, extent, date, registration number, village, taluk, district, patta and TSLR. Classification is stored on the append-only review event; raw OCR field text and original field key remain unchanged.
- Backend: Added migration `0019_field_review_classification.sql`, a strict allow-list in the review API, classification in the review response/history, and audit metadata. Existing clients default to `ocr_text`.
- Comparison behavior: Groups only explicitly classified fields. Displays original OCR and reviewed values separately. Compares values after trimming, collapsing whitespace and ignoring case, while retaining the untouched display strings. Shows differing, aligned, one-source and not-yet-reviewed states. Rejected/unreadable fields remain visible as not accepted. Generic OCR regions are excluded rather than guessed.
- Natham compatibility: The Natham source picker now filters the expanded field provider to confirmed/corrected values only, preserving its existing requirement for accepted human-reviewed sources.
- Tests: Added domain tests for differences, normalization boundaries, original text preservation, unreviewed fields and ignoring generic OCR. Added English and Tamil widget tests for the human field-classification control. Updated repository/API tests for classification persistence and invalid category rejection.
- Validation: Flutter analyze passed. The full Flutter suite passed: 140 tests, 0 failures. Focused comparison/review repository tests and the classification widget test passed. Backend `npm run check` and full `npm test` passed: 184 tests, 178 passed, 0 failed, 6 expected skips. Migration 0019 has not yet been applied to a disposable PostgreSQL database.
- Remaining PROD-004 work: Persist a separate human comparison outcome and rationale, add an end-to-end widget test for live multi-document grouping and source navigation, and validate migration 0019 against a disposable database. No automatic title, ownership, fraud or legal-effect inference is added.
- Safety: No production database, real land records or identity credentials used. Changes remain in the isolated worktree. No commit, push or deployment.


### 2026-12-06 — PROD-005 official-source library first slice (in progress)

- Roadmap transition: At the user's direction, moved beyond the unfinished PROD-004 comparison enhancements and began Stage 4. PROD-004 is deferred, not marked complete. Its remaining human comparison decision, rationale, widget coverage and disposable migration validation remain tracked.
- App capability: Added a Sources workspace in the Flutter router and navigation. It lists six curated official Tamil Nadu land-record/service/legal sources with bilingual titles and summaries, issuing authority, direct HTTPS link, publication date where known, link-check date, searchable terms and explicit scope cautions.
- Search and navigation: Added text search across titles, authority, summaries and keywords; category filters; external browser opening and copy-link action. English and Tamil strings and source metadata are localized.
- Source governance: Added product/grounded-assistant-source-library.md. The catalogue distinguishes service catalogues, launch announcements, department guidance and statutory sources. It warns that portal visibility does not certify title or parcel coverage, and that older guidance requires current-order checks.
- Research refresh: Checked current official search results for Tamil Nadu e-Services, Chennai district land e-Services, e-Sevai REV-501/502/503/702/703 listings, India Code Patta Pass Book Act record, and the NIC 4 March 2026 ILR / Patta Transfer History announcement. The app catalogues six sources; the Chennai district page remains a research reference, not a new app entry.
- Validation: Added widget tests for REV-501 search/filter behavior, scope caution visibility and Tamil source metadata. flutter pub get resolved url_launcher 6.3.3. flutter gen-l10n, Dart formatting and flutter analyze passed. Focused workspace widget suite passed: 7 tests, 0 failures. Full Flutter suite remains to be run after this slice.
- Boundaries: This is a curated source directory only. It does not ingest source text, perform retrieval, generate answers, or provide legal advice. No production service, credentials or real/private land documents were used. No commit, push or deployment.
- Next: Add versioned source ingestion and page/section provenance before building answer generation. Do not enable legal Q&A until retrieval citation integrity, freshness, uncertainty/refusal tests and qualified review pass.


### 2026-12-06 — PROD-005 full Flutter verification

- Full Flutter validation after the source-library changes: `flutter analyze` reports no issues; `flutter test` passes all 142 tests with 0 failures; `git diff --check` passes.
- The full run includes the new English search/filter and Tamil source-metadata widget tests, plus the existing document review, source preview, page navigation, auth and workspace tests.
- README updated to document the sixth workspace destination and the 142-test result. No Android/iOS build or physical-device claim is made.


### 2026-12-06 — PROD-005 versioned backend source registry

- Data model: Added migration `0020_official_source_registry.sql` with stable official-source identities and append-only metadata versions. Each version stores source type/category, bilingual issuer/title/summary/caution, jurisdiction, publication date, last-checked date, search terms, optional SHA-256, ingestion status and structured metadata. Six curated sources are seeded as `metadata_only`; source content is not ingested.
- Immutability: Database triggers reject updates/deletes to source-version rows and prevent mutation of a source ID or canonical URL. A refresh must insert a new version. Version history remains queryable.
- API: Added public read-only `GET /api/v1/sources` with bounded bilingual substring search, category filters and pagination, plus `GET /api/v1/sources/:sourceId/versions`. The routes expose only curated public metadata and do not require case authentication.
- Flutter integration: Added a public GET method to ApiClient that does not read or send a bearer token. Added a typed source repository and Riverpod provider. When `API_BASE_URL` is configured, the Sources page loads the backend registry and shows registry version numbers. In unconfigured demo mode it uses the local bilingual catalogue. Configured API failures show a retryable error; there is no silent stale fallback.
- Tests: Added five backend API tests for public access, latest version, search/category/pagination, validation and version history. Added Flutter tests for token-free public GET, versioned source parsing and rejection of unknown categories.
- Validation: `npm run check` passed. Full backend suite passed: 189 tests, 183 passed, 0 failed, 6 expected database/real-inference skips. The complete migration chain 0001-0020 was applied to a newly initialized disposable PostgreSQL cluster. The six source rows and six version rows were verified; all were metadata-only; an attempted source-version update was rejected by the immutability trigger. The disposable server was stopped. Flutter analyze passed and focused API/repository/workspace tests passed (22 tests in the combined run). Full Flutter suite is pending after backend integration.
- Research correction: The current official e-Sevai service listing includes REV-501, REV-502, REV-503, REV-702 and REV-703. India Code identifies the Patta Pass Book Act as Act 4 of 1986, with enactment date 24 January 1986, despite its short title containing 1983. Do not conflate short title year and enactment year.
- Safety: No production database or existing local PostgreSQL service was touched. Migration validation used a separate temporary cluster on a private Unix socket and stopped it afterward. No real/private land records, identity credentials, commits, pushes or deployments.
- Next: Build a controlled public-document ingestion pipeline with explicit source rights, content hashes, immutable document versions and page/section extraction provenance. Keep answer generation disabled until citations, freshness and refusal evaluation are ready.


### 2026-12-06 — PROD-005 final validation for registry slice

- Backend suite rerun after pagination correction: `npm run check` passed; `npm test` passed 190 tests total, 184 passed, 0 failed, 6 expected skips. Added a regression test proving the total result count remains correct when an offset page is empty.
- Database/API smoke: restarted only the disposable PostgreSQL cluster created for this task, queried the real public API route against the six seeded rows, verified REV-501 search returned the e-Sevai source and the source-version endpoint returned version 1, then stopped the disposable server.
- Flutter full suite: `flutter analyze` reports no issues; `flutter test` passed all 145 tests, including public token-free GET and source-version parsing tests.
- Migration 0020 was validated as part of the complete migration chain 0001-0020 on a disposable PostgreSQL cluster. Source-version immutability was exercised directly.
- Remaining integration limitation: no development API_BASE_URL is configured for the Flutter app, so the UI test suite exercised demo-mode catalogue rendering. The repository/API contract was tested independently, and the actual API route was smoke-tested against disposable PostgreSQL. No production or hosted API was contacted.
- Final safety: no production database, existing local PostgreSQL service, credentials, real/private land records, commits, pushes or deployments were used.


### 2026-12-06 — PROD-005 permission-gated source ingestion slice

- Rights research: Reviewed Tamil Nadu e-Sevai reproduction terms and NIC website policies. Both require permission for reproduction and exclude third-party copyrighted material. The official India Code site reports migration to indiacode.gov.in. Added research/official-source-ingestion-governance.md and extended the official source register. No blanket reuse rights are assumed.
- Permission model: Migration 0021 creates source-version-specific append-only permission decisions. Storage, extraction, derivative creation, display, redistribution, automated access and commercial use are independent flags. Each approval requires a permission reference, issuer, permission-evidence SHA-256, named reviewer, review timestamp and validity dates. The six seeded sources receive link-only decisions with every permission scope disabled.
- Document model: Added immutable source-document metadata with source version, permission FK, publisher URL, document kind, acquisition method, publication date, media type, size, SHA-256, private storage key and actor. Added append-only source-document events and a separate leased scan outbox.
- Manual ingestion: Added source:ingest CLI. It does not fetch URLs or scrape portals. It requires a current approved permission for the exact source version, matching evidence reference/hash, storage permission and publisher origin. It rejects unsafe URLs, query strings, userinfo, fragments, symlinks, unsupported signatures and files over 50 MiB. PDF/PNG/JPEG signatures determine media type. Files stream into private sources/ storage. Database failure triggers storage cleanup.
- Malware gate: Added worker:source-scans using the configured ClamAV scanner. It claims jobs with leases, records clean/infected/error events append-only and retries scanner errors with bounded backoff. Clean scan does not enqueue extraction or grant display/redistribution rights. No source document read API exists.
- Storage safety: Local and S3 private storage support the sources/ namespace. Orphan reconciliation inventories this namespace and checks the immutable source-document table before cleanup.
- Tests: Full backend suite passed 201 tests total, 195 passed, 0 failed, 6 expected integration/inference skips. Added permission-gate, origin, expiry, file-signature, rollback/cleanup, scan-worker and source-storage/orphan tests.
- Database validation: Full migration chain 0001-0021 applied successfully to a fresh disposable PostgreSQL cluster after final migration edits. A separate disposable PostgreSQL + local private-storage smoke test exercised permission approval, streamed private ingestion, queued scan and clean event. All temporary PostgreSQL servers were stopped and temporary storage removed.
- Remaining: No real source is approved for ingestion. The source scan worker was tested with a fake clean scanner in the disposable integration test; a real ClamAV deployment and real publisher file have not been tested. Permission approval remains a controlled database operation. Revocation/deletion lifecycle, permission-gated OCR extraction, page/section provenance, retrieval citations and freshness evaluation remain open. Do not turn on generated legal answers.
- Safety: No production database, public API, real government document, user credential, private land record, host-level install, commit, push or deployment was used.


### 2026-12-06 — PROD-005 permission revocation and private source deletion

- Added migration `0022_official_source_revocation_deletion.sql` with a durable, lease-based deletion queue keyed to immutable official-source document metadata.
- Added internal `revokeOfficialSourcePermission`: locks the exact active source version, refuses duplicate revocation, appends a `revoked` permission decision with all permission scopes disabled, records the reviewer/reason/reference, and queues deletion plus `deletion_requested` events for every stored document in one transaction. It is not exposed as an HTTP route. A future caller must authenticate the reviewer and verify the revocation basis.
- Added `worker:source-deletions`, which waits for active scan leases, deletes the private storage object, appends a `deleted` event and retains immutable source-document metadata. Storage failures use a bounded retry schedule; object deletion is safe to retry after a partial database failure.
- Hardened source scanning: only the latest currently approved permission with storage allowed is eligible for a scan claim. Revocation completes pending/failed scan jobs, while a scan already in progress rechecks the latest permission and deletion queue before recording a clean/rejected event.
- Tests for the revocation/deletion slice: 16 focused tests passed. The later full backend suite passed 222 tests total, 216 passed, 0 failed, 6 expected database/inference skips. `npm run check` and `git diff --check` passed.
- Database validation: initialized temporary PostgreSQL clusters and applied the complete migration chain 0001-0022. Verified six link-only permission rows and the new deletion-jobs table. A final database smoke test inserted only synthetic reviewer/permission/document records, invoked revocation with a synthetic evidence hash, and verified the latest permission was revoked, the pending scan job was completed, the deletion job was queued and the deletion-requested event was appended. Temporary clusters were stopped and removed. The existing PostgreSQL service and its data volume were not touched.
- Review notes: no public permission-management endpoint was added because reviewer authentication and the controlled evidence-review process are not implemented. Deletion completion only confirms removal from the configured primary storage adapter; provider backups/snapshots require separate retention controls. A subsequent approval does not restore deleted bytes.
- Safety: no real source documents, private case records, production services, credentials, commits, pushes or deployments were used.
- Next: design the permission-gated extraction model and immutable page/section provenance, including explicit storage/extraction/derivative/display scope checks, source-version citation identifiers, and refusal behavior when permission is absent or revoked. Keep retrieval and generated answers disabled until provenance and evaluation gates pass.


### 2026-12-06 — PROD-005 permission-gated official-source OCR provenance

- Added migration `0023_official_source_extraction_provenance.sql`: dedicated extraction outbox; immutable extraction runs, pages and OCR text-region metadata; composite foreign keys bind regions to exact source document/version/page; source document, private text-payload and per-region checksums; engine/configuration/language metadata; confidence and normalized page coordinates. Raw OCR text is stored in a private checksum-bound payload object, not database rows.
- Added `worker:source-extraction`, reusing the existing pinned PaddleOCR Tamil-English processor but keeping official-source records separate from user case documents. Extraction is queued after a clean scan only when the latest permission explicitly allows storage, extraction and derivative creation and its validity dates are current. The worker repeats the permission checks at claim and before database persistence.
- If permission is revoked during OCR, the worker refuses to persist text and deletes generated derivatives. Revocation cancels queued extraction jobs. Source deletion waits for an active extraction lease and removes the original source file, private OCR text payload and stored page derivatives. Orphan reconciliation now treats official-source page derivatives as referenced.
- OCR text regions preserve SHA-256, language, confidence, normalized bounding box and coordinate-frame version. Exact OCR text is kept in a private, checksum-bound JSON payload object rather than database rows, allowing revocation to remove content while retaining provenance metadata. The extraction worker verifies the storage adapter's returned SHA-256 against the locally computed payload checksum and enforces a 50 MiB payload cap. Empty pages remain represented in the page table. These are machine-extracted evidence regions, not verified facts.
- No extracted-text, page-image or assistant-answer API was added. `allowed_display` and redistribution remain independent future gates.
- Disposable PostgreSQL migration and extraction smoke test passed. It persisted two synthetic pages (including an empty page), one Tamil OCR region, and a checksum-verified private text payload. It confirmed the database has no `raw_text` column for official-source OCR regions.
- Hardened the shared PaddleOCR adapter to remove already-uploaded page derivatives if a later derivative upload fails. The official-source worker also checks database references before cleaning artifacts after ambiguous failures, avoiding deletion of objects that may have committed successfully.
- Tests added for provenance persistence, bilingual text hash, empty page preservation, invalid region cleanup, permission revocation during OCR, scan-to-extraction permission gating, extraction/deletion lease coordination, derivative/text-payload deletion, and partial derivative upload cleanup.
- No publisher document was ingested and no OCR model was downloaded or run against official content. The six seeded sources remain link-only.


### 2026-12-06 — PROD-005 internal citation-bound evidence retrieval

- Added `readOfficialSourceEvidencePage`, an internal read service with no HTTP route. It resolves only the latest active source metadata version and requires the latest permission to allow storage, extraction and display within current validity dates. Assistant-purpose reads additionally require automated-access and commercial-use scopes.
- The service holds shared locks on the source identity and metadata version while it verifies the private text-payload byte size and SHA-256, document/version identity, OCR engine/language metadata, page and region counts, and each region's SHA-256 before returning text. The revocation transaction takes conflicting update locks, preventing a revocation commit from racing an authorized read. Returned regions include source ID/version, source document checksum, extraction run, page ID/number and region ID citation anchors. Empty pages return an empty region list.
- Tests cover citation metadata, automated-access and commercial-use refusal, payload checksum mismatch, region checksum mismatch and empty-page behavior.
- A disposable PostgreSQL integration smoke test applied migrations 0001-0023, created only a synthetic source/document/permission, ran the OCR worker with synthetic output, and read the resulting Tamil region through the internal retrieval service with an assistant-purpose permission check. The returned citation resolved to the exact source version, document, extraction run, page and region.
- Final backend validation: `npm run check` passed; `npm test` passed 228 tests total, 222 passed, 0 failed, 6 expected database/inference skips. `git diff --check` passed.
- No public text endpoint, page-image endpoint, search index or generated answer API was added.


### 2026-12-06 — PROD-005 authenticated exact-page citation search

- Added `POST /api/v1/sources/evidence/search` behind the existing OIDC authentication middleware. Requests are strictly validated and limited to one source document, one page, a 120-character query and at most 50 returned regions.
- The endpoint calls the existing evidence retrieval service with `purpose: assistant`. It therefore requires the latest active source version, current storage/extraction/display permissions, automated-access and commercial-use permission, a clean scan, no deletion request, and valid payload/region checksums.
- Search is bounded to the requested page. It matches the verified private OCR regions in memory and returns exact source/version/document-hash/extraction/page/region citations. It does not persist OCR text in database rows, create a global index, serve page images or generate answers. Responses are private and no-store.
- Added API tests for request validation, missing storage, authentication enforcement and a successful synthetic Tamil exact-page search with citation verification. Existing internal retrieval tests continue to cover permission refusal and integrity failures.
- Validation: `npm run check` passed. `npm test` passed 232 tests total, 226 passed, 0 failed, 6 expected database/inference skips. `git diff --check` passed before the tracking update; final diff check is repeated below.
- Limitations: no global search/index exists; no seeded source grants automated/commercial access, so the endpoint returns no source content for the six current link-only entries. OIDC is not configured in the local environment. No live bearer-token/identity-provider test or production API test was performed. Human source-review roles/procedure, freshness enforcement, real ClamAV deployment and bilingual retrieval evaluation remain open.
- Safety: no source documents were ingested, no OCR was run on official content, no production database or service was touched, and no commit, push or deployment was made.


### 2026-12-06 — REL-001 delivery and Android preview distribution foundation

- Delivery model: documented local worktree → reviewed feature branch/PR → main → CI APK artifact → signed version-tagged GitHub pre-release. APK binaries, signing keys, private uploads, local database files and OCR caches remain outside Git history.
- Application identity: replaced the Android `com.example` placeholder and mismatched iOS bundle ID with `com.jibronacip.tamilnadulandintelligence` across Android namespace/application ID, AppAuth redirect scheme, iOS bundle ID/URL scheme and CI assertions. This identity is intended to remain fixed before first external distribution.
- CI preview: Flutter mobile workflow now uploads the installable debug APK as a GitHub Actions artifact with a 14-day retention period after successful analysis/tests/build.
- Versioned release: added a tag-triggered Android pre-release workflow. It verifies the tag against `pubspec.yaml`, reruns Flutter analysis/tests, requires the persistent upload keystore through four repository secrets, builds a signed APK, publishes SHA-256 and creates a GitHub pre-release. Release signing is mandatory in CI; local debug signing remains available for development only.
- Data and cloud plan: added `product/delivery-data-operations-plan.md` covering identity, token storage, PostgreSQL data, private file storage, audit/analytics boundaries, release operations, AWS adoption stages and Mercury-inspired reliability patterns. Added ADR-0012 for app identity and distribution.
- Current distribution blocker: no signed APK has been published. The release workflow requires the upload keystore and four GitHub Actions secrets. Source changes must first be reviewed and merged to `main`; a version tag then triggers publication. The existing 195 MB debug APK was built before the application-ID change and is not the distribution candidate.
- Current cloud status: Cognito Mumbai is the accepted identity direction pending real PKCE proof-of-concept. No AWS account resources, Cognito pool, production S3 bucket, RDS database, API host or production monitoring stack have been created. Cloud provider remains unselected for the full application; AWS and Google Cloud remain the first evaluation candidates.
- Safety: no cloud resource, GitHub secret, release, commit or push was created. No user data or credentials were added.


- Additional verification for REL-001: `flutter analyze` passed; all 145 Flutter tests passed after restoring unrelated files touched by a broad formatter invocation; the Android debug APK rebuilt with the new package ID and was inspected with `aapt` (`com.jibronacip.tamilnadulandintelligence`, version `0.1.0`, version code `1`). The debug APK is approximately 187 MB and has SHA-256 `2a5c984f11b3f304b24c33ee6c66166ca949fb33b1d268c05098703d7295e558`. It remains a local development artifact, not a published release. A local release-mode build using the development debug signing key is being checked separately; it must not be distributed.
- Release gate refinement: the tag-triggered workflow now reruns backend migration/tests and the synthetic PostgreSQL backup/restore drill before it builds the Android APK.

- Branch automation: backend and Flutter workflows now run on pushes to `main`, `feature/**` and `work/**`, as well as pull requests and manual dispatch. This means a pushed development branch gets quality checks and an installable APK artifact before merge.
- Workspace durability: moved the active worktree from ephemeral `/tmp` to `/home/newbie/projects/tamilnadu-land-project-worktree` while preserving its branch and all tracked/untracked source changes. Reproducible caches were excluded. Local APKs and checksums are kept outside Git at `/home/newbie/projects/tli-preview-builds/0.1.0/`.
- Android build verification: the release-mode APK built successfully at 78.7 MB, but it uses the local debug signing key and is explicitly not distributable. The CI release workflow requires the dedicated upload keystore.


### 2026-12-06 — REL-001 recovery and final preview build verification

- Worktree migration recovery: an overly broad temporary copy exclusion omitted `documents` directories from the first durable copy. No changes were committed or pushed. The debug APK's embedded Dart kernel retained source text, allowing all 69 Flutter application-library files to be extracted and restored. Nine tracked files removed by the copy were restored from Git. Six untracked document test files were reconstructed from the recovered app contracts and test expectations; they are new tests, not byte-for-byte copies of the originals. No accidental deletions remain.
- Regression fixes found during recovery: corrected whitespace normalization in cross-document field comparison (`\s+`), and removed short-lived dialog text controllers whose immediate disposal raced the route exit animation. Dialogs now use `TextFormField.initialValue` and `onChanged`.
- Verification after recovery: `flutter analyze` reports no issues; the full Flutter suite passes 145 tests, 0 failures.
- Android builds after recovery: debug APK built successfully (187 MiB); release-mode APK built successfully (78.7 MiB). Both report application ID `com.jibronacip.tamilnadulandintelligence`, version `0.1.0`, version code `1`. The local release-mode APK is signed with the development debug key and is not distributable.
- Local APKs and portable SHA-256 manifest are stored outside Git at `/home/newbie/projects/tli-preview-builds/0.1.0/`. No APK or signing key is included in the repository.
- Active worktree is durable at `/home/newbie/projects/tamilnadu-land-project-worktree`; the original main worktree remains untouched. No commit, push, merge, release or cloud resource was created.

- Backend fixture recovery: the temporary copy exclusion also omitted the synthetic OCR fixture directory. Recreated a new synthetic v2 Tamil-English PNG and matching gold manifest, updated the fixture test and benchmark notes, and explicitly invalidated the old v1 confidence/5-of-5 smoke result for this new image. The manifest test passes. Real PaddleOCR integration against v2 remains unrun and must be rerun before publishing any v2 OCR performance claim.
- Final backend verification after fixture recovery: `npm ci --no-audit --no-fund`, `npm run check` and `npm test` passed. Backend suite: 232 total, 226 passed, 0 failed, 6 expected database/real-inference skips.
- Final Flutter verification after restoring formatting-only files: `flutter analyze` and `flutter test` exited successfully; the complete suite contains 145 passing tests.


### 2026-12-06 — CI integration regression correction

- The first GitHub Actions run exposed one PostGIS integration-test fixture issue in the Natham composite foreign-key test. Its negative insert reused a review-event ID already linked in the same investigation revision, so the earlier unique constraint correctly failed before the intended composite foreign-key constraint was reached.
- The first correction still collided with the primary key because it reused a field already linked in the revision. The fixture now adds a third synthetic OCR field and pairs it with the second review event, which belongs to a different field. This keeps both unique constraints clear and isolates the composite `(review_event_id, field_extraction_id)` foreign-key rule.
- No production schema or application behavior changed. Re-run the backend suite and the GitHub PostGIS workflow after this test-only correction.


- The first Android GitHub Actions job exposed a preflight mismatch: it required API 23 while the pinned Flutter 3.50.1 toolchain resolves `flutter.minSdkVersion` to API 24. Verified the built APK manifest reports `sdkVersion:24`. Kept the supported Flutter default and corrected CI preflight to require API 24 or the pinned Flutter default, rather than downgrading the app to an unsupported minimum.


### 2026-12-06 — REL-002 Supabase + Render pilot foundation

- **Outcome:** Prepared the codebase for the user's newly created Supabase and Render accounts. No cloud service has been deployed, no database password/API secret/S3 credential was requested or stored, and no AWS resource was created. Render is configured for Singapore; Supabase connection uses its shared IPv4 session pooler.
- **Backend:** Added optional `OIDC_REQUIRED_ROLE` enforcement and Supabase-compatible user display-name claims. The backend now rejects Supabase `anon` and `service_role` tokens when the pilot role is set to `authenticated`. Added `S3_OBJECT_VERSIONING_SUPPORTED`; Supabase-compatible unversioned mode uses `ListObjectsV2` inventory and `DeleteObject`, while the existing version-aware AWS S3 path remains the default.
- **Flutter:** Replaced the Cognito-specific client with `supabase_flutter` email/password sign-up/sign-in/sign-out. Session and PKCE data use `flutter_secure_storage` on Android Keystore/iOS Keychain. Added email-confirmation callback handling, Android deep-link intent filter and bilingual auth UI. The mobile app accepts only the public Supabase URL and publishable key; it does not use a service-role key. Added password-reset email and in-app password update handling.
- **Deployment/docs:** Added root `render.yaml` for a free API preview service, with a checksum-verified migration command at startup for this single-instance pilot. Added `product/supabase-render-pilot-setup.md` with database pooler, OIDC/JWKS, S3 compatibility, secret-handling, worker limitations and AWS migration steps. Updated delivery plan and README.
- **Checks:** Backend `npm run check` passed. Backend `npm test` passed (236 total, 230 passed, 0 failed, 6 expected database/real-inference skips). Flutter `flutter analyze` passed with no issues. Flutter `flutter test` passed all 148 tests, including password-reset request and password-update controller tests. Android debug APK build passed; `aapt` confirmed package ID `com.jibronacip.tamilnadulandintelligence`, min SDK 24, target SDK 36, and the registered `auth-callback` deep link. The final debug build includes email confirmation and password recovery callbacks. The build is demo-mode because no Supabase project URL/key or API URL has been configured. The full backend suite includes the new config/OIDC/S3 compatibility tests. `git diff --check` passed.
- **Important pilot boundary:** Render Free services sleep after 15 minutes idle, have ephemeral filesystems, and do not support one-off jobs or shell access. The document storage provider, malware scanner and OCR remain disabled in the Render Blueprint. The Render Blueprint targets Singapore and the feature branch, uses the Supabase shared session pooler, and keeps bucket-level S3 versioning disabled. Do not enable document uploads or accept real land records until a reliable scan/deletion/OCR worker host is available and tested. Supabase's default Auth email service is restricted to team-member addresses and 2 emails/hour; configure custom SMTP before inviting external testers.
- **Remaining user-side setup:** Confirm project region; enable PostGIS; migrate to an asymmetric JWT signing key and rotate it after confirming JWKS; add `com.jibronacip.tamilnadulandintelligence://auth-callback` to Auth redirect URLs; configure custom SMTP for external account verification. Keep all passwords, S3 secrets and Supabase secret keys private.
- **Remaining engineering:** Deploy the API, apply migrations to the new empty Supabase project, configure Flutter build-time public variables, verify email confirmation on Android/iOS, test two-user case isolation and determine a reliable host for the background workers. No real records should be uploaded during this phase.
- **Next:** Validate the user's Supabase project settings and deploy the API only after the database and asymmetric signing-key configuration are confirmed.

- **CI follow-up:** The first GitHub run caught the CocoaPods install step in the Android job (`pod` is unavailable on Ubuntu). Moved that step to the macOS iOS job and added Android callback-manifest assertions to the Android preflight. The backend CI job passed; a corrected workflow run is required to confirm Android and iOS CI.

- **Supabase token lifetime alignment:** Updated the backend OIDC maximum-token-age default to 3600 seconds. Supabase's default access-token lifetime is one hour; the previous 900-second default would have rejected otherwise valid tokens after 15 minutes if the Render environment variable were absent. Render's explicit value was already 3600.

- **Render/Supabase TLS deployment fix:** Render's first migration attempt failed with `self-signed certificate in certificate chain`. Added `DB_SSL_CA_BASE64` support so the Supabase database root CA can be supplied securely as a Render environment value. PostgreSQL TLS certificate and hostname verification remain enabled (`rejectUnauthorized: true`). Added configuration tests and Render Blueprint declaration. Do not bypass TLS verification.


### 2026-12-06 — PROD-005 bounded cross-source evidence search

- Added authenticated `POST /api/v1/sources/evidence/search-all` for bounded cross-source OCR evidence retrieval. Candidate selection is limited to 25 pages per request and requires the latest active source version, current approval for storage/extraction/display/automated access/commercial use, the latest scan outcome being clean and no deletion job.
- Candidate selection does not query OCR text. Each page is reopened through `readOfficialSourceEvidencePage`, which repeats permission/version/scan/deletion checks under locks and verifies the private payload checksum, source/document/version binding, page/region counts and each region checksum before returning text.
- Results include exact source/version/document/extraction/page/region citations, source and extraction metadata, bounded coverage counts, and an explicit `generatedAnswer: false`. Matching is normalized substring matching over verified regions. No LLM or legal conclusion is produced.
- This is a bounded corpus scan, not a persistent full-text/vector index. The six seeded sources remain link-only, so no source text is eligible for retrieval. No source content was ingested and no production data was accessed.
- Tests added for permission scope predicates, clean-scan/deletion gates, hard page limits, empty approved corpus, request validation and authentication. Targeted source retrieval/API tests: 22 passed. Full backend `npm run check` passed. Full backend `npm test`: 244 total, 238 passed, 0 failed, 6 expected database/inference skips.
- Not yet validated against a real approved source corpus or live Supabase/Render API. PostgreSQL integration and bilingual relevance evaluation remain outstanding. `PROD-005` stays In progress.

### 2026-12-06 — REL-001 connected Android preview release pipeline

- Updated the Android GitHub pre-release workflow to inject the deployed HTTPS Render API URL, Mumbai Supabase project URL and Supabase publishable key from GitHub repository Variables. The workflow validates these public values and refuses to publish an unconfigured demo-mode APK.
- Kept Android release signing mandatory. The workflow still requires a stable user-owned upload keystore and four GitHub Actions Secrets. It does not fall back to an ephemeral debug signing identity.
- Updated release notes and setup documentation with independent phone installation, separate tester accounts, Render cold-start expectations, checksum verification and the remaining storage/OCR safety boundary.
- Corrected the Flutter README's stale Cognito setup text to describe the implemented Supabase PKCE auth and callback.
- Flutter `analyze` passed with no issues. Flutter `test` passed all 148 tests. Backend `npm run check` passed and `npm test` passed: 244 total, 238 passed, 0 failed, 6 expected database/inference skips.
- No signed GitHub APK has been published yet. GitHub repository Variables and the long-lived Android signing Secrets still need to be configured by the repository owner. No signing key was generated or exposed, and no release tag was created.
