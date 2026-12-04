import test from "node:test";
import assert from "node:assert/strict";
import pg from "pg";
import { validatePolygonalBatch } from "../src/spatial/geojson-batch-validator.js";

const databaseUrl = process.env.SPATIAL_TEST_DATABASE_URL;

test("PostGIS validates a mixed synthetic GeoJSON batch", {
  skip: !databaseUrl && "Set SPATIAL_TEST_DATABASE_URL to run PostGIS integration tests"
}, async () => {
  const client = new pg.Client({ connectionString: databaseUrl });
  await client.connect();

  try {
    await client.query("CREATE EXTENSION IF NOT EXISTS postgis");

    const features = [
      {
        type: "Feature",
        id: "valid-001",
        properties: { fixture: true },
        geometry: {
          type: "Polygon",
          coordinates: [[[10, 10], [10.01, 10], [10.01, 10.01], [10, 10.01], [10, 10]]]
        }
      },
      {
        type: "Feature",
        id: "invalid-001",
        properties: { fixture: true },
        geometry: {
          type: "Polygon",
          coordinates: [[[10, 10], [10.01, 10.01], [10, 10.01], [10.01, 10], [10, 10]]]
        }
      },
      {
        type: "Feature",
        id: "valid-002",
        properties: { fixture: true },
        geometry: {
          type: "MultiPolygon",
          coordinates: [[[[11, 11], [11.01, 11], [11.01, 11.01], [11, 11.01], [11, 11]]]]
        }
      }
    ];

    const report = await validatePolygonalBatch({
      client,
      features,
      sourceSrid: 4326
    });

    assert.equal(report.status, "review_required");
    assert.equal(report.totalFeatures, 3);
    assert.equal(report.validCount, 2);
    assert.equal(report.invalidCount, 1);
    assert.deepEqual(
      report.results.map(({ featureId, status }) => ({ featureId, status })),
      [
        { featureId: "valid-001", status: "valid" },
        { featureId: "invalid-001", status: "invalid" },
        { featureId: "valid-002", status: "valid" }
      ]
    );
    assert.match(report.results[1].reason, /Self-intersection|Ring Self-intersection/i);
  } finally {
    await client.end();
  }
});
