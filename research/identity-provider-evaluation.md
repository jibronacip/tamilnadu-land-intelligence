> Decision update (2026-12-06): Supabase Auth is selected for the controlled invited pilot under [ADR-0013](../architecture/decisions/0013-supabase-render-invited-pilot.md). This comparison remains useful for a later provider migration or scale review; Cognito is no longer the immediate implementation target.

# Identity provider evaluation

Status: Recommendation for review. No provider has been selected, provisioned or connected.

Evaluation date: 4 December 2026.

## Decision summary

Historical recommendation (superseded for the invited pilot): Amazon Cognito User Pools in ap-south-1 (Mumbai), subject to a short proof of concept and confirmation of AWS deployment architecture.

Keep the API's provider-neutral OIDC boundary. Do not add AWS SDK dependencies to API request authentication. Do not use Cognito-specific user identifiers as the application's primary user ID. Continue mapping the immutable issuer + subject pair to the local app.users UUID.

This historical recommendation was not a production provider selection and is superseded for the invited pilot. No Cognito pool, domain, app client, email/SMS configuration or AWS account has been provisioned.

## Comparison

| Area | Amazon Cognito | Auth0 | Keycloak |
|---|---|---|---|
| Operating model | Managed AWS service | Managed identity SaaS | Self-hosted or managed by a third party |
| Early pricing | 10,000 MAUs/month free on Lite or Essentials; SMS/email and some features are billed separately | Free plan currently advertises up to 25,000 external active users, with feature and usage limits; Essentials currently starts at USD 35/month for up to 500 MAUs | No licence fee for the open-source server; infrastructure, operations and support are paid by the project |
| India location | Mumbai user-pool region is available | Confirm tenant/data-residency options and contract terms for the required region | Deploy in the chosen AWS region or another hosting location |
| Flutter | AWS Amplify Flutter Auth documentation and Cognito OAuth support exist | Official auth0_flutter package and native quickstarts exist | Use a standards-based OIDC client; the team owns integration and login UX |
| Native security | Authorization Code + PKCE supported | Authorization Code + PKCE supported | OIDC Authorization Code + PKCE supported |
| MFA and passkeys | Essentials supports passkeys and additional passwordless capabilities; Plus adds threat detection features | Passkeys included in current plan comparison; stronger MFA and attack protection vary by plan | Supports passkeys, TOTP and recovery codes; operations and policy configuration remain yours |
| Availability and operations | AWS operates the service; published SLA depends on tier | Vendor-managed; paid tiers provide additional support and SLA options | Team must design TLS, database, backups, monitoring, upgrades, HA and incident response |
| Portability | OIDC reduces protocol lock-in, but user migration and Cognito-specific features need planning | OIDC reduces protocol lock-in; export and migration still need testing | High infrastructure control, but custom extensions and configuration can create operational lock-in |
| Fit for this project | Strong first-release candidate if AWS is the hosting direction | Strong alternative if managed identity simplicity is worth its pricing | Better if self-hosting/data control is a firm requirement and operations capacity exists |

Pricing and feature pages change. Recheck them before provisioning and before launch.

## Important Cognito integration constraint

Cognito access tokens do not normally contain an `aud` claim. They contain `client_id`. The API currently requires an audience claim.

Cognito can add an API-specific `aud` when the client requests resource binding using the `resource` parameter at the managed-login OAuth authorization endpoint. AWS documents that resource binding is not currently available in Cognito SDK authentication models.

Therefore, if Cognito is selected:
1. Use the managed-login OAuth authorization-code flow with PKCE from the native app, opened in the system browser.
2. Include a fixed API resource identifier in the authorization request.
3. Exchange the code at the token endpoint using the PKCE verifier.
4. Confirm the access token contains the expected API `aud`, `token_use=access`, exact issuer, app client ID and scopes.
5. Configure the API to reject ID tokens. Never send an ID token as a bearer API credential.
6. Keep the app client public. Do not embed a client secret in Flutter.
7. Test refresh-token rotation and ensure refreshed tokens retain the resource audience.

Do not switch the backend to accept `client_id` as a substitute for API audience. That would weaken the API's intended-recipient check.

