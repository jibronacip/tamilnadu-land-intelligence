import test from "node:test";
import assert from "node:assert/strict";
import pg from "pg";
import { inspectPolygonalGeometry } from "../src/spatial/postgis-geometry-validator.js";

const databaseUrl = process.env.SPATIAL_TEST_DATABASE_URL;

test("PostGIS validates synthetic polygon topology", {
  skip: !databaseUrl && "Set SPATIAL_TEST_DATABASE_URL to run PostGIS integration tests"
}, async () => {
  const client = new pg.Client({ connectionString: databaseUrl });
  await client.connect();

  try {
    await client.query("CREATE EXTENSION IF NOT EXISTS postgis");

    const extension = await client.query(
      "SELECT PostGIS_Full_Version() AS version"
    );
    assert.match(extension.rows[0].version, /^POSTGIS=/);

    const validPolygon = {
      type: "Polygon",
      coordinates: [[
        [10, 10],
        [10.01, 10],
        [10.01, 10.01],
        [10, 10.01],
        [10, 10]
      ]]
    };
    const valid = await inspectPolygonalGeometry({
      client,
      geometry: validPolygon,
      sourceSrid: 4326
    });
    assert.equal(valid.status, "valid");
    assert.equal(valid.geometryType, "ST_Polygon");
    assert.equal(valid.isEmpty, false);
    assert.equal(valid.reason, "Valid Geometry");
    assert.equal(valid.srid, 4326);

    const selfIntersectingPolygon = {
      type: "Polygon",
      coordinates: [[
        [10, 10],
        [10.01, 10.01],
        [10, 10.01],
        [10.01, 10],
        [10, 10]
      ]]
    };
    const invalid = await inspectPolygonalGeometry({
      client,
      geometry: selfIntersectingPolygon,
      sourceSrid: 4326
    });
    assert.equal(invalid.status, "invalid");
    assert.match(invalid.reason, /Self-intersection|Ring Self-intersection/i);

    const invalidHolePolygon = {
      type: "Polygon",
      coordinates: [
        [[10, 10], [10.02, 10], [10.02, 10.02], [10, 10.02], [10, 10]],
        [[10.03, 10.03], [10.04, 10.03], [10.04, 10.04], [10.03, 10.04], [10.03, 10.03]]
      ]
    };
    const invalidHole = await inspectPolygonalGeometry({
      client,
      geometry: invalidHolePolygon,
      sourceSrid: 4326
    });
    assert.equal(invalidHole.status, "invalid");
    assert.match(invalidHole.reason, /outside|hole/i);

  } finally {
    await client.end();
  }
});

test("PostGIS validator requires an explicit positive source SRID", async () => {
  const client = { query: async () => { throw new Error("Database query should not run"); } };
  await assert.rejects(
    inspectPolygonalGeometry({
      client,
      geometry: { type: "Polygon", coordinates: [] },
      sourceSrid: 0
    }),
    RangeError
  );
});

test("PostGIS validator rejects non-polygon geometry before querying", async () => {
  const client = { query: async () => { throw new Error("Database query should not run"); } };
  await assert.rejects(
    inspectPolygonalGeometry({
      client,
      geometry: { type: "Point", coordinates: [10, 10] },
      sourceSrid: 4326
    }),
    TypeError
  );
});
