import { createRemoteJWKSet, jwtVerify } from "jose";

function sendAuthError(response, status, code, message) {
  response.status(status).json({ error: { code, message } });
}

export function createOidcAuthentication({ config, pool }) {
  if (!config.oidc) {
    return async (_request, response) => {
      sendAuthError(response, 503, "AUTHENTICATION_NOT_CONFIGURED", "Authentication is not configured for this environment.");
    };
  }

  const jwks = createRemoteJWKSet(new URL(config.oidc.jwksUrl), {
    timeoutDuration: 5_000,
    cooldownDuration: 30_000,
    cacheMaxAge: 10 * 60_000
  });

  return async (request, response, next) => {
    const authorization = request.headers.authorization ?? "";
    if (!authorization.startsWith("Bearer ") || authorization.length > 16_384) {
      sendAuthError(response, 401, "UNAUTHENTICATED", "A valid bearer access token is required.");
      return;
    }

    const token = authorization.slice(7).trim();
    let payload;
    try {
      const verified = await jwtVerify(token, jwks, {
        issuer: config.oidc.issuer,
        audience: config.oidc.audience,
        algorithms: ["RS256", "ES256"],
        requiredClaims: ["iss", "sub", "aud", "exp", "iat"],
        maxTokenAge: config.oidc.maxTokenAgeSeconds ?? 900,
        clockTolerance: 5
      });
      payload = verified.payload;
    } catch (error) {
      const providerUnavailable = (
        typeof error.code === "string"
        && error.code.startsWith("ERR_JWKS_")
        && error.code !== "ERR_JWKS_NO_MATCHING_KEY"
        || error.code === "ERR_JOSE_GENERIC"
      ) || error instanceof TypeError;
      if (providerUnavailable) {
        request.log?.warn({ authFailure: error.code ?? "JWKS_UNAVAILABLE" }, "OIDC signing-key service is unavailable");
        sendAuthError(response, 503, "IDENTITY_PROVIDER_UNAVAILABLE", "The identity provider is temporarily unavailable.");
        return;
      }
      request.log?.info({ authFailure: error.code ?? "TOKEN_REJECTED" }, "Bearer access token rejected");
      sendAuthError(response, 401, "UNAUTHENTICATED", "The bearer access token is invalid or expired.");
      return;
    }

    if (
      (config.oidc.expectedTokenUse && payload.token_use !== config.oidc.expectedTokenUse) ||
      (config.oidc.clientId && payload.client_id !== config.oidc.clientId) ||
      (config.oidc.requiredRole && payload.role !== config.oidc.requiredRole) ||
      typeof payload.sub !== "string" ||
      payload.sub.length === 0 ||
      payload.sub.length > 255 ||
      typeof payload.iss !== "string" ||
      typeof payload.iat !== "number" ||
      !Number.isFinite(payload.iat)
    ) {
      sendAuthError(response, 401, "UNAUTHENTICATED", "The bearer access token claims are invalid.");
      return;
    }

    const metadataName = payload.user_metadata?.name ?? payload.user_metadata?.full_name;
    const displayName = typeof payload.name === "string"
      ? payload.name.slice(0, 160)
      : typeof metadataName === "string" ? metadataName.slice(0, 160) : null;
    let result;
    try {
      result = await pool.query(
        `INSERT INTO app.users
           (auth_issuer, auth_subject, display_name, last_authenticated_at)
         VALUES ($1, $2, $3, now())
         ON CONFLICT (auth_issuer, auth_subject)
         DO UPDATE SET
           display_name = COALESCE(EXCLUDED.display_name, app.users.display_name),
           last_authenticated_at = CASE
             WHEN app.users.last_authenticated_at IS NULL
               OR app.users.last_authenticated_at < now() - interval '5 minutes'
             THEN now()
             ELSE app.users.last_authenticated_at
           END
         WHERE app.users.account_status = 'active'
           AND (
             app.users.token_valid_after IS NULL
             OR app.users.token_valid_after <= to_timestamp($4)
           )
         RETURNING id, preferred_language, account_status`,
        [payload.iss, payload.sub, displayName, payload.iat]
      );
    } catch (error) {
      request.log?.error({ err: error }, "Identity persistence failed");
      sendAuthError(response, 503, "IDENTITY_UNAVAILABLE", "Identity service is temporarily unavailable.");
      return;
    }

    if (!result.rowCount) {
      request.log?.warn({ authFailure: "ACCOUNT_INACTIVE" }, "Authentication rejected for inactive account");
      sendAuthError(response, 403, "ACCOUNT_INACTIVE", "This account is suspended or no longer permitted to access the service.");
      return;
    }

    request.auth = Object.freeze({
      userId: result.rows[0].id,
      issuer: payload.iss,
      subject: payload.sub,
      preferredLanguage: result.rows[0].preferred_language
    });
    next();
  };
}
