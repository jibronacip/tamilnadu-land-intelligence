# Nilam Flutter UI Prototype

A mobile-first, responsive Flutter prototype for Tamil Nadu Land Intelligence.

## Status

Mobile prototype with synthetic workspace data, native local document import and PDF/image viewing. The evidence workspace now lists case-scoped spatial validation reports, imports geometry-free CLI JSON reports and records reviewer decisions through the backend API when authentication and API configuration are supplied. The domain now includes provenance-aware OCR contracts, bounded PDF and raster-image page renderers, and private page-derivative storage. No production OCR engine, backend, cloud upload, map provider or 3D renderer is connected. A provider-configurable Cognito OIDC client foundation now supports browser-based PKCE login and secure token storage, but remains disabled until a development user pool and native callback configuration are supplied.

## Screens included

- Overview: property case summary, evidence metrics, documents, review flags and next actions.
- Documents: synthetic record inventory, native PDF/image import and locally stored document list.
- Document viewer: PDF rendering with previous/next page navigation, zoom, fit-width/fit-page controls; image zoom, pan and view rotation.
- Evidence: illustrative cross-document extent comparison and limitations.
- Action plan: sequenced user and professional review steps.

## Design foundation

- Central tokens and theme in `lib/theme/app_theme.dart`.
- Synthetic content in `lib/data/demo_data.dart`.
- App bootstrap and router in `lib/app/`.
- Workspace screens are split into separate files under `lib/features/workspace/presentation/`.
- Document data is accessed through a repository interface and Riverpod `FutureProvider`; the current adapter serves synthetic fixtures only.
- Tamil and English message catalogs use Flutter ARB generation. The overview, documents, evidence review and action-plan screens use Tamil/English messages. Shared evidence components, document labels, status labels and disclaimers are localized.
- The selected language is stored with `SharedPreferencesAsync`. This preference store is only for non-sensitive settings, never credentials or property documents.
- The app follows the device language when no explicit language preference exists. Users can switch languages from the top bar. Narrow layouts reduce navigation labels and secondary top-bar controls to protect space for Tamil text.
- Adaptive navigation shell and workspace screens in `lib/features/workspace/presentation/`.
- `main.dart` contains only the Flutter/Riverpod bootstrap.
- Adaptive navigation: side navigation on wide layouts and bottom navigation on narrow layouts.
- `go_router` stateful indexed shell keeps each primary destination's navigation branch independent.
- State management and dependency wiring: Riverpod 3.5.0 (foundation selected; feature providers are introduced during refactoring).
- Routing: go_router 18.1.5 with four stateful navigation branches.

## Run locally

Requires Flutter 3.50.1 stable. The repository includes an `.fvmrc` version pin. If you use FVM, run `fvm install` and prefix Flutter commands with `fvm`. From this directory:

```bash
flutter --version  # should report Flutter 3.50.1 and Dart 3.14.0
flutter create --platforms=android,ios .
flutter pub get
flutter run
```

Flutter generates the native Android and iOS runner projects. Android builds run on supported development hosts. iOS builds and signing require macOS with Xcode. The iOS CI job uses a macOS runner to compile an unsigned simulator build.

Do not commit generated signing files, local provisioning profiles or machine-specific settings.

## Important notes

- The sample case, survey reference, patta reference, dates and extents are invented demonstration values. Property documents remain local to the app sandbox. Spatial validation JSON reports are sent to the configured case API only after an owner/editor explicitly registers them.
- The locator graphic is decorative. It is not a map, survey plan or parcel boundary.
- The discrepancy content is illustrative. It is not a legal or title assessment.
- Imported files are copied to app-private application-support storage. The import flow checks the file signature, enforces a 50 MB limit and records a SHA-256 digest. This is local integrity metadata, not authenticity verification.
- Original bytes are kept separate from previews and OCR derivatives. OCR result contracts preserve exact text, engine provenance and source-page polygons. A render planner caps output to 4096 pixels per edge, 8 million pixels and 32 MB of raw RGBA working memory. The PDF and JPEG/PNG/WebP page-render pipelines create bounded PNG derivatives with source provenance and SHA-256 integrity checks. Raster decoding uses EXIF-corrected dimensions and a canonical orientation-aware coordinate frame. A pluggable multi-engine OCR benchmark runner now feeds the same rendered page to candidate adapters and records per-engine timing and validation outcomes. No production OCR engine is selected or connected by default. OCR result persistence, source-field overlays, cloud upload and government submission are not implemented yet.
- The current environment did not have the Flutter/Dart SDK available for local execution. GitHub Actions is configured to run `dart format`, `flutter analyze`, `flutter test` and Android/iOS builds. Device-level Tamil font and accessibility validation remains outstanding.

