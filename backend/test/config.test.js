import test from "node:test";
import assert from "node:assert/strict";
import { loadConfig } from "../src/config/env.js";

const base = {
  NODE_ENV: "test",
  DB_PASSWORD: "test-password"
};


test("database SSL trusts the explicitly supplied Supabase CA certificate", () => {
  const certificate = "-----BEGIN CERTIFICATE-----\\nTEST-CA\\n-----END CERTIFICATE-----\\n";
  const config = loadConfig({
    ...base,
    DB_SSL: "true",
    DB_SSL_CA_BASE64: Buffer.from(certificate).toString("base64")
  });
  assert.equal(config.database.ssl.rejectUnauthorized, true);
  assert.equal(config.database.ssl.ca, certificate);
});

test("database SSL remains certificate-verifying when no custom CA is supplied", () => {
  const config = loadConfig({ ...base, DB_SSL: "true" });
  assert.equal(config.database.ssl.rejectUnauthorized, true);
  assert.equal(config.database.ssl.ca, undefined);
});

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
    OIDC_JWKS_URL: "https://issuer.example/.well-known/jwks.json",
    OIDC_REQUIRED_ROLE: "authenticated"
  });
  assert.equal(config.oidc.audience, "land-intelligence-api");
  assert.equal(config.oidc.requiredRole, "authenticated");
  assert.equal(config.oidc.expectedTokenUse, undefined);
  assert.equal(config.oidc.clientId, undefined);
});

