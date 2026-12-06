# Nilam Flutter UI Prototype

A mobile-first, responsive Flutter prototype for Tamil Nadu Land Intelligence.

## Status

Mobile-first Flutter prototype with synthetic workspace data, local PDF/image viewing and a live case-scoped document client. When API, identity and private-storage settings are configured, the app lists case documents, streams PDF/JPEG/PNG uploads into backend quarantine, displays scan status, loads persisted extraction runs and submits append-only human field reviews. The evidence workspace also lists case-scoped spatial validation reports, imports geometry-free CLI JSON reports and records reviewer decisions through the backend API. The domain includes provenance-aware OCR contracts, bounded PDF and raster-image page renderers, and private page-derivative storage. A self-hosted PaddleOCR 3.7.0 / PP-OCRv5 Tamil-English backend worker now generates source-linked OCR regions after malware clearance. It remains disabled by default until the private Python runtime, model cache, ClamAV scanner and storage settings are configured. No map provider or 3D renderer is connected. Supabase Auth email/password sign-in uses PKCE and secure token storage when the public project URL and publishable key are configured at build time.

## Screens included

- Overview: property case summary, evidence metrics, documents, review flags and next actions.
- Documents: case-scoped private uploads, malware-scan status and extraction review when signed in; synthetic record inventory remains available in demo mode.
- Document viewer: PDF rendering with previous/next page navigation, zoom, fit-width/fit-page controls; image zoom, pan and view rotation.
- Evidence: live case-scoped comparison of human-classified document fields, with source-page links and explicit unreviewed/difference states; generic OCR regions are not guessed into semantic fields.
- Action plan: sequenced user and professional review steps.
- Sources: bilingual, searchable catalogue of official Tamil Nadu land-record services, e-Sevai workflows, department guidance and statutory sources. With API_BASE_URL configured, the app reads versioned metadata from the public backend registry without requiring a sign-in token. Without an API URL, it uses the local demo catalogue. Configured API failures show a retry state rather than silently falling back to stale data. Entries show authority, checked/publication dates, direct links and scope cautions. This is a source directory only; it does not yet retrieve source text or generate answers.

## Design foundation

- Central tokens and theme in `lib/theme/app_theme.dart`.
- Synthetic content in `lib/data/demo_data.dart`.
- App bootstrap and router in `lib/app/`.
- Workspace screens are split into separate files under `lib/features/workspace/presentation/`.
- Document data is accessed through a repository interface and Riverpod `FutureProvider`; the current adapter serves synthetic fixtures only.
- Tamil and English message catalogs use Flutter ARB generation. The overview, documents, evidence review, action-plan and official-source screens use Tamil/English messages. Shared evidence components, document labels, status labels and disclaimers are localized.
- The selected language is stored with `SharedPreferencesAsync`. This preference store is only for non-sensitive settings, never credentials or property documents.
- The app follows the device language when no explicit language preference exists. Users can switch languages from the top bar. Narrow layouts reduce navigation labels and secondary top-bar controls to protect space for Tamil text.
- Adaptive navigation shell and workspace screens in `lib/features/workspace/presentation/`.
- `main.dart` contains only the Flutter/Riverpod bootstrap.
- Adaptive navigation: side navigation on wide layouts and bottom navigation on narrow layouts.
- `go_router` stateful indexed shell keeps each primary destination's navigation branch independent across six workspace destinations.
- State management and dependency wiring: Riverpod 3.5.0 (foundation selected; feature providers are introduced during refactoring).
- Routing: go_router 18.1.5 with six stateful navigation branches.

## Run locally

Requires Flutter 3.50.1 stable and Dart 3.14.0. The repository includes an `.fvmrc` version pin. If you use FVM, run `fvm install` and prefix Flutter commands with `fvm`. On the current Arch Linux development machine, source the isolated project toolchain with `source "$HOME/.local/share/tli-tools/tamilnadu-land-intelligence/flutter-env.sh"`. This also places the Pub package cache inside the project tools directory. The Android and iOS runner projects are checked in. From this directory:

```bash
flutter --version  # should report Flutter 3.50.1 and Dart 3.14.0
flutter pub get
flutter run
```

Android builds require the Android SDK, platform tools and an emulator or device. iOS builds and signing require macOS with Xcode and CocoaPods. The iOS CI job uses a macOS runner to compile an unsigned simulator build. The checked-in callback URI scheme is `com.jibronacip.tamilnadulandintelligence://auth-callback`. It must be allow-listed in Supabase Auth redirect URLs before testing email confirmation and password recovery.

Do not commit generated signing files, local provisioning profiles or machine-specific settings.

## Important notes

