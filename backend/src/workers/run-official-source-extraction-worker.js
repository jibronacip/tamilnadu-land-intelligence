import "dotenv/config";
import pino from "pino";
import { loadConfig } from "../config/env.js";
import { createDatabasePool } from "../db/pool.js";
import { createPrivateStorage } from "../storage/create-private-storage.js";
import { createPaddleOcrProcessor } from "../ocr/paddleocr-processor.js";
import { runOfficialSourceExtractionWorker } from "./official-source-extraction-worker.js";

const config = loadConfig();
if (config.ocr.provider !== "paddleocr") {
  throw new Error("Set DOCUMENT_OCR_PROVIDER=paddleocr before starting official source extraction.");
}
if (config.storage.provider === "disabled") {
  throw new Error("Configure private source storage before starting official source extraction.");
}
if (config.scanner.provider !== "clamav") {
  throw new Error("Official source extraction requires the ClamAV scan stage to be configured.");
}

const logger = pino({
  level: config.logLevel,
  redact: { paths: ["req.headers.authorization", "req.headers.cookie"], censor: "[REDACTED]" }
});
const pool = createDatabasePool(config, logger);
const storage = createPrivateStorage(config);
const processor = createPaddleOcrProcessor({
  pythonExecutable: config.ocr.pythonExecutable,
  scriptPath: config.ocr.scriptPath,
  modelCacheRoot: config.ocr.modelCacheDir,
  timeoutMs: config.ocr.timeoutMs,
  dpi: config.ocr.pageDpi,
  maxPages: config.ocr.maxPages,
  maxSide: config.ocr.maxSide,
  maxPagePixels: config.ocr.maxPagePixels,
  maxTotalPixels: config.ocr.maxTotalPixels,
  cpuThreads: config.ocr.cpuThreads
});
let stopping = false;
process.once("SIGINT", () => { stopping = true; });
process.once("SIGTERM", () => { stopping = true; });

try {
  logger.info({
    provider: config.ocr.provider,
    engine: "paddleocr-pp-ocrv5",
    languages: ["ta", "en"],
    storage: config.storage.provider
  }, "Official source extraction worker started");
  await runOfficialSourceExtractionWorker({
    pool, storage, processor, logger, shouldStop: () => stopping
  });
} finally {
  await pool.end();
  await storage?.close?.();
  logger.info("Official source extraction worker stopped");
}
