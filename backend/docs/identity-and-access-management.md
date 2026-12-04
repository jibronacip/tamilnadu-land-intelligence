# Identity and access management

## Current implementation

The API uses provider-neutral OpenID Connect (OIDC) bearer access-token validation. No identity provider has been selected or connected. Keep the OIDC settings empty until a provider test tenant is configured.

The API validates:
- Exact configured issuer and audience.
- For Cognito, optional strict checks require token_use=access and the exact configured client_id. Set OIDC_EXPECTED_TOKEN_USE=access and OIDC_CLIENT_ID together. These checks supplement, and never replace, the API audience.
- A signed JWT using RS256 or ES256 only.
- Required subject, issuer, audience, issued-at and expiry claims.
- Expiry and not-before time claims through JOSE verification.
- A maximum token age of 15 minutes by default, configurable from 60 to 3,600 seconds.
- Remote signing keys from the configured JWKS endpoint, with bounded fetch timeout and key caching.

Production requires HTTPS for both issuer and JWKS URLs. The API does not accept unsigned tokens, arbitrary algorithms, opaque tokens, ID tokens, or tokens issued by an unconfigured issuer. With Cognito checks enabled, it also rejects ID tokens by token_use and access tokens for a different app client. Cognito client_id is not treated as the API audience. The access token must carry the configured API audience through resource binding.

The identity key is the exact issuer and subject pair. Email addresses and display names are not identity keys. The API does not use email-based account linking.

## Account lifecycle

Migration 0009 adds:
- account_status: active, suspended or deletion_pending.
- token_valid_after: rejects access tokens whose iat predates this timestamp.
- last_authenticated_at: updated no more than once every five minutes.
- account_status_changed_at: lifecycle-change timestamp.

An OIDC login never reactivates a suspended or deletion-pending account. An account must already be active for the identity upsert to return a local principal. A suspended account receives HTTP 403. Missing, invalid, expired, wrong-issuer and wrong-audience tokens receive HTTP 401. Identity database failures fail closed with HTTP 503.

### Suspend an account

Use a controlled database operator session. Bind the target user's UUID and a short reason code. Do not use an email address as the account selector.

~~~sql
BEGIN;

UPDATE app.users
SET account_status = 'suspended',
    token_valid_after = now(),
    account_status_changed_at = now()
WHERE id = $1
RETURNING id, account_status, token_valid_after;

INSERT INTO app.audit_events
    (actor_user_id, action_code, target_type, target_id, safe_metadata)
VALUES
    (NULL, 'account.suspended', 'user', $1,
     jsonb_build_object('reason_code', $2));

COMMIT;
~~~

Setting token_valid_after invalidates previously issued access tokens. The account status check blocks further requests even if a token remains cryptographically valid.

### Reactivate an account

Only an authorised operator following the account-recovery procedure should reactivate an account. Confirm the user's identity through the selected provider's recovery process first. Bind the target UUID and a reason code.

~~~sql
BEGIN;

UPDATE app.users
SET account_status = 'active',
    token_valid_after = now(),
    account_status_changed_at = now()
WHERE id = $1
RETURNING id, account_status, token_valid_after;

INSERT INTO app.audit_events
    (actor_user_id, action_code, target_type, target_id, safe_metadata)
VALUES
    (NULL, 'account.reactivated', 'user', $1,
     jsonb_build_object('reason_code', $2));

COMMIT;
~~~

The user must obtain a fresh access token after reactivation. Do not reset token_valid_after to NULL.

## Provider onboarding checklist

Before setting production OIDC values:
1. Select a provider and create separate development, staging and production applications.
2. Configure the API as a resource server with a dedicated audience. For Cognito managed login, request the API resource on the authorization endpoint during Authorization Code + PKCE so the access token contains the API audience. Exchange the authorization code separately with the PKCE verifier. Do not forward the resource parameter to the token endpoint. Do not accept client_id in place of aud.
3. Configure Authorization Code Flow with PKCE for native Android and iOS clients. Use system browser authentication and the provider's supported redirect pattern.
4. Use the provider's discovery document to verify the exact issuer and JWKS URI. Copy the exact issuer string, including trailing-slash semantics.
5. Configure the provider to issue short-lived API access tokens. Do not send ID tokens to the API.
6. For Cognito, set OIDC_EXPECTED_TOKEN_USE=access and OIDC_CLIENT_ID to the exact app client ID. Test ID-token rejection, wrong client_id, missing/wrong API aud, signing-key rotation, unknown kid, disabled user, expired token, wrong issuer and provider outage.
7. Store provider client secrets only in a managed secret store. A native public client must not contain a client secret.
8. Configure logout and refresh-token rotation/reuse detection at the provider. API access tokens remain short-lived and are additionally bounded by the API token-age check.
9. Record the provider's account recovery, support escalation, data residency and incident-response procedures.
10. Keep test tenant keys and credentials out of Git.

## Mobile client requirements

- Use Authorization Code Flow with PKCE.
- Open the system browser, not an embedded web view.
- Store refresh tokens only in platform-protected storage, using Android Keystore-backed storage or iOS Keychain.
- Never store client secrets in the application bundle.
- Never log access tokens, refresh tokens, authorization codes or callback URLs containing credentials.
- Handle 401 by clearing the invalid access token and attempting a controlled reauthentication.
- Handle 403 as an account or permission restriction, not as an instruction to retry authentication indefinitely.
- Do not persist access tokens in ordinary preferences or local databases.

## Operational controls and limitations

- No Cognito user pool or provider tenant is connected yet.
- The Flutter client contains an unconfigured managed-login PKCE foundation. Registration, password-reset and MFA screens remain provider-hosted and are not yet integrated into the app UI.
- Account suspension and reactivation are currently controlled operator procedures, not public API endpoints.
- deletion_pending is reserved for a future account deletion workflow. It is not a completed personal-data deletion process.
- The API validates access tokens. It does not implement the mobile OIDC authorization-code exchange or refresh-token storage.
- User-level token invalidation applies when the API receives a token. Provider-side refresh-token revocation must also be performed during account compromise or recovery.
- A provider outage must be treated as an authentication dependency incident, not as an invalid-user event.

Never collect Aadhaar or PAN merely to create an account. Use the minimum profile claims needed for the service.
