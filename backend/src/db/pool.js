import pg from "pg";

const { Pool } = pg;

export function createDatabasePool(config, logger) {
  const pool = new Pool({
    ...config.database,
    max: 10,
    idleTimeoutMillis: 30_000,
    connectionTimeoutMillis: 5_000,
    statement_timeout: 15_000,
    application_name: "tamilnadu-land-intelligence-api"
  });

  pool.on("error", (error) => {
    logger.error({ err: error }, "Unexpected idle PostgreSQL client error");
  });

  return pool;
}
