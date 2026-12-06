import { z } from "zod";

const envSchema = z.object({
  NODE_ENV: z.enum(["development", "test", "production"]).default("development"),
  PORT: z.coerce.number().int().min(1).max(65535).default(4000),
  LOG_LEVEL: z.enum(["fatal", "error", "warn", "info", "debug", "trace", "silent"]).default("info"),
  DB_HOST: z.string().min(1).default("127.0.0.1"),
  DB_PORT: z.coerce.number().int().min(1).max(65535).default(5432),
  DB_NAME: z.string().min(1).default("land_intelligence"),
  DB_USER: z.string().min(1).default("landintel"),
  DB_PASSWORD: z.string().min(1),
  DB_SSL: z.enum(["true", "false"]).default("false"),
  DB_SSL_CA_BASE64: z.preprocess((value) => value === "" ? undefined : value, z.string().min(1).optional()),
  CORS_ORIGINS: z.string().default("http://localhost:3000"),
  DOCUMENT_STORAGE_PROVIDER: z.enum(["disabled", "local", "s3"]).default("disabled"),
  DOCUMENT_STORAGE_ROOT: z.string().min(1).default("./.private-storage"),
  S3_ENDPOINT: z.preprocess((value) => value === "" ? undefined : value, z.string().url().optional()),
  S3_REGION: z.string().min(1).default("us-east-1"),
  S3_BUCKET: z.preprocess((value) => value === "" ? undefined : value, z.string().min(3).optional()),
  S3_ACCESS_KEY_ID: z.preprocess((value) => value === "" ? undefined : value, z.string().min(1).optional()),
  S3_SECRET_ACCESS_KEY: z.preprocess((value) => value === "" ? undefined : value, z.string().min(1).optional()),
  S3_FORCE_PATH_STYLE: z.enum(["true", "false"]).default("false"),
  S3_OBJECT_VERSIONING_SUPPORTED: z.enum(["true", "false"]).default("true"),
  STORAGE_ORPHAN_GRACE_HOURS: z.coerce.number().int().min(24).max(720).default(48),
  STORAGE_ORPHAN_SCAN_INTERVAL_MS: z.coerce.number().int().min(60_000).max(86_400_000).default(21_600_000),
  DOCUMENT_SCANNER_PROVIDER: z.enum(["disabled", "clamav"]).default("disabled"),
  CLAMAV_HOST: z.string().min(1).default("127.0.0.1"),
  CLAMAV_PORT: z.coerce.number().int().min(1).max(65535).default(3310),
  DOCUMENT_OCR_PROVIDER: z.enum(["disabled", "paddleocr"]).default("disabled"),
  OCR_PYTHON_EXECUTABLE: z.string().min(1).default("python3"),
  OCR_WORKER_SCRIPT: z.string().min(1).default("./ocr_worker/process_document.py"),
  OCR_MODEL_CACHE_DIR: z.string().min(1).default("./.ocr-model-cache"),
  OCR_TIMEOUT_MS: z.coerce.number().int().min(30_000).max(1_800_000).default(900_000),
  OCR_PAGE_DPI: z.coerce.number().int().min(72).max(300).default(200),
  OCR_MAX_PAGES: z.coerce.number().int().min(1).max(100).default(100),
  OCR_MAX_SIDE: z.coerce.number().int().min(512).max(4096).default(4096),
  OCR_MAX_PAGE_PIXELS: z.coerce.number().int().min(1_000_000).max(8_000_000).default(8_000_000),
  OCR_MAX_TOTAL_PIXELS: z.coerce.number().int().min(8_000_000).max(100_000_000).default(100_000_000),
  OCR_CPU_THREADS: z.coerce.number().int().min(1).max(16).default(4),
  OIDC_ISSUER: z.preprocess((value) => value === "" ? undefined : value, z.string().url().optional()),
  OIDC_AUDIENCE: z.preprocess((value) => value === "" ? undefined : value, z.string().min(1).optional()),
  OIDC_JWKS_URL: z.preprocess((value) => value === "" ? undefined : value, z.string().url().optional()),
  OIDC_MAX_TOKEN_AGE_SECONDS: z.coerce.number().int().min(60).max(3600).default(3600),
  OIDC_EXPECTED_TOKEN_USE: z.preprocess((value) => value === "" ? undefined : value, z.enum(["access"]).optional()),
  OIDC_CLIENT_ID: z.preprocess((value) => value === "" ? undefined : value, z.string().min(1).optional()),
  OIDC_REQUIRED_ROLE: z.preprocess((value) => value === "" ? undefined : value, z.string().min(1).max(64).optional())
}).superRefine((value, context) => {
  if (value.OCR_MAX_TOTAL_PIXELS < value.OCR_MAX_PAGE_PIXELS) {
    context.addIssue({ code: "custom", path: ["OCR_MAX_TOTAL_PIXELS"], message: "Total OCR pixel budget must be at least the per-page budget." });
  }
  const configured = [value.OIDC_ISSUER, value.OIDC_AUDIENCE, value.OIDC_JWKS_URL]
    .filter((item) => item !== undefined && item.length > 0).length;
  if (value.NODE_ENV === "production" && value.DOCUMENT_STORAGE_PROVIDER === "local") {
    context.addIssue({ code: "custom", path: ["DOCUMENT_STORAGE_PROVIDER"], message: "Local filesystem storage is not permitted in production." });
  }
  if (value.DOCUMENT_STORAGE_PROVIDER === "s3") {
    for (const key of ["S3_ENDPOINT", "S3_BUCKET", "S3_ACCESS_KEY_ID", "S3_SECRET_ACCESS_KEY"]) {
      if (!value[key]) context.addIssue({ code: "custom", path: [key], message: "This setting is required when S3 storage is enabled." });
    }
    if (value.NODE_ENV === "production" && value.S3_ENDPOINT && new URL(value.S3_ENDPOINT).protocol !== "https:") {
      context.addIssue({ code: "custom", path: ["S3_ENDPOINT"], message: "Production object storage endpoints must use HTTPS." });
    }
  }
  if (value.NODE_ENV === "production" && configured === 3) {
    for (const key of ["OIDC_ISSUER", "OIDC_JWKS_URL"]) {
      if (new URL(value[key]).protocol !== "https:") {
        context.addIssue({ code: "custom", path: [key], message: "Production OIDC URLs must use HTTPS." });
      }
    }
  }
  if (Boolean(value.OIDC_EXPECTED_TOKEN_USE) !== Boolean(value.OIDC_CLIENT_ID)) {
    context.addIssue({ code: "custom", message: "OIDC_EXPECTED_TOKEN_USE and OIDC_CLIENT_ID must be configured together." });
  }
  if (value.OIDC_EXPECTED_TOKEN_USE && configured !== 3) {
    context.addIssue({ code: "custom", message: "Cognito token checks require complete OIDC configuration." });
  }
  if (configured !== 0 && configured !== 3) {
    context.addIssue({
      code: "custom",
      message: "OIDC_ISSUER, OIDC_AUDIENCE and OIDC_JWKS_URL must be configured together."
    });
  }
});

