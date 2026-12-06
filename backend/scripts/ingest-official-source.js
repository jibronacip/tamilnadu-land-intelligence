import "dotenv/config";
import { readFile } from "node:fs/promises";
import pino from "pino";
import { loadConfig } from "../src/config/env.js";
import { createDatabasePool } from "../src/db/pool.js";
import { createPrivateStorage } from "../src/storage/create-private-storage.js";
import { ingestOfficialSourceDocument } from "../src/official-sources/ingestion.js";

function argument(name) {
  const index = process.argv.indexOf(name);
  return index >= 0 ? process.argv[index + 1] : undefined;
}

async function main() {
  const manifestPath = argument("--manifest");
  const filePath = argument("--file");
  if (!manifestPath || !filePath) {
    throw new Error("Usage: npm run source:ingest -- --manifest <manifest.json> --file <official-document.pdf>");
  }

  const config = loadConfig();
  if (config.storage.provider === "disabled") {
    throw new Error("Configure private document storage before ingesting official source documents.");
  }
  const manifest = JSON.parse(await readFile(manifestPath, "utf8"));
  const logger = pino({ level: config.logLevel });
  const pool = createDatabasePool(config, logger);
  const storage = createPrivateStorage(config);
  try {
    const result = await ingestOfficialSourceDocument({
      pool,
      storage,
      manifest,
      filePath
    });
    process.stdout.write(`${JSON.stringify(result, null, 2)}\n`);
  } finally {
    await pool.end();
    await storage?.close?.();
  }
}

main().catch((error) => {
  process.stderr.write(`Official source ingestion failed: ${error.code ?? "INGESTION_FAILED"}\n`);
  process.exitCode = 1;
});
