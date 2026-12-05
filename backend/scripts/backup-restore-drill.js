import "dotenv/config";
import { spawn } from "node:child_process";
import { mkdtemp, rm, chmod } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { randomUUID } from "node:crypto";
import pg from "pg";
import { loadConfig } from "../src/config/env.js";

const confirmation = "synthetic-schema-only";
if (process.env.LOCAL_BACKUP_DRILL_CONFIRM !== confirmation) {
  throw new Error(`Set LOCAL_BACKUP_DRILL_CONFIRM=${confirmation} to run this disposable local recovery drill.`);
}
if (process.env.NODE_ENV === "production") {
  throw new Error("The local backup drill is disabled in production.");
}

const config = loadConfig();
const allowedHosts = new Set(["127.0.0.1", "localhost", "::1"]);
if (!allowedHosts.has(config.database.host) || config.database.ssl) {
  throw new Error("The local backup drill only accepts a loopback PostgreSQL connection without TLS.");
}

const suffix = randomUUID().replaceAll("-", "").slice(0, 12);
const sourceDatabase = `landintel_backup_src_${suffix}`;
const restoreDatabase = `landintel_backup_restore_${suffix}`;
const workDirectory = await mkdtemp(join(tmpdir(), "landintel-backup-drill-"));
await chmod(workDirectory, 0o700);
const dumpPath = join(workDirectory, "synthetic-schema.dump");
const admin = new pg.Client({
  ...config.database,
  database: "postgres",
  connectionTimeoutMillis: 5_000,
  application_name: "landintel-local-backup-drill"
});

function runCommand(command, args, env = process.env) {
  return new Promise((resolve, reject) => {
    const child = spawn(command, args, { env, stdio: ["ignore", "pipe", "pipe"] });
    let stdout = "";
    let stderr = "";
    child.stdout.setEncoding("utf8");
    child.stderr.setEncoding("utf8");
    child.stdout.on("data", (chunk) => { stdout = (stdout + chunk).slice(-8_000); });
    child.stderr.on("data", (chunk) => { stderr = (stderr + chunk).slice(-8_000); });
    child.once("error", reject);
    child.once("close", (code) => {
      if (code === 0) return resolve({ stdout, stderr });
      reject(new Error(`${command} exited with code ${code}: ${stderr || stdout}`));
    });
  });
}

async function connectDatabase(database) {
  const client = new pg.Client({ ...config.database, database, connectionTimeoutMillis: 5_000 });
  await client.connect();
  return client;
}

async function createDatabase(name) {
  if (!/^landintel_backup_(src|restore)_[a-f0-9]{12}$/.test(name)) {
    throw new Error("Refusing an unexpected temporary database name.");
  }
  await admin.query(`CREATE DATABASE "${name}"`);
}

async function dropDatabase(name) {
  if (!/^landintel_backup_(src|restore)_[a-f0-9]{12}$/.test(name)) return;
  await admin.query(`DROP DATABASE IF EXISTS "${name}" WITH (FORCE)`);
}

async function snapshotState(database) {
  const client = await connectDatabase(database);
  try {
    const migrations = await client.query(
      "SELECT name, checksum FROM public.schema_migrations ORDER BY name"
    );
    const extensions = await client.query(
      "SELECT extname, extversion FROM pg_extension ORDER BY extname"
    );
    const tables = await client.query(
      "SELECT table_schema, table_name FROM information_schema.tables WHERE table_type = 'BASE TABLE' AND table_schema IN ('app', 'public') AND table_name <> 'schema_migrations' ORDER BY table_schema, table_name"
    );
    const sentinel = await client.query(
      "SELECT id, marker FROM public.backup_drill_sentinel ORDER BY id"
    );
    return {
      migrations: migrations.rows,
      extensions: extensions.rows,
      tables: tables.rows,
      sentinel: sentinel.rows
    };
  } finally {
    await client.end();
  }
}

let failure;
let adminConnected = false;
try {
  await admin.connect();
  adminConnected = true;
  await runCommand("pg_dump", ["--version"]);
  await runCommand("pg_restore", ["--version"]);
  await createDatabase(sourceDatabase);
  await createDatabase(restoreDatabase);

  const migrationEnv = {
    ...process.env,
    NODE_ENV: "test",
    DB_NAME: sourceDatabase,
    LOCAL_BACKUP_DRILL_CONFIRM: confirmation
  };
  await runCommand(process.execPath, ["scripts/migrate.js"], migrationEnv);

  const source = await connectDatabase(sourceDatabase);
  try {
    await source.query(`
      CREATE TABLE public.backup_drill_sentinel (
        id integer PRIMARY KEY,
        marker text NOT NULL
      )
    `);
    await source.query(
      "INSERT INTO public.backup_drill_sentinel (id, marker) VALUES (1, $1)",
      [`synthetic-backup-drill-${suffix}`]
    );
  } finally {
    await source.end();
  }

  await runCommand("pg_dump", [
    "--format=custom",
    "--no-owner",
    "--no-acl",
    "--file", dumpPath,
    "--dbname", sourceDatabase
  ], {
    ...process.env,
    PGHOST: config.database.host,
    PGPORT: String(config.database.port),
    PGUSER: config.database.user,
    PGPASSWORD: config.database.password,
    PGDATABASE: sourceDatabase
  });

  await runCommand("pg_restore", [
    "--exit-on-error",
    "--no-owner",
    "--no-privileges",
    "--dbname", restoreDatabase,
    dumpPath
  ], {
    ...process.env,
    PGHOST: config.database.host,
    PGPORT: String(config.database.port),
    PGUSER: config.database.user,
    PGPASSWORD: config.database.password,
    PGDATABASE: restoreDatabase
  });

  const [sourceState, restoredState] = await Promise.all([
    snapshotState(sourceDatabase),
    snapshotState(restoreDatabase)
  ]);
  if (JSON.stringify(sourceState) !== JSON.stringify(restoredState)) {
    throw new Error("Restored database state does not match the synthetic source snapshot.");
  }

  console.info("Local PostgreSQL backup and restore drill passed.");
  console.info(`Migrations verified: ${restoredState.migrations.length}`);
  console.info(`Extensions verified: ${restoredState.extensions.length}`);
  console.info(`Application/public tables verified: ${restoredState.tables.length}`);
  console.info("Synthetic sentinel row and schema state match after restore.");
} catch (error) {
  failure = error;
} finally {
  if (adminConnected) {
    await dropDatabase(restoreDatabase).catch((error) => {
      failure ??= new Error(`Could not remove temporary restore database: ${error.message}`);
    });
    await dropDatabase(sourceDatabase).catch((error) => {
      failure ??= new Error(`Could not remove temporary source database: ${error.message}`);
    });
    await admin.end().catch(() => {});
  }
  await rm(workDirectory, { recursive: true, force: true }).catch((error) => {
    failure ??= new Error(`Could not remove temporary backup files: ${error.message}`);
  });
}

if (failure) {
  console.error("Local backup and restore drill failed:", failure.message);
  process.exitCode = 1;
}
