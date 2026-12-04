import { readFile } from "node:fs/promises";
import { createHash } from "node:crypto";
import { preflightGeoJsonImport } from "../src/spatial/geojson-preflight.js";

function argument(name) {
  const index = process.argv.indexOf(name);
  return index >= 0 ? process.argv[index + 1] : undefined;
}

async function main() {
  const manifestPath = argument("--manifest");
  const geoJsonPath = argument("--geojson");
  if (!manifestPath || !geoJsonPath) {
    throw new Error("Usage: npm run spatial:preflight -- --manifest <manifest.json> --geojson <data.geojson>");
  }

  const [manifestText, geoJsonBytes] = await Promise.all([
    readFile(manifestPath, "utf8"),
    readFile(geoJsonPath)
  ]);
  const sourceSha256 = createHash("sha256").update(geoJsonBytes).digest("hex");
  const result = preflightGeoJsonImport({
    manifest: JSON.parse(manifestText),
    featureCollection: JSON.parse(geoJsonBytes.toString("utf8")),
    sourceSha256
  });

  process.stdout.write(`${JSON.stringify(result, null, 2)}\n`);
  if (result.status !== "ready_for_spatial_validation") {
    process.exitCode = 1;
  }
}

main().catch((error) => {
  process.stderr.write(`Spatial preflight failed: ${error.message}\n`);
  process.exitCode = 1;
});
