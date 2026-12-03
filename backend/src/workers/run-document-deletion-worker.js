import "dotenv/config";
import pino from "pino";
import { loadConfig } from "../config/env.js";
import { createDatabasePool } from "../db/pool.js";
import { createPrivateStorage } from "../storage/create-private-storage.js";
import { runDocumentDeletionWorker } from "./document-deletion-worker.js";

const config = loadConfig();
if (config.storage.provider === "disabled") {
  throw new Error("Configure private document storage before starting the deletion worker.");
}

const logger = pino({ level: config.logLevel });
const pool = createDatabasePool(config, logger);
const storage = createPrivateStorage(config);
let stopping = false;

process.once("SIGINT", () => { stopping = true; });
process.once("SIGTERM", () => { stopping = true; });

try {
  logger.info({ storage: config.storage.provider }, "Document deletion worker started");
  await runDocumentDeletionWorker({ pool, storage, logger, shouldStop: () => stopping });
} finally {
  await pool.end();
  await storage?.close?.();
  logger.info("Document deletion worker stopped");
}
