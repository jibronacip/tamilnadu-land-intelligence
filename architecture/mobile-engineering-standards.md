# Mobile Engineering Standards: Android and iOS

Status: engineering baseline for the Flutter client. This is a design and delivery standard, not a claim of production readiness.

## Product target
Android and iOS are equal first-class targets. Share domain logic, data contracts and most UI code. Preserve platform conventions where they improve usability, accessibility, permissions, file handling, navigation, keyboard behaviour and system integration.

Flutter supports cross-platform compilation while retaining platform-specific embedders and native service integration. Platform parity means equivalent task completion and quality, not forcing identical interaction details on both operating systems.

## Current repository status
- Flutter package: prototype/flutter_app/.
- Synthetic-data UI shell, theme tokens, four navigation destinations and navigation tests are present.
- App bootstrap is wrapped in Riverpod ProviderScope. go_router uses a stateful indexed shell for the four primary destinations.
- Workspace navigation and each primary screen are separated into presentation files. Shared components are isolated from page composition.
- English and Tamil ARB catalogs are configured with Flutter gen-l10n. The workspace shell is localized, and the user language preference is persisted through SharedPreferencesAsync.\n- Documents are loaded through a domain repository interface and Riverpod FutureProvider. The current adapter is synthetic and replaceable; no network or persistent storage is connected.
- Android/ and ios/ runner projects are not committed yet.
- The package has not yet been built or executed with the Flutter SDK.
- Do not describe this as an installable Android/iOS application until runner projects, CI builds and device checks pass.

## Architecture boundaries
Use a feature-first structure as the application grows:

```text
lib/
  app/                 # bootstrap, routing, dependency wiring
  core/                # config, errors, network, storage, accessibility
  design_system/       # tokens, typography, reusable components
  features/
    workspace/           # responsive shell and primary navigation
    cases/             # data, domain, presentation
    documents/
    evidence/
    actions/
    parcel_map/
  l10n/                # Tamil and English ARB resources
  main.dart
test/
  unit/
  widget/
  contract/
integration_test/
```

Keep UI widgets thin. Screens must not call HTTP directly or contain legal decision rules. Put business rules in testable domain services. Use repository interfaces to isolate API, local persistence, file storage, map providers and future rendering engines.

The initial stack is recorded in [ADR 0001](decisions/0001-flutter-state-and-routing.md): Riverpod for app-level state/dependency wiring, go_router for declarative routing, and local widget state for ephemeral presentation interactions. Current baseline: Flutter 3.50.1 stable, Dart 3.14.0, flutter_riverpod 3.5.0, go_router 18.1.5 and shared_preferences 2.5.6. Keep direct dependency versions pinned and commit the generated pubspec.lock. Review package changelogs and platform support before upgrades.

## Localisation policy
- English (`en`) and Tamil (`ta`) are supported from the first mobile release.
- Keep user-facing copy in ARB catalogs. Do not add new hard-coded UI strings to feature widgets.
- Use Flutter's generated localisation source under `lib/l10n/`; do not import the removed synthetic `flutter_gen` package.
- Follow the system locale until the user selects an app language. Persist only the language code as a non-sensitive preference.
- Use locale-aware date and number formatting. Preserve official identifiers, survey numbers, patta numbers, document reference strings and source text exactly as recorded. Do not localize or reformat legal identifiers.
- The overview, documents, evidence and action-plan screens now use the Tamil/English catalogs, including shared document labels, status labels, guidance and disclaimers. This does not yet cover future validation messages, notifications or exported documents.
- The app currently uses native platform font fallback. Do not hard-code a Latin-only font family. Bundle a licensed Tamil font only if device testing shows inconsistent glyph coverage or shaping.
- CI widget coverage checks a narrow 320 logical-pixel layout at 1.8 text scale. This is an automated regression check, not a substitute for Android/iOS device validation.
- Before release, test Tamil glyph shaping, mixed Tamil/English strings, long text, screen readers, Dynamic Type and Android/iOS system font scaling on real devices.

## Platform policy
- Generate and maintain Android and iOS runner projects from the same Flutter package.
- Pin Flutter 3.50.1 stable through the repository FVM config, CI and local setup documentation. Dart 3.14.0 is bundled with this Flutter release.
- Record minimum OS versions after checking the chosen Flutter SDK and every plugin support matrix. Recheck on each Flutter upgrade.
- Android: validate ARM64 physical devices, emulator, runtime permission flows, Android back navigation, edge-to-edge layout, file picker and scoped storage.
- iOS: validate a physical iPhone and simulator, safe areas, Dynamic Type, swipe-back navigation, document picker, permission prompts, signing and release configuration.
- Do not assume Android file paths or iOS sandbox paths are interchangeable. Use platform-neutral file abstractions.
- Use platform-specific implementations only behind small interfaces and test both paths.

## Security and document handling
Property records are sensitive personal information. Before real uploads:
- Require authenticated ownership and server-side authorisation for every case and file.
- Keep originals in private object storage. Use short-lived access URLs.
- Encrypt transport and stored data. Keep keys and secrets outside source control.
- Validate MIME type, file signature, file size, page count and decompression limits.
- Treat PDFs and images as untrusted input. Scan files before processing.
- Do not log document contents, extracted personal identifiers, access tokens or signed URLs.
- Keep an auditable record of upload, access, extraction, correction, export and deletion.
- Use secure OS-backed storage for credentials. Never store tokens in plain preferences.
- Make retention, export and deletion policies explicit before production.