test("configuration enables strict Cognito access-token checks only as a pair", () => {
  const config = loadConfig({
    ...base,
    OIDC_ISSUER: "https://cognito-idp.ap-south-1.amazonaws.com/ap-south-1_example",
    OIDC_AUDIENCE: "https://api.tamilnadu-land-intelligence.example",
    OIDC_JWKS_URL: "https://cognito-idp.ap-south-1.amazonaws.com/ap-south-1_example/.well-known/jwks.json",
    OIDC_EXPECTED_TOKEN_USE: "access",
    OIDC_CLIENT_ID: "example-mobile-client"
  });
  assert.equal(config.oidc.expectedTokenUse, "access");
  assert.equal(config.oidc.clientId, "example-mobile-client");
  assert.throws(() => loadConfig({ ...base, OIDC_EXPECTED_TOKEN_USE: "access" }), /must be configured together/);
  assert.throws(() => loadConfig({ ...base, OIDC_CLIENT_ID: "example-mobile-client" }), /must be configured together/);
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


test("configuration accepts provider-neutral S3-compatible storage", () => {
  const config = loadConfig({
    ...base,
    DOCUMENT_STORAGE_PROVIDER: "s3",
    S3_ENDPOINT: "http://127.0.0.1:9000",
    S3_REGION: "us-east-1",
    S3_BUCKET: "land-records",
    S3_ACCESS_KEY_ID: "test-access",
    S3_SECRET_ACCESS_KEY: "test-secret",
    S3_FORCE_PATH_STYLE: "true",
    S3_OBJECT_VERSIONING_SUPPORTED: "false"
  });
  assert.equal(config.storage.provider, "s3");
  assert.equal(config.storage.endpoint, "http://127.0.0.1:9000");
  assert.equal(config.storage.bucket, "land-records");
  assert.equal(config.storage.forcePathStyle, true);
  assert.equal(config.storage.objectVersioningSupported, false);
});

test("configuration rejects incomplete S3 storage settings", () => {
  assert.throws(
    () => loadConfig({ ...base, DOCUMENT_STORAGE_PROVIDER: "s3" }),
    /required when S3 storage is enabled/
  );
});

test("production S3 storage requires HTTPS", () => {
  assert.throws(
    () => loadConfig({
      ...base,
      NODE_ENV: "production",
      DOCUMENT_STORAGE_PROVIDER: "s3",
      S3_ENDPOINT: "http://storage.example.com",
      S3_BUCKET: "land-records",
      S3_ACCESS_KEY_ID: "test-access",
      S3_SECRET_ACCESS_KEY: "test-secret"
    }),
    /must use HTTPS/
  );
});


test("configuration defaults to a 48-hour orphan grace period", () => {
  const config = loadConfig(base);
  assert.equal(config.storage.objectVersioningSupported, true);
  assert.equal(config.storage.orphanGraceHours, 48);
  assert.equal(config.storage.orphanScanIntervalMs, 21_600_000);
});

test("configuration rejects unsafe orphan grace periods", () => {
  assert.throws(
    () => loadConfig({ ...base, STORAGE_ORPHAN_GRACE_HOURS: "1" }),
    /STORAGE_ORPHAN_GRACE_HOURS/
  );
});


test("OIDC access token maximum age defaults to one hour", () => {
  const config = loadConfig({
    ...base,
    OIDC_ISSUER: "https://issuer.example",
    OIDC_AUDIENCE: "land-intelligence-api",
    OIDC_JWKS_URL: "https://issuer.example/.well-known/jwks.json"
  });
  assert.equal(config.oidc.maxTokenAgeSeconds, 3600);
});

test("OIDC access token maximum age is configurable within safe bounds", () => {
  const config = loadConfig({
    ...base,
    OIDC_ISSUER: "https://issuer.example",
    OIDC_AUDIENCE: "land-intelligence-api",
    OIDC_JWKS_URL: "https://issuer.example/.well-known/jwks.json",
    OIDC_MAX_TOKEN_AGE_SECONDS: "600"
  });
  assert.equal(config.oidc.maxTokenAgeSeconds, 600);
  assert.throws(
    () => loadConfig({
      ...base,
      OIDC_ISSUER: "https://issuer.example",
      OIDC_AUDIENCE: "land-intelligence-api",
      OIDC_JWKS_URL: "https://issuer.example/.well-known/jwks.json",
      OIDC_MAX_TOKEN_AGE_SECONDS: "30"
    }),
    /OIDC_MAX_TOKEN_AGE_SECONDS/
  );
});

test("production OIDC requires HTTPS issuer and JWKS URLs", () => {
  assert.throws(
    () => loadConfig({
      ...base,
      NODE_ENV: "production",
      OIDC_ISSUER: "http://issuer.example",
      OIDC_AUDIENCE: "land-intelligence-api",
      OIDC_JWKS_URL: "https://issuer.example/.well-known/jwks.json"
    }),
    /Production OIDC URLs must use HTTPS/
  );
});


test("OCR stays disabled until explicitly configured and exposes bounded defaults", () => {
  const config = loadConfig(base);
  assert.equal(config.ocr.provider, "disabled");
  assert.equal(config.ocr.pageDpi, 200);
  assert.equal(config.ocr.maxPages, 100);
  assert.equal(config.ocr.maxPagePixels, 8_000_000);
  assert.equal(config.ocr.maxTotalPixels, 100_000_000);
  assert.equal(config.ocr.cpuThreads, 4);
});

test("OCR worker accepts the pinned provider and configurable processing limits", () => {
  const config = loadConfig({
    ...base,
    DOCUMENT_OCR_PROVIDER: "paddleocr",
    OCR_PAGE_DPI: "180",
    OCR_MAX_PAGES: "25",
    OCR_MAX_TOTAL_PIXELS: "50000000",
    OCR_CPU_THREADS: "2"
  });
  assert.equal(config.ocr.provider, "paddleocr");
  assert.equal(config.ocr.pageDpi, 180);
  assert.equal(config.ocr.maxPages, 25);
  assert.equal(config.ocr.maxTotalPixels, 50_000_000);
  assert.equal(config.ocr.cpuThreads, 2);
});

test("OCR rejects a total pixel budget below the per-page budget", () => {
  assert.throws(
    () => loadConfig({
      ...base,
      OCR_MAX_PAGE_PIXELS: "8000000",
      OCR_MAX_TOTAL_PIXELS: "4000000"
    }),
    /Total OCR pixel budget must be at least the per-page budget/
  );
});

test("OCR rejects unsupported providers and excessive processing limits", () => {
  assert.throws(
    () => loadConfig({ ...base, DOCUMENT_OCR_PROVIDER: "external-cloud" }),
    /DOCUMENT_OCR_PROVIDER/
  );
  assert.throws(
    () => loadConfig({ ...base, OCR_MAX_PAGES: "101" }),
    /OCR_MAX_PAGES/
  );
});
