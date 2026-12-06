# Supabase + Render pilot setup

Status: the Render preview API is deployed and its `/health/ready` endpoint currently reports the database as available. The Supabase project exists in Mumbai. The public mobile publishable key, Auth redirect allowlist and custom SMTP status still need dashboard verification. No service-role key, database password or other private project credential is stored in this repository.

## Target for the first invited pilot

- Supabase Auth owns user registration, password handling, email verification, recovery and sessions.
- Supabase PostgreSQL stores the application's structured data and the existing `app` schema.
- Supabase Storage holds private files only after the scanning and deletion workers are deployed and tested.
- Render hosts the existing Node.js API in Singapore, the closest available Render region to Tamil Nadu.
- Flutter continues to call the API. It must not connect to PostgreSQL or use a storage service-role/S3 secret directly.
- AWS remains a later hosting option. The API uses PostgreSQL, OIDC/JWKS and S3-compatible adapters to keep provider coupling low.

This is a controlled pilot architecture, not a production availability commitment.

### Free-tier limits to plan around

- Supabase Free currently includes 500 MB database size, 1 GB file storage and 5 GB egress. Projects with too little database activity over a 7-day period can be paused. Free projects do not include downloadable automatic database backups.
- Render Free web services receive 750 instance hours per workspace each month and sleep after 15 minutes without inbound traffic. Wake-up takes about a minute. Their filesystems are ephemeral.
- Render Free does not provide shell access, one-off jobs, background workers or cron jobs.

These limits are acceptable for development and an invited API preview. They are not a data durability or availability plan for real land records.

## Supabase project setup

1. Check the project region. Mumbai (`ap-south-1`) is preferred for the first pilot. If the project was created in another region, do not delete it or create another project yet; tell us the region so we can assess latency first. Supabase project regions are not normally changeable after creation.
2. Enable the `postgis` extension from Database → Extensions. Current migrations do not automatically enable extensions.
3. Open Settings → JWT Keys. Use the `Migrate JWT secret` action to create the new signing-key setup, then rotate to the asymmetric standby key (ES256 preferred, RS256 supported). The backend verifies access-token signatures against the project's public JWKS endpoint. Do not use the legacy shared HS256 JWT secret as a JWKS source. Do not revoke the previous key until the new key has been verified and the app/API integration is confirmed.
4. Keep email/password sign-in enabled and email confirmation enabled. Keep the public signup policy limited to the pilot cohort.
5. The default Supabase email service sends only to project-organization team addresses and is limited to 2 emails per hour. It is suitable for initial owner-only testing, not external testers. Configure a custom SMTP provider before inviting friends or coworkers. Supabase lists Resend, Brevo, SES, Postmark and SendGrid as compatible providers.
6. Store the database password in a password manager. Never put it in Git, Flutter build arguments, issue comments or chat. Do not generate S3 access keys yet; document storage remains disabled until the worker host is ready.

When generated later, Supabase S3 access keys have full access to Storage and bypass Storage RLS. They are server-only credentials. The application API must perform case-membership authorization before every object read, write or delete. The mobile app must never receive these keys.

## Database connection from Render

Use the Supabase Connect dialog and select the shared pooler in session mode. Render is IPv4-only, while Supabase direct database connections are IPv6-only unless the paid IPv4 add-on is enabled. The shared session pooler is IPv4-compatible on every plan and supports the persistent session features and advisory locks used by this backend and its migration runner. Render is configured for Singapore to keep it closer to the Indian pilot audience; the Supabase project region remains the primary latency factor.

Copy the actual host and username from the dashboard. Do not construct the pooler hostname yourself.

Render environment variables:

- `DB_HOST`: exact shared-pooler host from Supabase Connect.
- `DB_PORT`: `5432`.
- `DB_NAME`: `postgres`.
- `DB_USER`: exact session-pooler username, normally `postgres.<PROJECT_REF>`.
- `DB_PASSWORD`: project database password.
- `DB_SSL`: `true`.

The database password must be URL-safe only if you choose to use a URI connection string. This backend currently uses separate connection fields, so enter the raw password in Render's secret environment field.

## API authentication settings

Use the Supabase project URL as the issuer base. The API variables are:

