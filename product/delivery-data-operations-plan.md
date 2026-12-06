# Delivery, Data and Cloud Operations Plan

Status: Active operating plan for the local product worktree and GitHub repository.

## 1. Source of truth and delivery levels

- Local development worktree: active implementation and local verification. Keep source code, migrations, synthetic fixtures and documentation here. Private uploads, local databases, OCR model caches, credentials and signing keys stay outside Git.
- Feature branch: coherent feature work with tests and implementation notes. Do not mix unrelated releases.
- Pull request: reviewable integration point. GitHub Actions runs backend and Flutter quality workflows for changed paths.
- Main branch: reviewed integration baseline. Successful workflows build a downloadable Android debug preview artifact for 14 days.
- Version tag: only after a release checklist passes. The Android release workflow builds a signed APK, calculates SHA-256 and publishes a GitHub pre-release asset.
- GitHub Releases, not Git history: distribute APK binaries. Never commit APKs, AABs, keystores, user documents, local database files or generated private data into the repository.

A feature is reflected in the app when its backend contract, permissions, loading/error/empty states, localization and user workflow are ready. A backend-only foundation is recorded in the implementation log and task board until a user-facing workflow is safe to expose. Database migrations and API contracts ship with the code that uses them. A release is not marked complete until the Android build, tests, checksum and release notes are available.

Automation runs after a reviewed commit reaches GitHub. It does not silently commit or push local changes. A maintainer must approve and publish the source change; after that, CI and release artifact generation are automatic.

## 2. Android distribution

Application identity is `com.jibronacip.tamilnadulandintelligence` on Android and iOS. Treat it as permanent before first external distribution and Play Store registration.

