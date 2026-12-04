import "dotenv/config";
import pino from "pino";
import { loadConfig } from "../config/env.js";
import { createDatabasePool } from "../db/pool.js";
import { runCaseDeletionWorker } from "./case-deletion-worker.js";

const config = loadConfig();
const logger = pino({ level: config.logLevel });
const pool = createDatabasePool(config, logger);
let stopping = false;

process.once("SIGINT", () => { stopping = true; });
process.once("SIGTERM", () => { stopping = true; });

try {
  logger.info("Case deletion worker started");
  await runCaseDeletionWorker({ pool, logger, shouldStop: () => stopping });
} finally {
  await pool.end();
  logger.info("Case deletion worker stopped");
}
