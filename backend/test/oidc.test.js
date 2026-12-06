import test, { before, after } from "node:test";
import assert from "node:assert/strict";
import { createServer } from "node:http";
import { once } from "node:events";
import { exportJWK, generateKeyPair, SignJWT } from "jose";
import { createOidcAuthentication } from "../src/auth/oidc.js";

let server;
let issuer;
let jwksUrl;
let privateKey;
let publicJwk;

before(async () => {
  const pair = await generateKeyPair("RS256");
  privateKey = pair.privateKey;
  publicJwk = await exportJWK(pair.publicKey);
  publicJwk.kid = "test-key-1";
  publicJwk.alg = "RS256";
  publicJwk.use = "sig";

  server = createServer((_request, response) => {
    response.writeHead(200, { "content-type": "application/json", "cache-control": "public, max-age=60" });
    response.end(JSON.stringify({ keys: [publicJwk] }));
  });
  server.listen(0, "127.0.0.1");
  await once(server, "listening");
  const address = server.address();
  issuer = `http://127.0.0.1:${address.port}/issuer`;
  jwksUrl = `http://127.0.0.1:${address.port}/jwks`;
});

after(async () => {
  if (server) await new Promise((resolve, reject) => server.close((error) => error ? reject(error) : resolve()));
});

async function token(overrides = {}) {
  const now = Math.floor(Date.now() / 1000);
  return new SignJWT({ name: "Test User", ...overrides.claims })
    .setProtectedHeader({ alg: "RS256", kid: "test-key-1" })
    .setIssuer(overrides.issuer ?? issuer)
    .setAudience(overrides.audience ?? "land-intelligence-api")
    .setSubject(overrides.subject ?? "subject-123")
    .setIssuedAt(overrides.issuedAt ?? now)
    .setExpirationTime(overrides.expiresAt ?? now + 300)
    .sign(privateKey);
}

function responseCapture() {
  return {
    statusCode: 200,
    body: null,
    status(code) { this.statusCode = code; return this; },
    json(body) { this.body = body; return this; }
  };
}

async function authenticate({ jwt, oidcOverrides = {}, query = async () => ({
  rowCount: 1,
  rows: [{ id: "user-uuid", preferred_language: "en", account_status: "active" }]
}) , jwksEndpoint = jwksUrl }) {
  const middleware = createOidcAuthentication({
    config: {
      oidc: { issuer, audience: "land-intelligence-api", jwksUrl: jwksEndpoint, maxTokenAgeSeconds: 900, ...oidcOverrides }
    },
    pool: { query }
  });
  const response = responseCapture();
  const logs = [];
  const request = {
    headers: jwt ? { authorization: `Bearer ${jwt}` } : {},
    log: { info(value) { logs.push(value); }, warn(value) { logs.push(value); }, error(value) { logs.push(value); } }
  };
  let nextCalled = false;
  await middleware(request, response, () => { nextCalled = true; });
  return { request, response, nextCalled, logs };
}

test("OIDC accepts a valid short-lived access token and resolves the local user", async () => {
  const jwt = await token();
  let sql;
  let values;
  const result = await authenticate({
    jwt,
    query: async (statement, params) => {
      sql = statement;
      values = params;
      return { rowCount: 1, rows: [{ id: "user-uuid", preferred_language: "ta", account_status: "active" }] };
    }
  });
  assert.equal(result.nextCalled, true);
  assert.equal(result.request.auth.userId, "user-uuid");
  assert.equal(result.request.auth.preferredLanguage, "ta");
  assert.match(sql, /account_status = 'active'/);
  assert.match(sql, /token_valid_after/);
  assert.equal(typeof values[3], "number");
});


test("Supabase-style role validation rejects anonymous and service-role tokens", async () => {
  const authenticated = await token({ claims: { role: "authenticated", user_metadata: { name: "Pilot User" } } });
  const accepted = await authenticate({ jwt: authenticated, oidcOverrides: { requiredRole: "authenticated" } });
  assert.equal(accepted.nextCalled, true);
  assert.match(accepted.request.auth.userId, /user-uuid/);

  const anonymous = await token({ claims: { role: "anon" } });
  const rejectedAnonymous = await authenticate({ jwt: anonymous, oidcOverrides: { requiredRole: "authenticated" } });
  assert.equal(rejectedAnonymous.response.statusCode, 401);

  const service = await token({ claims: { role: "service_role" } });
  const rejectedService = await authenticate({ jwt: service, oidcOverrides: { requiredRole: "authenticated" } });
  assert.equal(rejectedService.response.statusCode, 401);
});

