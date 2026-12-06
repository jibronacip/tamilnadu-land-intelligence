# ADR-007: Identity provider for the first release

- Status: Superseded for the invited pilot by [ADR-0013](0013-supabase-render-invited-pilot.md). Cognito remains a possible later migration option.
- Approval: Project owner approved the proposed Cognito direction on 2026-12-04
- Date: 2026-12-04
- Decision owner: Project owner

## Context

The backend has a provider-neutral OIDC bearer-token verifier and a local user identity keyed by issuer and subject. No identity provider is configured. The Flutter app is not connected to the backend.

The first release needs secure Android and iOS authentication, low early operating cost, account recovery, token revocation, and an implementation that does not tie property records to a vendor-specific user ID.

## Options

- Amazon Cognito User Pools
- Auth0
- Self-hosted Keycloak

The detailed comparison and source links are in [Identity Provider Evaluation](../../research/identity-provider-evaluation.md).

## Historical proposal

The 2026-12-04 proposal was to use Amazon Cognito User Pools in ap-south-1 (Mumbai). On 2026-12-06, the project owner selected Supabase Auth for the invited pilot to avoid AWS setup and cost. See ADR-0013 for the current pilot decision.

Use the OAuth 2.0 authorization-code grant with PKCE (S256) through the Cognito managed-login authorization endpoint. The native Flutter app is a public client. It must not contain a client secret.

The authorization request must include a fixed API resource identifier so the access token receives an API-specific audience claim. This is required because Cognito access tokens ordinarily contain client_id rather than aud, and the existing API verifier requires aud. AWS documents that resource binding is available through managed login's OAuth authorization endpoint, not through Cognito SDK authentication models.

The backend continues to validate OIDC tokens through its provider-neutral JOSE/JWKS boundary. It must additionally require Cognito's token_use claim to equal access. It must not accept ID tokens or treat client_id as a replacement for API audience.

## Consequences

Positive:
- Early usage benefits from Cognito's current 10,000 MAU free tier on Lite and Essentials.
- A Mumbai user pool is available for regional user-profile storage.
- AWS operates the identity service.
- The application keeps its own user UUID and case permissions.

Trade-offs:
- Cognito-specific hosted-login and resource-binding behaviour needs careful Flutter integration.
- Email and SMS delivery can incur separate charges.
- AWS service configuration and account operations add some cloud-provider dependence.
- A future migration still requires a tested user export, credential reset or account-linking plan.

## Production release gates

1. Demonstrate Android and iOS browser-based PKCE login on a development pool.
2. Confirm API resource audience, issuer, token_use, client ID and scopes on real access tokens.
3. Confirm that ID tokens, wrong-audience tokens and expired tokens are rejected.
4. Test signing-key rotation, refresh-token rotation, revocation, global sign-out and disabled accounts.
5. Confirm email verification and account recovery without mandatory phone-number collection.
6. Review Mumbai-region data flows and optional feature configuration.
7. Estimate email and SMS costs and set abuse limits.
8. Confirm account deletion and provider-side user deletion are coordinated with local case/document deletion.
9. Run Android and iOS integration tests on supported devices.

## Historical implementation status

- The provider-neutral backend OIDC verifier previously supported strict Cognito access-token checks. The Supabase pilot now uses the same verifier with issuer, audience, JWKS and required-role checks.
- The earlier Flutter AppAuth/Cognito client was removed and replaced by the Supabase Flutter Auth SDK.
- No Cognito pool or AWS resource was created. The project owner selected Supabase + Render for the invited pilot.

## Not in scope yet

- Creating a production Cognito user pool.
- Selecting a production domain or custom domain.
- Enabling social login.
- Requiring phone numbers or SMS MFA.
- Connecting the Flutter app to production authentication.
- Storing provider credentials in the repository.

## Reversal

Reconsider Auth0 if the Cognito Flutter flow or resource-binding integration adds unacceptable complexity, or if Auth0 startup terms and production feature pricing provide better total cost. Reconsider Keycloak if self-hosting or stronger infrastructure control becomes a hard requirement and the team has capacity to operate it.