- The sample case, survey reference, patta reference, dates and extents are invented demonstration values. The live case-document workflow now uploads PDF, JPEG and PNG files to the authenticated case API using a streamed, idempotent reservation and upload. The backend keeps received files in private quarantine until its malware scan marks them clean. Spatial validation JSON reports are sent to the configured case API only after an owner/editor explicitly registers them.
- The locator graphic is decorative. It is not a map, survey plan or parcel boundary.
- Live comparison values come from available case documents and append-only human field reviews. The comparison flags differences for review only. It does not establish title, ownership, fraud or legal effect.
- The legacy local artifact repository remains available for local prototype workflows and tests. The live case-document screen uses the authenticated API upload path. The backend streams, signature-checks, size-checks and hashes uploaded bytes before storing them in private quarantine. A SHA-256 digest establishes byte integrity, not document authenticity.
- Original bytes are kept separate from previews and OCR derivatives. OCR result contracts preserve exact text, engine provenance and source-page polygons. A render planner caps output to 4096 pixels per edge, 8 million pixels and 32 MB of raw RGBA working memory. The PDF and JPEG/PNG/WebP page-render pipelines create bounded PNG derivatives with source provenance and SHA-256 integrity checks. Raster decoding uses EXIF-corrected dimensions and a canonical orientation-aware coordinate frame. A pluggable multi-engine OCR benchmark runner now feeds the same rendered page to candidate adapters and records per-engine timing and validation outcomes. The backend exposes case-scoped extraction-result and append-only field-review APIs, including human-assigned field classification stored on each review event without mutating the original OCR field. The Flutter app now has a review screen for persisted extraction records and a live evidence comparison panel. The backend now has a self-hosted PaddleOCR 3.7.0 / PP-OCRv5 Tamil-English baseline and a tested upload-to-review integration using synthetic records. The worker remains opt-in and disabled by default until deployment settings and representative land-record benchmarks are approved. The review screen now loads authenticated private page previews and overlays OCR regions in the source-page coordinate frame. The extraction API returns every source page, including pages without detected text. Reviewers can move between pages with previous/next controls, select a page directly, or use a lazy horizontal thumbnail strip. Thumbnails are separately generated at a maximum 480-pixel edge and fetched through an authenticated, integrity-checked private endpoint. OCR field cards include a keyboard-operable action to highlight the field on its source page. Government submission is not implemented.
- Flutter 3.50.1 and Dart 3.14.0 are installed in an isolated user-local tools directory on the current Arch Linux development machine. Android and iOS native runner projects are checked in, including Android API 23+, disabled Android backup, HTTPS-only main manifest, a debug-only cleartext override, Internet permission and a development AppAuth callback scheme. The iOS runner targets iOS 15.0 and has a matching development callback URL type. The generated Gradle wrapper scripts and JAR are checked in; machine-specific `local.properties` remains ignored. The document-review screen and its new widget tests pass Dart formatting, `flutter analyze` reports no issues, and all 145 Flutter tests pass. A repository-wide formatting check identifies 50 existing Dart files needing formatter normalization; those unrelated and concurrent files were not mass-reformatted. Android SDK/build and physical-device checks remain outstanding. iOS builds and signing require macOS with Xcode and CocoaPods. GitHub Actions verifies the checked-in native projects and runs Android/iOS builds. Device-level Tamil font and accessibility validation remains outstanding.

## Spatial validation report import and review\n\nThe Evidence screen accepts a JSON report created with the backend CLI `npm run spatial:validate -- --manifest <manifest.json> --geojson <data.geojson> --report <report.json>`. Choose the report in the spatial validation panel, inspect its dataset ID, outcome, feature counts and source checksum, then register it to the selected case. The app enforces a 900 KB file limit and an allow-list of report fields. Unknown fields, including geometry, are rejected before transmission. The API also uses strict schemas to reject geometry and unknown fields. Only case owners and editors can register reports. Reviewers, editors and owners can record decisions on invalid features.\n\nRegistration stores the submitted report and claimed source checksum. It does not upload or verify the original GeoJSON, independently recompute its checksum, rerun PostGIS, or certify source authority, parcel identity, positional accuracy, title or legal boundaries. Use synthetic data until source access and commercial/storage/display permissions are documented.\n\n## Next implementation slices

1. Split the shared workspace components into focused component files.
2. Add API-backed repositories, secure persistence and explicit offline behaviour.
3. Validate Tamil typography and long-text layouts on real Android and iOS devices. The app currently relies on native platform font fallback rather than bundling an unverified font.
4. Validate thumbnail loading and keyboard/screen-reader navigation on physical Android and iOS devices.
5. Add encrypted, authenticated cloud sync and audit events only after privacy and threat-model review.
6. Add map adapter only after an approved source and parcel geometry workflow exists.
7. Keep any 3D scene optional and behind a replaceable renderer interface.

