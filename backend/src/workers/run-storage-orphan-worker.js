import "dotenv/config";
import pino from "pino";
import { loadConfig } from "../config/env.js";
import { createDatabasePool } from "../db/pool.js";
import { createPrivateStorage } from "../storage/create-private-storage.js";
import { runStorageOrphanWorker } from "./storage-orphan-worker.js";

const config = loadConfig();
if (config.storage.provider === "disabled") {
  throw new Error("Configure private document storage before starting the orphan reconciliation worker.");
}

const logger = pino({ level: config.logLevel });
const pool = createDatabasePool(config, logger);
const storage = createPrivateStorage(config);
let stopping = false;

process.once("SIGINT", () => { stopping = true; });
process.once("SIGTERM", () => { stopping = true; });

try {
  logger.info({
    storage: config.storage.provider,
    graceHours: config.storage.orphanGraceHours,
    scanIntervalMs: config.storage.orphanScanIntervalMs
  }, "Storage orphan reconciliation worker started");
  await runStorageOrphanWorker({
    pool,
    storage,
    logger,
    graceHours: config.storage.orphanGraceHours,
    scanIntervalMs: config.storage.orphanScanIntervalMs,
    shouldStop: () => stopping
  });
} finally {
  await pool.end();
  await storage?.close?.();
  logger.info("Storage orphan reconciliation worker stopped");
}
