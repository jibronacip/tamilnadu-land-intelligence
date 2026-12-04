import { readFile } from "node:fs/promises";
import { createHash } from "node:crypto";
import pg from "pg";
import { preflightGeoJsonImport } from "../src/spatial/geojson-preflight.js";
import { validatePolygonalBatch } from "../src/spatial/geojson-batch-validator.js";

function argument(name) {
  const index = process.argv.indexOf(name);
  return index >= 0 ? process.argv[index + 1] : undefined;
}

async function main() {
  const manifestPath = argument("--manifest");
  const geoJsonPath = argument("--geojson");
  if (!manifestPath || !geoJsonPath) {
    throw new Error("Usage: npm run spatial:validate -- --manifest <manifest.json> --geojson <data.geojson>");
  }

  const databaseUrl = process.env.SPATIAL_DATABASE_URL;
  if (!databaseUrl) {
    throw new Error("SPATIAL_DATABASE_URL must point to a dedicated spatial validation database.");
  }

  const [manifestText, geoJsonBytes] = await Promise.all([
    readFile(manifestPath, "utf8"),
    readFile(geoJsonPath)
  ]);
  const sourceSha256 = createHash("sha256").update(geoJsonBytes).digest("hex");
  const manifest = JSON.parse(manifestText);
  const featureCollection = JSON.parse(geoJsonBytes.toString("utf8"));

  const preflight = preflightGeoJsonImport({
    manifest,
    featureCollection,
    sourceSha256
  });
  if (preflight.status !== "ready_for_spatial_validation") {
    process.stdout.write(`${JSON.stringify({ stage: "preflight", ...preflight }, null, 2)}\n`);
    process.exitCode = 1;
    return;
  }

  if (manifest.sourceCrs !== "OGC:CRS84") {
    throw new Error("No SRID mapping is configured for this source CRS.");
  }

  const pool = new pg.Pool({
    connectionString: databaseUrl,
    max: 2,
    connectionTimeoutMillis: 5000,
    idleTimeoutMillis: 10000,
    statement_timeout: 30000,
    application_name: "tamilnadu-land-intelligence-spatial-validation"
  });

  try {
    await pool.query("CREATE EXTENSION IF NOT EXISTS postgis");
    const report = await validatePolygonalBatch({
      client: pool,
      features: featureCollection.features,
      sourceSrid: 4326
    });
    process.stdout.write(`${JSON.stringify({
      stage: "topology",
      datasetId: manifest.datasetId,
      sourceSha256,
      ...report
    }, null, 2)}\n`);
    if (report.status !== "valid") process.exitCode = 2;
  } finally {
    await pool.end();
  }
}

main().catch((error) => {
  process.stderr.write(`Spatial batch validation failed: ${error.message}\n`);
  process.exitCode = 1;
});