The state-management and routing decision is recorded in [ADR 0001](../../architecture/decisions/0001-flutter-state-and-routing.md). The localisation approach is recorded in [ADR 0002](../../architecture/decisions/0002-mobile-localisation.md).


## Mobile engineering standard

See [Android and iOS engineering standards](../../architecture/mobile-engineering-standards.md). These define platform parity, security, document handling, offline behaviour, accessibility, localisation, performance and release gates.

A GitHub Actions workflow formats Dart source, then runs analysis, widget tests and platform builds: [Flutter mobile quality](../../.github/workflows/flutter-mobile.yml).

## Authentication foundation

The app uses Supabase Auth email/password sign-up, sign-in, sign-out and password recovery through `supabase_flutter`. Build with the public `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` values plus `API_BASE_URL`. Session and PKCE data use `flutter_secure_storage` backed by Android Keystore/iOS Keychain. Register the callback `com.jibronacip.tamilnadulandintelligence://auth-callback` in Supabase Auth redirect URLs. Each tester must use an individual app account. The GitHub, Supabase dashboard and Render dashboard credentials are not app credentials.

Email confirmation and password recovery return through the registered native callback. Supabase's default email sender is restricted to team-member addresses and has a low rate limit. Configure custom SMTP before inviting friends or other external testers. The Android preview release is built by [the Android preview workflow](../../.github/workflows/android-preview-release.yml) after the public app Variables and long-lived signing Secrets are configured. No Supabase secret/service-role key or database credential belongs in the app.

## Document viewer foundation

The viewer architecture and acceptance criteria are defined before adding a native PDF dependency:

- [Document Viewer and Evidence Overlay Architecture](../../architecture/document-viewer-and-evidence-overlay.md)
- [Document Viewer Acceptance Test Matrix](../../research/document-viewer-acceptance-test-matrix.md)
- [ADR 0003: Document Rendering and Native File Import](../../architecture/decisions/0003-document-rendering-and-import.md)

The document domain defines immutable original artifacts, derivatives, page geometry, OCR field provenance and append-only review events. Synthetic tests cover source-coordinate bounds, quarter-turn rotation, OCR page provenance, invalid geometry and bounded render planning. These tests have not yet been confirmed by a successful CI run.

The PDF renderer is pdfrx 3.2.0 and the native file picker is file_selector 1.1.0. pdfrx requires Flutter 3.50 / Dart 3.14 and iOS 15 or later. CI sets the iOS deployment target to 15.0. The application copies selected files into app-private storage and preserves originals as immutable artifacts.

The local import adapter, app-private storage, PDF/image viewer screen and viewer navigation controls are implemented. Their platform builds remain unverified. The PDF and JPEG/PNG/WebP page-render pipelines and private derivative repository are implemented. The extraction review now lists every document page, including pages with no detected text, and provides direct page selection plus previous/next navigation. Next: run the benchmark harness against Tesseract Tamil and PaddleOCR Tamil adapters, validate PDF rotation landmarks, thumbnail loading and private page previews on Android/iOS, and verify assistive-technology focus order.



## PDF page rendering slice

See [Page Rendering Pipeline](../../architecture/page-rendering-pipeline.md). The current service renders one PDF page at a time through pdfrx, records intrinsic rotation separately and requests an unrotated render for the canonical OCR coordinate frame. Rendered PNG derivatives are stored separately from originals with source metadata and SHA-256 checks. This slice has not yet passed CI or physical-device validation. JPEG/PNG/WebP rendering is implemented; EXIF fixture coverage and physical-device preview validation remain pending. The review screen now loads authenticated private page previews and draws source-linked OCR bounding boxes. The backend OCR worker has passed real PaddleOCR inference on synthetic Tamil-English PNG and PDF fixtures.


Raster-image rendering uses Flutter's ImageDescriptor and codec APIs to read EXIF-corrected dimensions and decode directly to bounded output dimensions. It verifies the original image byte length and SHA-256 before decoding. Animated WebP currently contributes only its first frame. See [Page Rendering Pipeline](../../architecture/page-rendering-pipeline.md).


The OCR benchmark runner is defined in `lib/features/documents/domain/ocr_benchmark_runner.dart`. It renders each source page once, supplies the same private PNG derivative to each candidate sequentially, validates coordinate frames and source provenance, and records elapsed time or a generic failure category. Candidate engines are injected, so no OCR vendor is silently selected. See [Tamil Document Intelligence](../../architecture/tamil-document-intelligence.md).
