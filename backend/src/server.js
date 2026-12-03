import "dotenv/config";
import pino from "pino";
import { loadConfig } from "./config/env.js";
import { createDatabasePool } from "./db/pool.js";
import { createApp } from "./app.js";

const config = loadConfig();
const logger = pino({
  level: config.logLevel,
  redact: {
    paths: [
      "req.headers.authorization",
      "req.headers.cookie",
      "req.headers.x-api-key"
    ],
    censor: "[REDACTED]"
  }
});
const pool = createDatabasePool(config, logger);
const app = createApp({ config, pool, logger });

const server = app.listen(config.port, () => {
  logger.info({ port: config.port, environment: config.environment }, "API server started");
});

let shuttingDown = false;

async function shutdown(signal) {
  if (shuttingDown) return;
  shuttingDown = true;
  logger.info({ signal }, "Graceful shutdown started");

  server.close(async (serverError) => {
    try {
      await pool.end();
      if (serverError) {
        logger.error({ err: serverError }, "HTTP server shutdown failed");
        process.exitCode = 1;
      }
    } catch (error) {
      logger.error({ err: error }, "Database pool shutdown failed");
      process.exitCode = 1;
    }
  });
}

process.on("SIGINT", () => void shutdown("SIGINT"));
process.on("SIGTERM", () => void shutdown("SIGTERM"));
