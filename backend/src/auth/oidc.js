import { createRemoteJWKSet, jwtVerify } from "jose";

export function createOidcAuthentication({ config, pool }) {
  if (!config.oidc) {
    return async (_request, response) => {
      response.status(503).json({
        error: {
          code: "AUTHENTICATION_NOT_CONFIGURED",
          message: "Authentication is not configured for this environment."
        }
      });
    };
  }

  const jwks = createRemoteJWKSet(new URL(config.oidc.jwksUrl), {
    timeoutDuration: 5_000,
    cooldownDuration: 30_000,
    cacheMaxAge: 10 * 60_000
  });

  return async (request, response, next) => {
    try {
      const authorization = request.headers.authorization ?? "";
      if (!authorization.startsWith("Bearer ") || authorization.length > 16_384) {
        response.status(401).json({ error: { code: "UNAUTHENTICATED", message: "A valid bearer token is required." } });
        return;
      }

      const token = authorization.slice(7).trim();
      let payload;
      try {
        const verified = await jwtVerify(token, jwks, {
          issuer: config.oidc.issuer,
          audience: config.oidc.audience,
          algorithms: ["RS256", "ES256"]
        });
        payload = verified.payload;
      } catch {
        response.status(401).json({ error: { code: "UNAUTHENTICATED", message: "The bearer token could not be verified." } });
        return;
      }

      if (typeof payload.sub !== "string" || payload.sub.length === 0 || typeof payload.iss !== "string") {
        response.status(401).json({ error: { code: "UNAUTHENTICATED", message: "The identity token is invalid." } });
        return;
      }

      const displayName = typeof payload.name === "string" ? payload.name.slice(0, 160) : null;
      let result;
      try {
        result = await pool.query(
          `INSERT INTO app.users (auth_issuer, auth_subject, display_name)
           VALUES ($1, $2, $3)
           ON CONFLICT (auth_issuer, auth_subject)
           DO UPDATE SET display_name = COALESCE(EXCLUDED.display_name, app.users.display_name)
           RETURNING id, preferred_language`,
          [payload.iss, payload.sub, displayName]
        );
      } catch (error) {
        request.log?.error({ err: error }, "Identity persistence failed");
        response.status(503).json({ error: { code: "IDENTITY_UNAVAILABLE", message: "Identity service is temporarily unavailable." } });
        return;
      }

      request.auth = Object.freeze({
        userId: result.rows[0].id,
        issuer: payload.iss,
        subject: payload.sub,
        preferredLanguage: result.rows[0].preferred_language
      });
      next();
    } catch (error) {
      next(error);
    }
  };
}