- Pull requests, pushes to `main`, `feature/**` and `work/**`, and manual CI runs build an installable debug APK and retain it as a GitHub Actions artifact for 14 days. Backend and Flutter checks run on those same development branches.
- Version tags matching `vMAJOR.MINOR.PATCH` trigger the signed Android preview-release workflow.
- The release workflow requires four GitHub Actions secrets: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD`.
- Generate the upload key once with `keytool -genkeypair -v -keystore tli-upload-key.jks -alias tli-upload -keyalg RSA -keysize 4096 -validity 10000`. Keep the keystore outside the repository and maintain an encrypted backup. Losing it prevents future APKs from updating the installed app under the same signing identity.
- Add the base64-encoded keystore and its three passwords/alias as the four repository Actions secrets listed above. Generate the base64 value with `base64 -w0 tli-upload-key.jks` on Linux. Do not paste passwords or keystore bytes into source files, chat logs, workflow YAML or GitHub Issues.
- The workflow verifies the tag against `pubspec.yaml`, runs Flutter analysis and tests, requires release signing, builds the APK, publishes its SHA-256 and creates a GitHub pre-release.
- Do not publish a tag from an unreviewed branch. Do not reuse a version code. Increment the `+buildNumber` in `pubspec.yaml` for every published APK.
- Preview builds remain demo-only until a hosted API and real identity provider have passed their release gates. Never ask testers to submit real land records or identity documents to a demo build.

Release destination: https://github.com/jibronacip/tamilnadu-land-intelligence/releases

## 3. Where application data lives

### Identity and login

The intended first-release identity provider is Amazon Cognito User Pools in ap-south-1 (Mumbai), subject to the documented PKCE proof of concept. Cognito will own credentials, password verification, email verification, recovery and provider-side authentication state. The mobile app must never store a user's password.

The app stores short-lived access tokens, refresh tokens and expiry metadata in Android Keystore-backed secure storage or iOS Keychain-backed secure storage. Tokens are sent only over HTTPS to the API. The backend validates access tokens and maps `(issuer, subject)` to its own UUID in `app.users`. Case permissions use that internal UUID, not a Cognito identifier.

Current status: the Flutter PKCE client and backend OIDC verifier exist, but no Cognito pool, app client, hosted domain or production identity configuration exists. The app therefore remains in demo mode unless a development environment is explicitly configured.

### Structured application data

PostgreSQL/PostGIS stores:
- Internal user identity mapping, display name, language, account status and last successful authentication time.
- Cases, memberships and roles, parcel descriptions and identifiers.
- Document metadata, checksums, scan state, OCR extraction provenance, human corrections and comparison evidence.
- Source registry metadata, source permissions, extraction provenance and revocation events.
- Metadata-only audit events for sensitive operations.

The schema does not store user passwords. Audit metadata must never contain document text, OCR text, government ID numbers, access tokens or secrets. `last_authenticated_at` is a coarse account activity marker, not a complete usage history.

### Original files and derived files

Document bytes, page previews, thumbnails and private OCR text payloads belong in private object storage, not PostgreSQL rows or Git. The local development adapter writes under an ignored private directory. An S3-compatible adapter exists, but no real S3 bucket is configured or tested. The six official source entries remain link-only; no official source document is ingested.

### Usage, audit and analytics

The current audit table records selected security and evidence actions as metadata. It is not a full product analytics system. No third-party behavioural analytics service is connected. Add only a reviewed, minimal event taxonomy when the pilot needs product usage measurement. Never collect document content, precise parcel details or personal identifiers for analytics.

### Current reality

There is no production account database, hosted API, production object store or shared user environment. The app's live case/document functions require both an HTTPS API and configured Cognito settings. Local demo/sample content must remain visibly labelled as demo data. A user's future production data will be stored remotely only after the cloud deployment, authentication, authorization, encryption, backup, retention and deletion gates pass.

## 4. Mercury-inspired engineering patterns

Adopt useful patterns, not proprietary Mercury implementation details:

- Keep the API modular. Use separate background workers for malware scanning, OCR, source extraction and deletion rather than creating many microservices.
- Use durable database outboxes, leases, idempotent jobs, bounded retries and deletion coordination for long-running work.
- Carry correlation IDs and structured, content-safe logs through API and worker boundaries.
- Version source metadata and preserve exact document/page/region provenance.
- Add queue-depth, oldest-job-age, retry, OCR outcome, latency and error metrics before scaling.
- Add caching only for safe public reference metadata, with explicit TTL and version-based invalidation. Do not cache private land records or permission-sensitive OCR text in a shared cache.
- Add streaming/bulk processing where it reduces memory use and mobile wait time. Do not hold mobile requests open for OCR or large comparisons.
- Keep API, workers, storage, identity and OCR behind replaceable adapters. Do not introduce Kubernetes or a microservice fleet without measured need.

Already implemented: structured logging and request correlation foundations, health/readiness endpoints, rate limiting, modular API routes, background outbox workers, lease/retry handling, streamed uploads and immutable source provenance. Not yet implemented as a complete production capability: centralized traces/metrics dashboards, cache refresh/invalidation, global source retrieval indexing and a hosted streaming/event platform.

## 5. AWS adoption sequence

### Now: no production AWS resources

Continue local development with the isolated Flutter/Node toolchains, PostgreSQL/PostGIS and private local storage. Keep tests and synthetic fixtures runnable without a paid cloud account. No AWS account setup is required to continue the current product work.

### First cloud proof of concept: identity

You do not need to create an AWS account or pay for AWS services now. When we are ready for the Cognito proof of concept, use a dedicated account or development environment, enable root-account MFA, set an AWS Budget and billing alerts before creating resources, and use IAM Identity Center/roles for daily access. Do not create long-lived access keys or share root credentials.

The accepted identity direction is Cognito User Pools in Mumbai. Create a development pool only when ready to test real Android PKCE login. Configure a public app client with no client secret, managed login, exact redirect scheme, API resource audience, email verification and recovery. Test token claims, refresh/revocation, account disablement and deletion. Set a billing alert and abuse limits before enabling sign-up.

### Private data pilot

Evaluate a coherent AWS deployment against the existing AWS/GCP shortlist and cost model:
- RDS for PostgreSQL with PostGIS for structured data.
- S3 private buckets for original documents, derivatives and private OCR payloads, with encryption, versioning/retention and lifecycle controls.
- ECS Fargate for the modular Node API and separate workers, or another managed container option if the measured workload supports it.
- Secrets Manager for server-side secrets and KMS for encryption key management.
- CloudWatch for logs, metrics and alarms; CloudTrail for AWS account activity.
- Private VPC subnets and security groups. The database and S3 access must not be public.

Keep the current database outbox and worker leases for the first pilot. Add SQS only when independent queue scaling, cross-process delivery or operational isolation justifies it. Do not add Redis/ElastiCache until measured repeated reads or latency justify caching. Do not add Kubernetes, a service mesh or a separate analytics warehouse for the first pilot.

### Before real customer data

Complete data classification, privacy notice and consent, purpose limitation, access-control review, retention schedule, account deletion, document deletion including backup expiry, incident response, backup/restore drills, RPO/RTO, security review, cost model and a small invited pilot. Confirm applicable Indian privacy and contractual requirements with qualified counsel. A Mumbai region alone does not prove compliance.

## 6. Release and operations gates

1. Development identity provider and real Android login tested.
2. HTTPS API deployed with database and storage private.
3. Malware scanner and OCR worker deployed with bounded resource limits.
4. Database and object backups restored in a separate test environment.
5. Access, deletion, retention and audit flows tested end to end.
6. English/Tamil OCR accuracy benchmarked on permissioned representative records.
7. Monitoring, alerting, rate limits and cost budgets active.
8. Invited users receive a clear preview notice and synthetic-data-only instructions until the pilot is approved.

No generated legal answer, public source ingestion or real customer-data pilot bypasses its existing evidence, permission and qualified-review gates.
