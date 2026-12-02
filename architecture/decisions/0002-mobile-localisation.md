# ADR 0002: Mobile localisation and language preference

- Status: Accepted for the initial mobile implementation
- Date: 2026-12-02
- Scope: Flutter Android and iOS client

## Context

The product serves citizens in Tamil Nadu. English-only navigation and workflows would create an avoidable access barrier. Tamil and English must be supported from the first usable release, with a structure that can add more locales later.

Property records also contain identifiers and names whose source form matters. Localisation must never rewrite source evidence or alter survey numbers, subdivision identifiers, patta references, registration references, extents or dates extracted from records.

## Decision

- Use Flutter's built-in gen-l10n pipeline with ARB files under `lib/l10n/`.
- Keep English (`en`) as the template locale and Tamil (`ta`) as the second supported locale.
- Keep generated localisation code in the application source tree, not the removed synthetic `package:flutter_gen` package.
- Use `AppLocalizations` and the Flutter Material, Widgets and Cupertino localisation delegates.
- Follow the device locale when the user has not selected an app language.
- Persist an explicit language selection as a language code through `SharedPreferencesAsync`.
- Treat shared preferences as a non-critical settings store only. Never store credentials, document contents, property records or security tokens there.
- Keep UI text in ARB resources. Do not add new hard-coded user-facing strings to feature widgets.
- Format user-facing dates and numbers with locale-aware formatters, while retaining exact source strings for legal and land-record identifiers.

## Alternatives considered

### Device locale only

Rejected as the only mechanism. Some users prefer an app language that differs from their device language.

### A third-party localisation framework

Deferred. Flutter gen-l10n covers the current two-language requirement without adding another runtime dependency or translation abstraction.

### Store language in secure storage

Rejected for this preference. A language code is not a secret. Secure storage remains reserved for authentication material and other secrets.

## Consequences

- Every new UI feature must add reviewed English and Tamil messages.
- Translation review is required for legal and administrative terms. Machine translation alone is insufficient.
- Tamil typography, mixed-script content, text scaling, long labels and screen-reader output require explicit testing on Android and iOS.
- Date and number formatting must not be used to normalise original document text.
- The current implementation localizes the workspace shell only. Full feature-screen localisation remains incomplete.
- The language preference is a convenience setting, not a critical user record. If persistence fails, the app must remain usable and report no false success.

## Acceptance checks

- Generated English and Tamil catalogues load in tests.
- The selected language is reflected in the workspace shell.
- A saved Tamil selection is restored on app startup.
- English and Tamil date and extent messages accept typed values.
- Unsupported locale codes are rejected.
- No sensitive user data is written to shared preferences.
