import "dotenv/config";
import pino from "pino";
import { loadConfig } from "../config/env.js";
import { createDatabasePool } from "../db/pool.js";
import { createPrivateStorage } from "../storage/create-private-storage.js";
import { createClamAvScanner } from "../scanning/clamav-scanner.js";
import { runDocumentScanWorker } from "./document-scan-worker.js";

const config = loadConfig();
if (config.scanner.provider !== "clamav") {
  throw new Error("Set DOCUMENT_SCANNER_PROVIDER=clamav before starting the document scan worker.");
}
if (config.storage.provider === "disabled") {
  throw new Error("Configure private document storage before starting the scan worker.");
}

const logger = pino({
  level: config.logLevel,
  redact: { paths: ["req.headers.authorization", "req.headers.cookie"], censor: "[REDACTED]" }
});
const pool = createDatabasePool(config, logger);
const storage = createPrivateStorage(config);
const scanner = createClamAvScanner(config.scanner);
let stopping = false;

process.once("SIGINT", () => { stopping = true; });
process.once("SIGTERM", () => { stopping = true; });

try {
  logger.info({ scanner: config.scanner.provider, storage: config.storage.provider }, "Document scan worker started");
  await runDocumentScanWorker({ pool, storage, scanner, logger, shouldStop: () => stopping });
} finally {
  await pool.end();
  if (storage?.client) await storage.client.destroy();
  logger.info("Document scan worker stopped");
}