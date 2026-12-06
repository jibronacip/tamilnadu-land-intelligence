# ADR-0012: Application identity and Android preview distribution

- Status: Accepted for implementation
- Date: 2026-12-06
- Decision owner: Project owner (delegated implementation decision)

## Context

The Android runner still used the placeholder application ID `com.example.tamilnadu_land_intelligence`. The iOS runner used a different placeholder bundle identifier. A stable identity is required before sharing APKs or registering the app in an app store. APK binaries should not be committed to Git history.

## Decision

- Use `com.jibronacip.tamilnadulandintelligence` as the Android application ID, Android namespace, iOS bundle identifier and OAuth redirect scheme.
- Use GitHub Actions artifacts for short-lived debug APKs from pull requests, main pushes and manual CI runs.
- Use GitHub Releases for versioned, signed Android preview APKs. Release builds require a single protected upload keystore supplied through GitHub Actions secrets.
- Keep APKs, keystores, passwords and user data out of Git history.
- Publish preview releases as pre-releases. They are not Play Store production releases.

## Consequences

- The application identity is fixed before first external distribution. Changing it later would create a different install identity.
- A persistent upload key is required for in-place APK updates. It must be backed up securely outside the repository.
- GitHub Actions can build and publish releases automatically after reviewed code is merged and a matching version tag is pushed.
- The current preview remains demo-only until hosted API and identity configuration are verified.

## Release safeguards

- Version tag must match the app version in `pubspec.yaml`.
- Release workflow reruns Flutter analysis and tests.
- Release signing is mandatory in CI and cannot silently fall back to the debug key.
- APK SHA-256 is published beside the APK.
- Release notes prohibit uploading real property records or identity documents to the demo environment.
