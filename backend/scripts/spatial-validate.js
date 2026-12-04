import { readFile, writeFile, link, unlink } from "node:fs/promises";
import { createHash, randomUUID } from "node:crypto";
import path from "node:path";
import pg from "pg";
import { preflightGeoJsonImport } from "../src/spatial/geojson-preflight.js";
import { validatePolygonalBatch } from "../src/spatial/geojson-batch-validator.js";
import { buildSpatialValidationReport } from "../src/spatial/validation-report.js";

function argument(name) {
  const index = process.argv.indexOf(name);
  return index >= 0 ? process.argv[index + 1] : undefined;
}

async function writeReportExclusive(reportPath, report) {
  const target = path.resolve(reportPath);
  const temporary = `${target}.${randomUUID()}.tmp`;
  try {
    await writeFile(temporary, `${JSON.stringify(report, null, 2)}\n`, {
      encoding: "utf8",
      flag: "wx",
      mode: 0o600
    });
    // link() creates the destination atomically and fails if it already exists.
    await link(temporary, target);
  } finally {
    await unlink(temporary).catch(() => {});
  }
}

async function main() {
  const manifestPath = argument("--manifest");
  const geoJsonPath = argument("--geojson");
  const reportPath = argument("--report");
  if (!manifestPath || !geoJsonPath) {
    throw new Error("Usage: npm run spatial:validate -- --manifest <manifest.json> --geojson <data.geojson> [--report <report.json>]");
  }
  if (reportPath) {
    const destinations = new Set([path.resolve(manifestPath), path.resolve(geoJsonPath)]);
    if (destinations.has(path.resolve(reportPath))) {
      throw new Error("The report path must differ from the manifest and source GeoJSON paths.");
    }
  }

  const [manifestText, geoJsonBytes] = await Promise.all([
    readFile(manifestPath, "utf8"),
    readFile(geoJsonPath)
  ]);
  const sourceSha256 = createHash("sha256").update(geoJsonBytes).digest("hex");
  const manifest = JSON.parse(manifestText);
  const featureCollection = JSON.parse(geoJsonBytes.toString("utf8"));
  const preflight = preflightGeoJsonImport({ manifest, featureCollection, sourceSha256 });

  let report;
  if (preflight.status !== "ready_for_spatial_validation") {
    report = buildSpatialValidationReport({ manifest, sourceSha256, preflight });
    process.exitCode = 1;
  } else {
    if (manifest.sourceCrs !== "OGC:CRS84") {
      throw new Error("No SRID mapping is configured for this source CRS.");
    }
    const databaseUrl = process.env.SPATIAL_DATABASE_URL;
    if (!databaseUrl) {
      throw new Error("SPATIAL_DATABASE_URL must point to a dedicated spatial validation database.");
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
      await pool.query("SELECT PostGIS_Full_Version()");
      const topology = await validatePolygonalBatch({
        client: pool,
        features: featureCollection.features,
        sourceSrid: 4326
      });
      report = buildSpatialValidationReport({ manifest, sourceSha256, preflight, topology });
      if (topology.status !== "valid") process.exitCode = 2;
    } finally {
      await pool.end();
    }
  }

  if (reportPath) await writeReportExclusive(reportPath, report);
  process.stdout.write(`${JSON.stringify(report, null, 2)}\n`);
}

main().catch((error) => {
  process.stderr.write(`Spatial batch validation failed: ${error.message}\n`);
  process.exitCode = 1;
});
