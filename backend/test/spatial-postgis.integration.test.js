import test from "node:test";
import assert from "node:assert/strict";
import pg from "pg";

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
    const valid = await client.query(
      `SELECT
         ST_IsValid(geom) AS is_valid,
         ST_IsValidReason(geom) AS reason,
         ST_SRID(geom) AS srid
       FROM (
         SELECT ST_SetSRID(ST_GeomFromGeoJSON($1), 4326) AS geom
       ) AS candidate`,
      [JSON.stringify(validPolygon)]
    );
    assert.equal(valid.rows[0].is_valid, true);
    assert.equal(valid.rows[0].reason, "Valid Geometry");
    assert.equal(valid.rows[0].srid, 4326);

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
    const invalid = await client.query(
      `SELECT
         ST_IsValid(geom) AS is_valid,
         ST_IsValidReason(geom) AS reason
       FROM (
         SELECT ST_SetSRID(ST_GeomFromGeoJSON($1), 4326) AS geom
       ) AS candidate`,
      [JSON.stringify(selfIntersectingPolygon)]
    );
    assert.equal(invalid.rows[0].is_valid, false);
    assert.match(invalid.rows[0].reason, /Self-intersection|Ring Self-intersection/i);

    const invalidHolePolygon = {
      type: "Polygon",
      coordinates: [
        [[10, 10], [10.02, 10], [10.02, 10.02], [10, 10.02], [10, 10]],
        [[10.03, 10.03], [10.04, 10.03], [10.04, 10.04], [10.03, 10.04], [10.03, 10.03]]
      ]
    };
    const invalidHole = await client.query(
      `SELECT
         ST_IsValid(geom) AS is_valid,
         ST_IsValidReason(geom) AS reason
       FROM (
         SELECT ST_SetSRID(ST_GeomFromGeoJSON($1), 4326) AS geom
       ) AS candidate`,
      [JSON.stringify(invalidHolePolygon)]
    );
    assert.equal(invalidHole.rows[0].is_valid, false);
    assert.match(invalidHole.rows[0].reason, /outside|hole/i);
  } finally {
    await client.end();
  }
});
