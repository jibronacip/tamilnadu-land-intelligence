import "dotenv/config";
import { createHash } from "node:crypto";
import { readdir, readFile } from "node:fs/promises";
import { basename, dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import pg from "pg";
import { loadConfig } from "../src/config/env.js";

const { Client } = pg;
const config = loadConfig();
const directory = join(dirname(fileURLToPath(import.meta.url)), "../db/migrations");
const lockName = "tamilnadu-land-intelligence-schema-migrations";
const client = new Client({
  ...config.database,
  connectionTimeoutMillis: 5_000,
  application_name: "tamilnadu-land-intelligence-migrator"
});

async function run() {
  await client.connect();
  await client.query("SELECT pg_advisory_lock(hashtext($1))", [lockName]);

  try {
    await client.query(`
      CREATE TABLE IF NOT EXISTS public.schema_migrations (
        name TEXT PRIMARY KEY,
        checksum CHAR(64) NOT NULL,
        applied_at TIMESTAMPTZ NOT NULL DEFAULT now()
      )
    `);

    const history = await client.query("SELECT count(*)::int AS count FROM public.schema_migrations");
    const existingSchema = await client.query("SELECT to_regclass('app.users') AS users_table");
    if (history.rows[0].count === 0 && existingSchema.rows[0].users_table) {
      throw new Error(
        "An app schema already exists without migration history. Do not apply migrations blindly. " +
        "For a disposable local database, reset its volume. For any database with data, verify its schema and baseline it through a reviewed procedure."
      );
    }

    const files = (await readdir(directory, { withFileTypes: true }))
      .filter((entry) => entry.isFile() && /^\d+_[a-z0-9_-]+\.sql$/.test(entry.name))
      .map((entry) => entry.name)
      .sort();

    for (const name of files) {
      const sql = await readFile(join(directory, name), "utf8");
      const checksum = createHash("sha256").update(sql).digest("hex");
      const existing = await client.query(
        "SELECT checksum FROM public.schema_migrations WHERE name = $1",
        [name]
      );

      if (existing.rowCount > 0) {
        if (existing.rows[0].checksum.trim() !== checksum) {
          throw new Error(`Applied migration was modified: ${name}. Create a new migration instead.`);
        }
        console.info(`Already applied: ${name}`);
        continue;
      }

      console.info(`Applying: ${name}`);
      await client.query(sql);
      await client.query(
        "INSERT INTO public.schema_migrations (name, checksum) VALUES ($1, $2)",
        [basename(name), checksum]
      );
      console.info(`Applied: ${name}`);
    }
  } finally {
    try {
      await client.query("SELECT pg_advisory_unlock(hashtext($1))", [lockName]);
    } catch {
      // Closing the connection below releases a session-level advisory lock.
    }
  }
}

try {
  await run();
} catch (error) {
  console.error("Database migration failed:", error.message);
  process.exitCode = 1;
} finally {
  await client.end().catch(() => {});
}
