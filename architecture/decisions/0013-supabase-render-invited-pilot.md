# ADR-0013: Supabase + Render for the invited pilot

- Status: Accepted for the controlled invited pilot
- Date: 2026-12-06
- Decision owner: Project owner
- Supersedes for pilot scope: ADR-0007's Cognito-first implementation direction

## Context

The project owner created Supabase and Render accounts and asked to avoid an AWS account and paid cloud setup while making the app usable by a small group sooner. The existing application already uses PostgreSQL, a provider-neutral OIDC/JWKS verifier and an S3-compatible private-storage adapter. The current free hosting tiers have important reliability and background-processing limits.

## Decision

Use the following managed free-tier pilot stack:

- Supabase Auth for email/password accounts, email verification and session refresh.
- Supabase PostgreSQL for the existing application schema and migration chain. Enable PostGIS for spatial functionality.
- Supabase Storage as the later private document store, using its S3-compatible API only after scan/deletion workers have a reliable host.
- Render Free Web Service in Singapore for the existing Node.js API.
- Supabase shared session pooler on port 5432 for the Render API and pilot migration runner. Render is IPv4-only; the shared session pooler is IPv4-compatible and supports session-level features used by the backend.
- Flutter uses `supabase_flutter` for email/password registration, sign-in, refresh, sign-out and password recovery; session and PKCE data are stored through `flutter_secure_storage` backed by Android Keystore and iOS Keychain.
- The API validates Supabase access-token signatures through the asymmetric public JWKS endpoint, and requires `aud=authenticated` and `role=authenticated`.
- Keep the internal `app.users.id` as the stable application identity. Map provider identities by `(issuer, subject)`; do not use Supabase Auth user IDs as case ownership foreign keys.

AWS remains a future migration option. The project will not provision AWS until the owner approves a monthly spending ceiling and a migration need is demonstrated.

## Explicit pilot boundaries

- Render Free services sleep after 15 minutes without inbound traffic, have ephemeral filesystems, no SSH shell or one-off jobs, and no free background-worker or cron service. They are not production-availability infrastructure. Supabase Free can pause after 7 days of low database activity and does not include downloadable automatic database backups. Render Free has 750 instance hours per workspace per month; outbound bandwidth and build-pipeline limits apply, and overages can be billed if a payment method is attached. Keep a payment method off this pilot workspace.
- The API may support invited case and parcel workflows after deployment and two-user authorization tests.
- Keep document storage disabled until malware scanning, OCR, deletion and orphan-reconciliation workers are hosted and verified. Do not accept real land records during the first API-only pilot.
- Supabase's default Auth email sender is restricted to project-team addresses and 2 emails/hour. Configure custom SMTP before inviting external testers.
- Supabase S3 access keys bypass Storage RLS and are server-only. Never put them in Flutter or source control. Keep bucket-level object versioning disabled while using the S3 adapter; the application already stores each document version under a unique key.
- No product analytics SDK is enabled. Keep request telemetry and audit events minimal.

## Consequences

Positive:
- No AWS account or payment is required to begin the invited pilot.
- The app uses the existing PostgreSQL schema and backend API boundary.
- Supabase Auth and private storage adapters can be replaced later without changing internal case ownership IDs.
- The same Flutter codebase serves Android and iOS.

Trade-offs:
- Render Free cold starts and restarts make availability and response times inconsistent.
- Background OCR and malware scanning remain unavailable until a separate worker host is selected.
- Supabase project region is fixed at project creation; Render's Singapore region may be cross-region from the database.
- External email verification requires custom SMTP.
- Migration to Cognito later requires an account-linking or password-reset plan; it is not a simple provider URL change.

## Release gates

1. Confirm Supabase region and enable PostGIS.
2. Migrate JWT signing to an asymmetric key and verify the JWKS endpoint before enabling the API.
3. Add the exact mobile email-confirmation and password-recovery callback URL to Supabase's redirect allowlist.
4. Configure custom SMTP before external testers are invited.
5. Deploy Render with database and OIDC secrets entered through its environment settings.
6. Apply migrations to the new empty Supabase database and verify schema state.
7. Test registration, email confirmation, sign-in, refresh, sign-out, password recovery and two-user case isolation on Android and iOS.
8. Complete privacy notice, data retention, account deletion, backup/restore and support-contact gates.
9. Keep document uploads disabled until the full worker chain passes integration tests.

## Reversal

Move the API to AWS or another provider if free-tier cold starts, worker limitations, regional latency, data residency, security controls or sustained usage prevent the pilot from meeting its requirements. Preserve the internal user UUIDs and migrate PostgreSQL data and object files through a checksum-verified rehearsal. Plan identity migration separately.