test("Cognito access tokens require access token_use, expected client_id and API audience", async () => {
  const valid = await token({ claims: { token_use: "access", client_id: "mobile-client-123" } });
  const accepted = await authenticate({ jwt: valid, oidcOverrides: { expectedTokenUse: "access", clientId: "mobile-client-123" } });
  assert.equal(accepted.nextCalled, true);

  const idToken = await token({ claims: { token_use: "id", client_id: "mobile-client-123" } });
  const rejectedId = await authenticate({ jwt: idToken, oidcOverrides: { expectedTokenUse: "access", clientId: "mobile-client-123" } });
  assert.equal(rejectedId.response.statusCode, 401);

  const wrongClient = await token({ claims: { token_use: "access", client_id: "another-client" } });
  const rejectedClient = await authenticate({ jwt: wrongClient, oidcOverrides: { expectedTokenUse: "access", clientId: "mobile-client-123" } });
  assert.equal(rejectedClient.response.statusCode, 401);

  const missingTokenUse = await token({ claims: { client_id: "mobile-client-123" } });
  const rejectedMissing = await authenticate({ jwt: missingTokenUse, oidcOverrides: { expectedTokenUse: "access", clientId: "mobile-client-123" } });
  assert.equal(rejectedMissing.response.statusCode, 401);
});

test("Cognito access token checks do not replace the required API audience", async () => {
  const jwt = await token({ audience: "wrong-resource", claims: { token_use: "access", client_id: "mobile-client-123" } });
  const result = await authenticate({ jwt, oidcOverrides: { expectedTokenUse: "access", clientId: "mobile-client-123" } });
  assert.equal(result.response.statusCode, 401);
});

test("OIDC rejects a token older than the configured maximum age", async () => {
  const jwt = await token({ issuedAt: Math.floor(Date.now() / 1000) - 1800 });
  const result = await authenticate({ jwt });
  assert.equal(result.nextCalled, false);
  assert.equal(result.response.statusCode, 401);
  assert.equal(result.response.body.error.code, "UNAUTHENTICATED");
});

test("OIDC rejects expired tokens", async () => {
  const now = Math.floor(Date.now() / 1000);
  const jwt = await token({ issuedAt: now - 120, expiresAt: now - 60 });
  const result = await authenticate({ jwt });
  assert.equal(result.response.statusCode, 401);
});

test("OIDC rejects a token from an unexpected issuer or audience", async () => {
  const wrongIssuer = await token({ issuer: "http://unexpected.example" });
  const issuerResult = await authenticate({ jwt: wrongIssuer });
  assert.equal(issuerResult.response.statusCode, 401);

  const wrongAudience = await token({ audience: "another-api" });
  const audienceResult = await authenticate({ jwt: wrongAudience });
  assert.equal(audienceResult.response.statusCode, 401);
});

test("OIDC rejects a token issued before the account token-valid-after timestamp", async () => {
  const jwt = await token();
  const result = await authenticate({
    jwt,
    query: async () => ({ rowCount: 0, rows: [] })
  });
  assert.equal(result.nextCalled, false);
  assert.equal(result.response.statusCode, 403);
  assert.equal(result.response.body.error.code, "ACCOUNT_INACTIVE");
});

test("OIDC rejects suspended accounts without reactivating them", async () => {
  const jwt = await token();
  let sql;
  const result = await authenticate({
    jwt,
    query: async (statement) => {
      sql = statement;
      return { rowCount: 0, rows: [] };
    }
  });
  assert.match(sql, /WHERE app\.users\.account_status = 'active'/);
  assert.equal(result.response.statusCode, 403);
});

test("OIDC fails closed when identity persistence is unavailable", async () => {
  const jwt = await token();
  const result = await authenticate({
    jwt,
    query: async () => { throw new Error("database unavailable"); }
  });
  assert.equal(result.response.statusCode, 503);
  assert.equal(result.response.body.error.code, "IDENTITY_UNAVAILABLE");
});

test("OIDC rejects missing bearer credentials", async () => {
  const result = await authenticate({ jwt: null });
  assert.equal(result.response.statusCode, 401);
  assert.equal(result.response.body.error.code, "UNAUTHENTICATED");
});


test("OIDC reports signing-key service outages as dependency failures", async () => {
  const unavailable = createServer((_request, response) => {
    response.writeHead(503, { "content-type": "application/json" });
    response.end("{}");
  });
  unavailable.listen(0, "127.0.0.1");
  await once(unavailable, "listening");
  try {
    const address = unavailable.address();
    const jwt = await token();
    const result = await authenticate({
      jwt,
      jwksEndpoint: `http://127.0.0.1:${address.port}/jwks`
    });
    assert.equal(result.nextCalled, false);
    assert.equal(result.response.statusCode, 503, JSON.stringify(result.logs));
    assert.equal(result.response.body.error.code, "IDENTITY_PROVIDER_UNAVAILABLE");
  } finally {
    await new Promise((resolve, reject) => unavailable.close((error) => error ? reject(error) : resolve()));
  }
});