## Why Cognito was considered in the earlier evaluation

- The 10,000 MAU free tier on Lite and Essentials is attractive for an early citizen product.
- A Mumbai user pool is available. Cognito user-pool profile data is stored in the region where the pool is created, subject to optional feature data flows.
- AWS provides a managed service and a documented Flutter integration path.
- The existing API already has a provider-neutral OIDC verifier, so Cognito can be integrated without making the whole backend AWS-specific.
- The project can preserve its own UUID and authorization model independently of the identity provider.

## Why not Auth0 first

Auth0 has a polished developer experience and a dedicated Flutter SDK. Its current free tier is generous in active-user count, but production features, MFA levels, tenant environments, support and role management vary by paid tier. Re-evaluate Auth0 if Cognito's OAuth resource-binding path or Flutter integration proves too awkward.

## Why not self-host Keycloak first

Keycloak is capable and avoids a per-user SaaS licence. It is still a production service the team must operate. The official production guide calls for TLS, suitable database configuration, proxy and hostname configuration, request limits, health checks and clustering for high availability. This shifts identity operations onto the product team before the product has proven demand.

## Proof-of-concept acceptance checklist

If Cognito is reconsidered for a later migration, demonstrate all of the following in a disposable development pool in Mumbai:

- Native Android and iOS sign-in through the system browser with Authorization Code + PKCE (S256).
- No client secret embedded in the application.
- API access token contains expected issuer, API audience, subject, issued-at, expiry, `token_use=access`, client ID and required scopes.
- ID token is rejected by the API.
- Missing or wrong resource audience is rejected.
- Wrong issuer, expired token, future `nbf`, unknown signing key and invalid signature are rejected.
- JWKS rotation works without restarting the API.
- Refresh-token rotation and reuse detection are tested.
- Logout, global sign-out and account disablement behaviour are documented and tested.
- Account suspension and local `token_valid_after` invalidation continue to work.
- Email verification and account recovery work without requiring a phone number.
- SMS is not mandatory for ordinary registration. If SMS is introduced, estimate India delivery cost and abuse controls separately.
- Account deletion is coordinated with the existing asynchronous case/document deletion lifecycle.
- User-pool region and all enabled optional features have been reviewed for data flows and retention.

## Backend changes that would be required if Cognito is selected in a future migration

- Add explicit OIDC provider configuration for Cognito's exact issuer and JWKS URI.
- Add a configurable required token-use claim, set to `access` for Cognito.
- Retain mandatory API audience validation using the resource-bound access token.
- Validate Cognito app client ID and scopes where required, without treating them as substitutes for audience.
- Preserve issuer + subject as the external identity key.
- Add tests for ID-token rejection and access-token acceptance.
- Add provider revocation/global sign-out operational procedures.
- Do not introduce an AWS dependency into the request-time JWT verification path unless a specific security requirement demands it.

## Sources

- Auth0 pricing: https://auth0.com/pricing
- Auth0 Flutter package: https://pub.dev/packages/auth0_flutter
- AWS Cognito pricing: https://aws.amazon.com/cognito/pricing/
- Cognito regional data considerations: https://docs.aws.amazon.com/cognito/latest/developerguide/security-cognito-regional-data-considerations.html
- Cognito access token claims: https://docs.aws.amazon.com/cognito/latest/developerguide/amazon-cognito-user-pools-using-the-access-token.html
- Cognito JWT verification: https://docs.aws.amazon.com/cognito/latest/developerguide/amazon-cognito-user-pools-using-tokens-verifying-a-jwt.html
- Cognito resource binding: https://docs.aws.amazon.com/cognito/latest/developerguide/cognito-user-pools-define-resource-servers.html
- Cognito PKCE: https://docs.aws.amazon.com/cognito/latest/developerguide/using-pkce-in-authorization-code.html
- Cognito Flutter Auth: https://docs.amplify.aws/flutter/frontend/auth/
- Keycloak production guide: https://www.keycloak.org/server/configuration-production
- Keycloak server administration guide: https://www.keycloak.org/docs/latest/server_admin/