## Resilience and offline behaviour
- Show upload and processing states: queued, uploading, uploaded, processing, review required, failed and retryable.
- Use resumable/chunked uploads for large scans where supported by the backend.
- Preserve local drafts safely and explain whether they are device-only or synchronised.
- Cache only what the user needs. Define expiry and invalidation rules.
- Never show stale cached records as live official verification.
- Make retry actions idempotent. Prevent duplicate cases and uploads after network recovery.
- Handle app backgrounding, process death, low storage, interrupted uploads and expired sessions.

## UX, accessibility and localisation
- Support Tamil and English from the first product-ready release. Do not concatenate translated fragments.
- Test Tamil shaping, mixed Tamil/English survey identifiers, numerals, dates and unit formatting.
- Respect system text scaling, screen readers, reduced motion, contrast and touch target sizes.
- Support small phones, large phones, tablets, landscape and split-screen where practical.
- Use explicit empty/error states and recoverable error actions.
- Do not communicate risk through colour alone.
- Keep legal and evidence disclaimers readable and adjacent to the relevant output.

## Performance and visual effects
- Profile release builds on representative lower- and mid-range Android devices and supported iPhones.
- Avoid decoding large document pages at full resolution when thumbnails or tiled rendering suffice.
- Paginate long records and virtualise long lists.
- Keep expensive OCR and spatial processing off the UI isolate and preferably on backend workers.
- Use Impeller-compatible effects and measure shader compilation, memory and frame times.
- Maps and 3D are optional feature modules. Load them on demand and provide a useful 2D fallback.
- Never present illustrative geometry as an official parcel boundary. Show source, scale, date, coordinate reference system and accuracy/verification status when available.

## Quality gates
Every pull request should:
1. Run formatting and static analysis.
2. Run unit and widget tests.
3. Build Android debug/release artefacts.
4. Build iOS without code signing on macOS CI.
5. Run integration tests on emulators/simulators for critical journeys.
6. Validate accessibility semantics and responsive layouts.
7. Check dependency and secret changes.

Before public release:
- Run device tests on real Android and iOS hardware.
- Verify camera/file/photo permission prompts only when needed.
- Verify app lifecycle and upload interruption/recovery.
- Complete privacy policy, data retention, support and store metadata.
- Complete threat modelling, dependency review and penetration testing appropriate to the data handled.
- Verify app signing, crash reporting redaction and staged rollout/rollback.

## Initial support matrix
The Flutter supported-platforms page is the source of truth for the selected SDK release. At research time, Flutter 3.50 lists Android 24–37 and iOS 15–27 as supported ranges. The project pins Flutter 3.50.1 stable for reproducible local and CI toolchains. These are SDK support ranges, not a final product promise. Pin the SDK and choose minimum OS versions based on audience reach, security support, required plugins and device testing.

## Definition of done
A feature is done only when:
- It works on Android and iOS or has a documented platform-specific alternative.
- Loading, empty, error, retry and offline states are handled.
- Accessibility and localisation are considered.
- Unit/widget tests cover core logic and interactions.
- Integration coverage exists for critical user journeys.
- Sensitive data handling and audit events are reviewed.
- It does not imply title certification, legal determination or official record verification.

## Document import and viewer standards

- Use the native Android/iOS document picker. Do not request broad storage or media-library permission for ordinary PDF/image import.
- Treat picker cancellation as a normal outcome.
- Do not assume a provider URI or temporary path remains available after the picker session. Copy the selected file into app-managed private storage before asynchronous processing.
- Stream large files to disk. Avoid unbounded in-memory reads.
- Validate magic bytes, parser output, size, page count and decoded image dimensions. File extension and declared MIME type are untrusted hints.
- Preserve original bytes immutably. Viewer rotation, OCR, correction and highlights must not modify the source.
- Store rendered pages, thumbnails, OCR text and field extractions as separate derivatives with parent IDs, digests and generator versions.
- Store source-field coordinates in a canonical unrotated page coordinate frame. Apply zoom, pan, fit and rotation only at display time.
- If page mapping is unavailable or unreliable, do not draw an approximate highlight.
- Keep raw OCR text, parsed values, user corrections and user-confirmed values distinct.
- Do not log document names, page text, survey identifiers, owner names, addresses or file contents.
- Do not automatically open embedded PDF attachments or external links.
- Test malformed, corrupt, encrypted, oversized and decompression-heavy documents.
- Ensure temporary import files are cleaned after cancellation, failure, app termination and successful transfer to managed storage.
- The selected PDF engine must pass Android and iOS CI builds and the same synthetic fixture suite before release.



## Local document import implementation

The Flutter prototype uses file_selector 1.1.0 and path_provider 2.1.5:
- The user initiates every file selection through the native document picker.
- Selected content is copied to application-support storage. Do not rely on temporary picker paths.
- The first import limit is 50 MB per file.
- PDF, JPEG, PNG and WebP signatures are checked before the artifact enters the document index.
- SHA-256 is calculated while streaming bytes to a temporary file. The temporary file is renamed only after the stream completes and the signature is accepted.
- Metadata is written through a temporary index and backup recovery path.
- Original filenames are metadata only. Internal storage paths use opaque generated IDs and a detected media-type extension.
- Path resolution must validate artifact IDs and expected relative paths before opening a file.
- The local import state is not proof of authenticity and does not replace malware scanning or server-side validation.
- Local app-private storage is not application-level encryption. A production release needs a reviewed encryption/key-management and device-compromise threat model.