- `OIDC_ISSUER`: `https://<PROJECT_REF>.supabase.co/auth/v1`
- `OIDC_AUDIENCE`: `authenticated`
- `OIDC_JWKS_URL`: `https://<PROJECT_REF>.supabase.co/auth/v1/.well-known/jwks.json`
- `OIDC_REQUIRED_ROLE`: `authenticated`
- `OIDC_MAX_TOKEN_AGE_SECONDS`: `3600` (Supabase's default access-token lifetime is one hour; keep this aligned with the configured project value).

The API verifies signature, issuer, audience, expiry, subject and the `authenticated` role. It rejects anonymous and service-role tokens. It maps `(issuer, subject)` to an internal UUID in `app.users`; it does not store passwords or provider refresh tokens.

The Flutter client now uses `supabase_flutter` for email/password sign-up, sign-in, refresh, sign-out and password recovery. The password reset email returns through the same registered callback, and the app then prompts the user to set a new password. Session JSON and PKCE verifier data use Android Keystore/iOS Keychain through `flutter_secure_storage`. Build the app with the public project URL and publishable key only:

- `SUPABASE_URL`: project URL from Supabase Settings → API.
- `SUPABASE_PUBLISHABLE_KEY`: publishable key from Supabase Settings → API Keys. The legacy anon key is also public, but prefer the publishable key for new projects.
- `API_BASE_URL`: the HTTPS Render API URL after deployment.

Example Android build command after those three public values are available locally:

```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL="https://<PROJECT_REF>.supabase.co" \
  --dart-define=SUPABASE_PUBLISHABLE_KEY="sb_publishable_..." \
  --dart-define=API_BASE_URL="https://<RENDER_SERVICE>.onrender.com"
```

The GitHub dashboard login used to create your Supabase and Render accounts is only for managing those platforms. It does not create an app user. App users register separately through the app's Supabase email/password flow.

The mobile app must never contain a Supabase secret/service-role key, database password or S3 secret. The original demo app and iOS app use `com.jibronacip.tamilnadulandintelligence://auth-callback`. The Android invited-pilot APK uses `com.jibronacip.tamilnadulandintelligence.pilot://auth-callback`, supplied through the `AUTH_REDIRECT_URL` build define. Add both URLs to Authentication → URL Configuration → Redirect URLs before testing sign-up and password recovery. The Android manifest registers both schemes so the pilot callback returns to the pilot installation rather than the demo app.

## Storage compatibility settings

When the document processing workers are ready, configure these Render environment variables:

- `DOCUMENT_STORAGE_PROVIDER`: `s3`.
- `S3_ENDPOINT`: exact S3 endpoint shown by Supabase Storage settings.
- `S3_REGION`: exact region shown beside the endpoint.
- `S3_BUCKET`: `private-land-documents`.
- `S3_ACCESS_KEY_ID`: generated Supabase S3 access key.
- `S3_SECRET_ACCESS_KEY`: generated Supabase S3 secret.
- `S3_FORCE_PATH_STYLE`: `true`.
- `S3_OBJECT_VERSIONING_SUPPORTED`: `false`.

Supabase's S3 endpoint does not implement `ListObjectVersions` or version-specific delete operations. Keep bucket-level object versioning disabled for this adapter. The backend uses `ListObjectsV2` and `DeleteObject`; application-level document versions already use unique storage keys. Supabase object versioning is in public alpha and can be enabled later only after a separate Storage API version-list/delete implementation is tested.

Keep `DOCUMENT_STORAGE_PROVIDER=disabled` until the scan, OCR, document-deletion and orphan-reconciliation workers have a reliable host and have passed integration tests. Do not accept real user documents while these workers are unavailable.

## Render deployment

The root `render.yaml` defines a free API preview service. Create it through Render → New → Blueprint and select this repository. Render will ask for the `sync: false` values. Do not deploy until the database and OIDC values have been entered and verified. For this single-instance pilot, the start command runs the checksum-verified, advisory-locked migration runner before starting the API. Keep this startup migration shortcut limited to the pilot; use a separate reviewed migration job before production or multi-instance deployment.

The API listens on Render's injected `PORT` and exposes `/health/live` and `/health/ready`. The database connection is encrypted. No user files are written to the Render filesystem.

Free Render web services spin down after 15 minutes without inbound traffic, then take about a minute to wake. They have an ephemeral filesystem, no SSH shell, no one-off jobs, and no free background-worker or cron service. Free instances also have monthly usage limits and can be suspended if outbound traffic is unusually high. This means the free service is suitable for an invited functional preview of API-backed case and parcel workflows, but not yet for a complete document-upload/OCR workflow or users expecting always-on response times.

## Pilot gates before inviting users

1. Supabase region and PostGIS extension confirmed.
2. Asymmetric JWT signing key enabled and JWKS endpoint returns a public key.
3. Supabase email verification and recovery configured.
4. Flutter Supabase Auth implementation completed and tested on Android and iOS, including email confirmation and password recovery deep links, secure token persistence and password update.
5. Render API deployed with TLS and database connectivity verified.
6. All migrations run against the new empty Supabase database and schema is checked.
7. Case ownership, membership isolation, account suspension and token expiry tested with two separate users.
8. Document storage stays disabled until malware scanning and background workers are hosted and tested.
9. Privacy notice, data retention, account deletion, backup/restore plan and support contact are ready before real land records are accepted.

## Later AWS migration

- PostgreSQL schema and migration history move through PostgreSQL backup/restore or controlled logical migration.
- Supabase Auth users do not automatically become Cognito users. Identity migration requires a planned account-linking or password-reset process.
- Supabase Storage objects move with a verified object-copy process. Reconcile object keys and checksums against `app.document_versions` before switching the API.
- Change the OIDC issuer/JWKS settings and S3 endpoint/credentials. Keep the same internal `app.users.id` values so case ownership remains stable.
- Run a read-only migration rehearsal and restore test before changing production traffic.


## Supabase PostgreSQL TLS certificate on Render

The backend verifies PostgreSQL TLS certificates. Supabase's database CA is not necessarily present in the Node.js runtime trust store, so Render must receive the Supabase database root certificate explicitly.

1. In Supabase, open Database → Settings → SSL Configuration and download the database root certificate.
2. Convert the certificate file to a single-line Base64 value locally: `base64 -w 0 prod-ca-2021.crt` (on macOS use `base64 < prod-ca-2021.crt | tr -d '\\n'`).
3. In Render → tli-api-preview → Environment, set `DB_SSL_CA_BASE64` to that complete Base64 output. Keep `DB_SSL=true`.
4. Save changes and redeploy. The backend decodes the PEM and passes it to Node PostgreSQL TLS with `rejectUnauthorized: true`, retaining certificate and hostname verification.

Never set `NODE_TLS_REJECT_UNAUTHORIZED=0`, `rejectUnauthorized: false`, or disable database SSL to work around certificate errors.


## Android invited-pilot distribution

The Android preview release workflow reads only public client configuration from GitHub repository Variables. Add these under the repository Settings → Secrets and variables → Actions → Variables:

- `TLI_API_BASE_URL` = `https://tli-api-preview.onrender.com`
- `TLI_SUPABASE_URL` = `https://jdagaqctjjwfwefekgns.supabase.co`
- `TLI_SUPABASE_PUBLISHABLE_KEY` = the `sb_publishable_...` key from the Mumbai Supabase project. A legacy `anon` public key is also accepted if the project has not issued a publishable key. This value is public client configuration, never a service-role or secret key.

These are public app configuration values, not database or service-role credentials. Never add a Supabase secret/service-role key, database password, S3 secret or JWT signing secret to the mobile build.

The pilot release uses the distinct Android application ID `com.jibronacip.tamilnadulandintelligence.pilot`. This leaves the original demo/debug application installed separately on the same phone. Subsequent pilot releases keep this application ID and the same long-lived signing certificate, allowing Android in-place updates without uninstalling the pilot app or clearing its data. Do not change the suffix or regenerate the signing key after the first pilot release.

The workflow also requires the Android signing values under GitHub Actions Secrets: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD`. The keystore is a long-lived app identity. Keep an offline encrypted backup and never regenerate it for an existing app identity. Without these secrets, no signed GitHub APK is published.

After configuring the public Variables and signing Secrets, publish a tag matching `prototype/flutter_app/pubspec.yaml` (currently `v0.1.0`). The workflow runs backend migration/tests and Flutter analysis/tests before publishing a GitHub pre-release with a universal signed APK and SHA-256 checksum. Test the first install and an in-place upgrade on a spare Android device before inviting other users. Do not install a differently signed build over an existing installation; Android rejects the signature mismatch.

The APK is independent of USB after installation. It reaches the API over mobile data or Wi-Fi. USB is only needed for direct development/debugging. The first Render Free API request after idle can be delayed by a cold start. Case/document APIs require a signed-in app account. Each friend should register their own Supabase account. GitHub, Supabase dashboard and Render dashboard credentials are not app credentials.

Before inviting friends, configure custom SMTP under Supabase Authentication → SMTP Settings and test email confirmation and password recovery with an external address. Supabase's default email sender is restricted to team-member addresses and limited to approximately two messages per hour. Do not announce open registration until the external email flow has been tested.
