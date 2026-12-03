import test from "node:test";
import assert from "node:assert/strict";
import { loadConfig } from "../src/config/env.js";

const base = {
  NODE_ENV: "test",
  DB_PASSWORD: "test-password"
};

test("configuration permits local development with OIDC disabled", () => {
  const config = loadConfig({
    ...base,
    OIDC_ISSUER: "",
    OIDC_AUDIENCE: "",
    OIDC_JWKS_URL: ""
  });
  assert.equal(config.oidc, null);
});

test("configuration rejects partial OIDC configuration", () => {
  assert.throws(
    () => loadConfig({ ...base, OIDC_ISSUER: "https://issuer.example" }),
    /must be configured together/
  );
});

test("configuration accepts complete OIDC settings", () => {
  const config = loadConfig({
    ...base,
    OIDC_ISSUER: "https://issuer.example",
    OIDC_AUDIENCE: "land-intelligence-api",
    OIDC_JWKS_URL: "https://issuer.example/.well-known/jwks.json"
  });
  assert.equal(config.oidc.audience, "land-intelligence-api");
});

test("configuration rejects local filesystem storage in production", () => {
  assert.throws(
    () => loadConfig({ ...base, NODE_ENV: "production", DOCUMENT_STORAGE_PROVIDER: "local" }),
    /not permitted in production/
  );
});

test("configuration exposes the private local storage root in development", () => {
  const config = loadConfig({ ...base, DOCUMENT_STORAGE_PROVIDER: "local", DOCUMENT_STORAGE_ROOT: "/tmp/tli-private" });
  assert.equal(config.storage.provider, "local");
  assert.equal(config.storage.root, "/tmp/tli-private");
});

test("configuration keeps malware scanning disabled until a scanner is configured", () => {
  const config = loadConfig(base);
  assert.equal(config.scanner.provider, "disabled");
  assert.equal(config.scanner.port, 3310);
});

test("configuration accepts an explicit ClamAV endpoint", () => {
  const config = loadConfig({
    ...base,
    DOCUMENT_SCANNER_PROVIDER: "clamav",
    CLAMAV_HOST: "127.0.0.1",
    CLAMAV_PORT: "3311"
  });
  assert.equal(config.scanner.provider, "clamav");
  assert.equal(config.scanner.port, 3311);
});
