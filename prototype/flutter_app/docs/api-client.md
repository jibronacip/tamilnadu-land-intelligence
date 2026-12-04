# Flutter API client

The mobile API layer is a transport foundation. It does not connect workspace screens to live records yet.

## Configuration

Pass build-time values when running or building Flutter:

```bash
flutter run \
  --dart-define=API_BASE_URL=https://your-api-host/api/v1 \
  --dart-define=COGNITO_ISSUER=https://your-cognito-domain \
  --dart-define=COGNITO_CLIENT_ID=your-public-app-client-id \
  --dart-define=COGNITO_REDIRECT_URI=your-registered-callback \
  --dart-define=COGNITO_API_AUDIENCE=your-api-resource
```

For local development only, an HTTP endpoint requires the explicit flag `API_ALLOW_INSECURE_HTTP=true`. Use the Android emulator host address when the API runs on the development machine. Never put secrets in Dart defines. The Cognito app client is public and must not have a client secret.

## Request behavior

- Requests obtain a fresh access token through the secure Cognito token service.
- Missing tokens fail closed. The API client never sends an unauthenticated request.
- Requests use JSON and the `Authorization: Bearer` header.
- The configured timeout defaults to 15 seconds.
- Only GET requests retry once after a timeout, connection failure or HTTP 502/503/504 response.
- POST and DELETE requests are never retried automatically.
- Backend error envelopes become typed exceptions with status, code, message and request ID.
- Tokens, request bodies and document contents are not logged by this client.

## Current limits

- No production API URL is configured.
- Cognito remains unconfigured. No AWS resources or paid services have been created.
- The app remains in demo mode.
- Workspace repositories are not switched to live API data.
- Document upload streaming and download handling require a separate implementation and review.
- Backend integration tests against a deployed service have not run.
