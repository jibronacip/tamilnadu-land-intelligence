# Nilam Flutter UI Prototype

A mobile-first, responsive Flutter prototype for Tamil Nadu Land Intelligence.

## Status

UI prototype only. It uses synthetic sample data and local in-memory navigation. No backend, authentication, document upload, OCR, map provider or 3D renderer is connected.

## Screens included

- Overview: property case summary, evidence metrics, documents, review flags and next actions.
- Documents: uploaded document inventory and upload entry point placeholder.
- Evidence: illustrative cross-document extent comparison and limitations.
- Action plan: sequenced user and professional review steps.

## Design foundation

- Central tokens and theme in `lib/theme/app_theme.dart`.
- Synthetic content in `lib/data/demo_data.dart`.
- Screen shell and reusable UI components in `lib/main.dart`.
- Adaptive navigation: side navigation on wide layouts and bottom navigation on narrow layouts.
- No third-party package dependencies in this first UI slice.

## Run locally

Requires a current stable Flutter SDK.

1. Create a fresh Flutter app shell in a separate folder:
   ```bash
   flutter create --platforms=android,ios,web nilam_app
   ```
2. Copy this prototype's `lib/` folder and `pubspec.yaml` into the generated `nilam_app/` folder, replacing its starter files.
3. From `nilam_app/`, run:
   ```bash
   flutter pub get
   flutter run -d chrome
   ```
   Or run on a connected Android device with `flutter run`.

## Important notes

- The sample case, survey reference, patta reference, dates and extents are invented demonstration values. Do not use them for a real property.
- The locator graphic is decorative. It is not a map, survey plan or parcel boundary.
- The discrepancy content is illustrative. It is not a legal or title assessment.
- Buttons marked as planned are placeholders. No file is uploaded or submitted.
- The current environment did not have the Flutter/Dart SDK available, so the source has not been executed or device-tested here. Run `flutter analyze` and `flutter test` before extending it.

## Next implementation slices

1. Extract widgets from `main.dart` into feature folders.
2. Add Tamil/English localisation and a validated Tamil font strategy.
3. Add real document upload with private storage and audit events.
4. Build a document canvas with page/region provenance.
5. Add map adapter only after an approved source and parcel geometry workflow exists.
6. Keep any 3D scene optional and behind a replaceable renderer interface.