export function loadConfig(source = process.env) {
  const parsed = envSchema.safeParse(source);

  if (!parsed.success) {
    const details = parsed.error.issues
      .map((issue) => `${issue.path.join(".")}: ${issue.message}`)
      .join("; ");
    throw new Error(`Invalid environment configuration: ${details}`);
  }

  const value = parsed.data;
  return Object.freeze({
    environment: value.NODE_ENV,
    port: value.PORT,
    logLevel: value.LOG_LEVEL,
    database: Object.freeze({
      host: value.DB_HOST,
      port: value.DB_PORT,
      database: value.DB_NAME,
      user: value.DB_USER,
      password: value.DB_PASSWORD,
      ssl: value.DB_SSL === "true"
        ? {
            rejectUnauthorized: true,
            ...(value.DB_SSL_CA_BASE64
              ? { ca: Buffer.from(value.DB_SSL_CA_BASE64, "base64").toString("utf8") }
              : {})
          }
        : false
    }),
    oidc: value.OIDC_ISSUER && value.OIDC_AUDIENCE && value.OIDC_JWKS_URL
      ? Object.freeze({
          issuer: value.OIDC_ISSUER,
          audience: value.OIDC_AUDIENCE,
          jwksUrl: value.OIDC_JWKS_URL,
          maxTokenAgeSeconds: value.OIDC_MAX_TOKEN_AGE_SECONDS,
          expectedTokenUse: value.OIDC_EXPECTED_TOKEN_USE,
          clientId: value.OIDC_CLIENT_ID,
          requiredRole: value.OIDC_REQUIRED_ROLE
        })
      : null,
    storage: Object.freeze({
      provider: value.DOCUMENT_STORAGE_PROVIDER,
      root: value.DOCUMENT_STORAGE_ROOT,
      endpoint: value.S3_ENDPOINT,
      region: value.S3_REGION,
      bucket: value.S3_BUCKET,
      accessKeyId: value.S3_ACCESS_KEY_ID,
      secretAccessKey: value.S3_SECRET_ACCESS_KEY,
      forcePathStyle: value.S3_FORCE_PATH_STYLE === "true",
      objectVersioningSupported: value.S3_OBJECT_VERSIONING_SUPPORTED === "true",
      orphanGraceHours: value.STORAGE_ORPHAN_GRACE_HOURS,
      orphanScanIntervalMs: value.STORAGE_ORPHAN_SCAN_INTERVAL_MS
    }),
    scanner: Object.freeze({ provider: value.DOCUMENT_SCANNER_PROVIDER, host: value.CLAMAV_HOST, port: value.CLAMAV_PORT }),
    ocr: Object.freeze({
      provider: value.DOCUMENT_OCR_PROVIDER,
      pythonExecutable: value.OCR_PYTHON_EXECUTABLE,
      scriptPath: value.OCR_WORKER_SCRIPT,
      modelCacheDir: value.OCR_MODEL_CACHE_DIR,
      timeoutMs: value.OCR_TIMEOUT_MS,
      pageDpi: value.OCR_PAGE_DPI,
      maxPages: value.OCR_MAX_PAGES,
      maxSide: value.OCR_MAX_SIDE,
      maxPagePixels: value.OCR_MAX_PAGE_PIXELS,
      maxTotalPixels: value.OCR_MAX_TOTAL_PIXELS,
      cpuThreads: value.OCR_CPU_THREADS
    }),
    corsOrigins: Object.freeze(
      value.CORS_ORIGINS.split(",").map((origin) => origin.trim()).filter(Boolean)
    )
  });
}