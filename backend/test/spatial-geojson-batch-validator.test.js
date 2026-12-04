import test from "node:test";
import assert from "node:assert/strict";
import { validatePolygonalBatch } from "../src/spatial/geojson-batch-validator.js";

const valid = {
  type: "Feature",
  id: "parcel-a",
  properties: {},
  geometry: {
    type: "Polygon",
    coordinates: [[[10, 10], [10.01, 10], [10.01, 10.01], [10, 10.01], [10, 10]]]
  }
};

test("batch validator returns feature-level results and aggregate counts", async () => {
  let captured;
  const client = {
    query: async (sql, values) => {
      captured = { sql, values };
      return {
        rows: [
          {
            feature_index: 0,
            feature_id: "parcel-a",
            geometry_type: "ST_Polygon",
            srid: 4326,
            is_empty: false,
            is_valid: true,
            validity_reason: "Valid Geometry"
          },
          {
            feature_index: 1,
            feature_id: "parcel-b",
            geometry_type: "ST_Polygon",
            srid: 4326,
            is_empty: false,
            is_valid: false,
            validity_reason: "Self-intersection[10 10]"
          }
        ]
      };
    }
  };
  const result = await validatePolygonalBatch({
    client,
    features: [valid, { ...valid, id: "parcel-b" }],
    sourceSrid: 4326
  });

  assert.equal(result.status, "review_required");
  assert.equal(result.totalFeatures, 2);
  assert.equal(result.validCount, 1);
  assert.equal(result.invalidCount, 1);
  assert.deepEqual(result.results.map((item) => item.status), ["valid", "invalid"]);
  assert.match(captured.sql, /ST_IsValidReason/);
  assert.equal(captured.values[1], 4326);
  assert.equal(JSON.parse(captured.values[0])[0].feature_id, "parcel-a");
});

test("batch validator rejects an empty batch", async () => {
  await assert.rejects(
    validatePolygonalBatch({
      client: { query: async () => ({ rows: [] }) },
      features: [],
      sourceSrid: 4326
    }),
    RangeError
  );
});

test("batch validator rejects batches larger than the configured limit", async () => {
  await assert.rejects(
    validatePolygonalBatch({
      client: { query: async () => ({ rows: [] }) },
      features: [valid, { ...valid, id: "parcel-b" }],
      sourceSrid: 4326,
      maxFeatures: 1
    }),
    RangeError
  );
});

test("batch validator rejects duplicate feature IDs before querying", async () => {
  let queried = false;
  await assert.rejects(
    validatePolygonalBatch({
      client: { query: async () => { queried = true; return { rows: [] }; } },
      features: [valid, valid],
      sourceSrid: 4326
    }),
    /Duplicate feature ID/
  );
  assert.equal(queried, false);
});

test("batch validator rejects unsupported geometry before querying", async () => {
  let queried = false;
  await assert.rejects(
    validatePolygonalBatch({
      client: { query: async () => { queried = true; return { rows: [] }; } },
      features: [{
        ...valid,
        geometry: { type: "Point", coordinates: [10, 10] }
      }],
      sourceSrid: 4326
    }),
    /Polygon or MultiPolygon/
  );
  assert.equal(queried, false);
});

test("batch validator rejects an unverified SRID", async () => {
  await assert.rejects(
    validatePolygonalBatch({
      client: { query: async () => ({ rows: [] }) },
      features: [valid],
      sourceSrid: 0
    }),
    RangeError
  );
});

test("batch validator propagates database failures", async () => {
  await assert.rejects(
    validatePolygonalBatch({
      client: { query: async () => { throw new Error("PostGIS unavailable"); } },
      features: [valid],
      sourceSrid: 4326
    }),
    /PostGIS unavailable/
  );
});

test("batch validator rejects incomplete database results", async () => {
  await assert.rejects(
    validatePolygonalBatch({
      client: { query: async () => ({ rows: [] }) },
      features: [valid],
      sourceSrid: 4326
    }),
    /incomplete or out-of-order/
  );
});
