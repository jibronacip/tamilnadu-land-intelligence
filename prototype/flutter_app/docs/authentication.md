# Mobile authentication foundation

The mobile client uses Cognito managed login through the system browser and OAuth 2.0 Authorization Code Flow with PKCE. The integration uses flutter_appauth and flutter_secure_storage. No Cognito tenant, client ID, domain, or callback URL is committed.

## Configuration

Pass these compile-time values through the build environment after a development user pool has been created:

- COGNITO_ISSUER: exact user-pool issuer, for example https://cognito-idp.ap-south-1.amazonaws.com/ap-south-1_example
- COGNITO_CLIENT_ID: public native app client ID. Do not create a client secret for a native app.
- COGNITO_REDIRECT_URI: registered app callback URI.
- COGNITO_API_AUDIENCE: exact API resource-server identifier configured in Cognito.
- COGNITO_MANAGED_LOGIN_DOMAIN: managed-login domain, reserved for sign-out and provider-specific endpoints.

The login request sends the API audience as the OAuth resource parameter to the authorization endpoint only. The app then exchanges the authorization code separately with its PKCE verifier and nonce. This avoids forwarding the resource parameter to the token endpoint. Cognito issues a refresh token for the authorization-code grant; it does not use the OIDC offline_access scope to control refresh-token issuance, so the client does not request that scope. Cognito resource binding is supported by managed-login authorization requests. The API continues to validate the resulting aud claim and the Cognito token_use and client_id claims.

## Native callback registration

The checked-in Android runner sets minSdk to 23 and disables app backup with `android:allowBackup="false"`, preventing secure-storage preferences from being copied through Android backup and device transfer. The main manifest blocks cleartext traffic. The debug manifest permits it only for debug builds, and the API client still requires the explicit `API_ALLOW_INSECURE_HTTP` development flag before accepting an HTTP API URL. Keep these boundaries when updating the native runner.

Choose a reverse-domain custom URI scheme owned by the application. Register the exact URI as an allowed callback URL in the Cognito app client.

- Android: `android/app/build.gradle.kts` sets `manifestPlaceholders["appAuthRedirectScheme"]` to the callback scheme without `://` or its path.
- iOS: `ios/Runner/Info.plist` registers the same scheme in `CFBundleURLTypes`.
- Set `COGNITO_REDIRECT_URI` to the full callback URI and register that exact URI in the Cognito app client. The Android Gradle placeholder and iOS URL scheme must match its scheme.
- The application-owned Android application ID, iOS bundle ID and OAuth redirect scheme are `com.jibronacip.tamilnadulandintelligence`. Register this exact redirect scheme with the Cognito app client before live sign-in testing.
- Keep the browser-based flow. Do not embed the login page in a WebView.

The native runner folders and development callback-scheme registration are checked in. Before Cognito login testing, replace the placeholder in Android Gradle `manifestPlaceholders` and iOS `CFBundleURLSchemes`, then register the exact full redirect URI in the Cognito app client. Do not add a client secret.

## Session handling

Access and refresh tokens are stored in platform secure storage. The ID token is discarded because the API does not accept it and the app has no current need for its profile claims. The client requests only the `openid` scope and does not request profile or email claims for API use. The app does not place credentials in SharedPreferences, logs, local databases or source control. The service checks token expiry before returning an access token, refreshes near-expiry sessions, and coalesces concurrent refresh attempts. The current service provides local sign-out by deleting stored tokens. Provider-side logout and refresh-token revocation still require a configured Cognito domain and are not represented as complete in this foundation.

The API must receive the access token, never the ID token. Refresh-token rotation and provider-side revocation behaviour must be tested against a development pool before release.

## Verification boundary

This is an unconfigured client integration. Automated Flutter tests and Android/iOS builds must pass before claiming platform compatibility. A real Cognito proof of concept must verify PKCE, callback handling, resource-bound aud, refresh, logout, and both platform behaviours. No AWS resources or charges are created by this code.
