import "dotenv/config";
import pino from "pino";
import { loadConfig } from "../config/env.js";
import { createDatabasePool } from "../db/pool.js";
import { createPrivateStorage } from "../storage/create-private-storage.js";
import { runCaseDeletionWorker } from "./case-deletion-worker.js";

const config = loadConfig();
if (config.storage.provider === "disabled") {
  throw new Error("Configure private document storage before starting the case deletion worker.");
}
const logger = pino({ level: config.logLevel });
const pool = createDatabasePool(config, logger);
const storage = createPrivateStorage(config);
let stopping = false;

process.once("SIGINT", () => { stopping = true; });
process.once("SIGTERM", () => { stopping = true; });

try {
  logger.info("Case deletion worker started");
  await runCaseDeletionWorker({ pool, storage, logger, shouldStop: () => stopping });
} finally {
  await pool.end();
  await storage?.close?.();
  logger.info("Case deletion worker stopped");
}
