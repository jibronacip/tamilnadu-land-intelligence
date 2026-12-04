import test from "node:test";
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import { dirname, resolve } from "node:path";

const directory = dirname(fileURLToPath(import.meta.url));
const backendDirectory = resolve(directory, "..");

test("spatial preflight CLI processes the synthetic fixture", () => {
  const output = execFileSync(process.execPath, [
    "scripts/spatial-preflight.js",
    "--manifest", "test/fixtures/spatial/synthetic-manifest.json",
    "--geojson", "test/fixtures/spatial/synthetic-parcels.geojson"
  ], {
    cwd: backendDirectory,
    encoding: "utf8"
  });
  const result = JSON.parse(output);
  assert.equal(result.status, "ready_for_spatial_validation");
  assert.deepEqual(result.issues, []);
});
