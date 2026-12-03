import "dotenv/config";
import pino from "pino";
import { loadConfig } from "../config/env.js";
import { createDatabasePool } from "../db/pool.js";
import { createLocalPrivateStorage } from "../storage/local-private-storage.js";
import { createClamAvScanner } from "../scanning/clamav-scanner.js";
import { runDocumentScanWorker } from "./document-scan-worker.js";

const config = loadConfig();
if (config.scanner.provider !== "clamav") {
  throw new Error("Set DOCUMENT_SCANNER_PROVIDER=clamav before starting the document scan worker.");
}
if (config.storage.provider !== "local") {
  throw new Error("A configured private storage adapter is required. The production S3-compatible adapter is not implemented yet.");
}

const logger = pino({
  level: config.logLevel,
  redact: { paths: ["req.headers.authorization", "req.headers.cookie"], censor: "[REDACTED]" }
});
const pool = createDatabasePool(config, logger);
const storage = createLocalPrivateStorage({ root: config.storage.root });
const scanner = createClamAvScanner(config.scanner);
let stopping = false;

process.once("SIGINT", () => { stopping = true; });
process.once("SIGTERM", () => { stopping = true; });

try {
  logger.info({ scanner: config.scanner.provider }, "Document scan worker started");
  await runDocumentScanWorker({ pool, storage, scanner, logger, shouldStop: () => stopping });
} finally {
  await pool.end();
  logger.info("Document scan worker stopped");
}