## Spatial validation report import and review\n\nThe Evidence screen accepts a JSON report created with the backend CLI `npm run spatial:validate -- --manifest <manifest.json> --geojson <data.geojson> --report <report.json>`. Choose the report in the spatial validation panel, inspect its dataset ID, outcome, feature counts and source checksum, then register it to the selected case. The app enforces a 900 KB file limit and an allow-list of report fields. Unknown fields, including geometry, are rejected before transmission. The API also uses strict schemas to reject geometry and unknown fields. Only case owners and editors can register reports. Reviewers, editors and owners can record decisions on invalid features.\n\nRegistration stores the submitted report and claimed source checksum. It does not upload or verify the original GeoJSON, independently recompute its checksum, rerun PostGIS, or certify source authority, parcel identity, positional accuracy, title or legal boundaries. Use synthetic data until source access and commercial/storage/display permissions are documented.\n\n## Next implementation slices

1. Split the shared workspace components into focused component files.
2. Add API-backed repositories, secure persistence and explicit offline behaviour.
3. Validate Tamil typography and long-text layouts on real Android and iOS devices. The app currently relies on native platform font fallback rather than bundling an unverified font.
4. Add OCR processing and source-field overlays with review history.
5. Add encrypted, authenticated cloud sync and audit events only after privacy and threat-model review.
6. Add map adapter only after an approved source and parcel geometry workflow exists.
7. Keep any 3D scene optional and behind a replaceable renderer interface.

The state-management and routing decision is recorded in [ADR 0001](../../architecture/decisions/0001-flutter-state-and-routing.md). The localisation approach is recorded in [ADR 0002](../../architecture/decisions/0002-mobile-localisation.md).


## Mobile engineering standard

See [Android and iOS engineering standards](../../architecture/mobile-engineering-standards.md). These define platform parity, security, document handling, offline behaviour, accessibility, localisation, performance and release gates.

A GitHub Actions workflow formats Dart source, then runs analysis, widget tests and platform builds: [Flutter mobile quality](../../.github/workflows/flutter-mobile.yml).

## Authentication foundation

The unconfigured Cognito client lives in `lib/features/auth/data/cognito_auth_service.dart`. It uses `flutter_appauth 13.1.0` for system-browser Authorization Code + PKCE and `flutter_secure_storage 11.2.0` for Android Keystore-backed and iOS Keychain-backed token storage.

The client requests only the `openid` scope. It requests the API audience as a Cognito resource on the authorization endpoint, then exchanges the authorization code separately with the PKCE verifier and nonce. It stores access and refresh tokens only, refreshes near expiry and coalesces concurrent refresh attempts. The ID token is discarded. Login remains disabled until build-time Cognito settings and native callback registration are supplied.

See [Mobile authentication setup](docs/authentication.md) and [ADR 0007](../../architecture/decisions/0007-identity-provider.md). No AWS resources or paid services are provisioned by this code.

## Document viewer foundation

The viewer architecture and acceptance criteria are defined before adding a native PDF dependency:

- [Document Viewer and Evidence Overlay Architecture](../../architecture/document-viewer-and-evidence-overlay.md)
- [Document Viewer Acceptance Test Matrix](../../research/document-viewer-acceptance-test-matrix.md)
- [ADR 0003: Document Rendering and Native File Import](../../architecture/decisions/0003-document-rendering-and-import.md)

The document domain defines immutable original artifacts, derivatives, page geometry, OCR field provenance and append-only review events. Synthetic tests cover source-coordinate bounds, quarter-turn rotation, OCR page provenance, invalid geometry and bounded render planning. These tests have not yet been confirmed by a successful CI run.

The PDF renderer is pdfrx 3.2.0 and the native file picker is file_selector 1.1.0. pdfrx requires Flutter 3.50 / Dart 3.14 and iOS 15 or later. CI sets the iOS deployment target to 15.0. The application copies selected files into app-private storage and preserves originals as immutable artifacts.

The local import adapter, app-private storage, PDF/image viewer screen and viewer navigation controls are implemented. Their platform builds remain unverified. The PDF and JPEG/PNG/WebP page-render pipelines and private derivative repository are implemented. Next: run the benchmark harness against Tesseract Tamil and PaddleOCR Tamil adapters, validate PDF rotation landmarks on Android/iOS, and persist benchmark results before evidence overlays.



## PDF page rendering slice

See [Page Rendering Pipeline](../../architecture/page-rendering-pipeline.md). The current service renders one PDF page at a time through pdfrx, records intrinsic rotation separately and requests an unrotated render for the canonical OCR coordinate frame. Rendered PNG derivatives are stored separately from originals with source metadata and SHA-256 checks. This slice has not yet passed CI or physical-device validation. JPEG/PNG/WebP rendering is now implemented; EXIF fixture coverage and OCR integration remain pending.


Raster-image rendering uses Flutter's ImageDescriptor and codec APIs to read EXIF-corrected dimensions and decode directly to bounded output dimensions. It verifies the original image byte length and SHA-256 before decoding. Animated WebP currently contributes only its first frame. See [Page Rendering Pipeline](../../architecture/page-rendering-pipeline.md).


The OCR benchmark runner is defined in `lib/features/documents/domain/ocr_benchmark_runner.dart`. It renders each source page once, supplies the same private PNG derivative to each candidate sequentially, validates coordinate frames and source provenance, and records elapsed time or a generic failure category. Candidate engines are injected, so no OCR vendor is silently selected. See [Tamil Document Intelligence](../../architecture/tamil-document-intelligence.md).
