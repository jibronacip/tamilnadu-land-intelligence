const supportedTypes = new Set(["Polygon", "MultiPolygon"]);

function validateBatchInput({ features, sourceSrid, maxFeatures }) {
  if (!Array.isArray(features)) {
    throw new TypeError("A feature array is required.");
  }
  if (!Number.isInteger(maxFeatures) || maxFeatures < 1 || maxFeatures > 5000) {
    throw new RangeError("maxFeatures must be an integer between 1 and 5000.");
  }
  if (features.length < 1 || features.length > maxFeatures) {
    throw new RangeError(`The batch must contain between 1 and ${maxFeatures} features.`);
  }
  if (!Number.isInteger(sourceSrid) || sourceSrid < 1 || sourceSrid > 2147483647) {
    throw new RangeError("A verified positive source SRID is required.");
  }

  const seen = new Set();
  for (const [index, feature] of features.entries()) {
    if (!feature || feature.type !== "Feature") {
      throw new TypeError(`Feature at index ${index} is invalid.`);
    }
    if ((typeof feature.id !== "string" &&
        !(typeof feature.id === "number" && Number.isFinite(feature.id))) ||
        String(feature.id).trim() === "") {
      throw new TypeError(`Feature at index ${index} needs a stable ID.`);
    }
    const id = String(feature.id);
    if (seen.has(id)) throw new TypeError(`Duplicate feature ID: ${id}`);
    seen.add(id);

    if (!feature.geometry || typeof feature.geometry !== "object" ||
        !supportedTypes.has(feature.geometry.type)) {
      throw new TypeError(`Feature ${id} must contain a Polygon or MultiPolygon geometry.`);
    }
  }
}

/**
 * Validates polygon topology for a complete preflighted GeoJSON batch.
 * The supplied SRID labels coordinates. It does not transform them.
 * Use a dedicated PostgreSQL client or pool and do not run inside a transaction
 * that must survive malformed geometry parser errors.
 */
export async function validatePolygonalBatch({
  client,
  features,
  sourceSrid,
  maxFeatures = 5000
}) {
  if (!client || typeof client.query !== "function") {
    throw new TypeError("A PostgreSQL client or pool with a query method is required.");
  }

  validateBatchInput({ features, sourceSrid, maxFeatures });

  const payload = features.map((feature, index) => ({
    feature_index: index,
    feature_id: String(feature.id),
    geometry: feature.geometry
  }));

  const result = await client.query(
    `WITH input AS (
       SELECT feature_index, feature_id, geometry
       FROM jsonb_to_recordset($1::jsonb)
         AS item(feature_index integer, feature_id text, geometry jsonb)
     ),
     candidates AS (
       SELECT
         feature_index,
         feature_id,
         ST_SetSRID(ST_GeomFromGeoJSON(geometry::text), $2) AS geom
       FROM input
     ),
     findings AS (
       SELECT
         feature_index,
         feature_id,
         ST_GeometryType(geom) AS geometry_type,
         ST_SRID(geom) AS srid,
         ST_IsEmpty(geom) AS is_empty,
         ST_IsValid(geom) AS is_valid,
         ST_IsValidReason(geom) AS validity_reason
       FROM candidates
     )
     SELECT
       feature_index,
       feature_id,
       geometry_type,
       srid,
       is_empty,
       is_valid,
       validity_reason
     FROM findings
     ORDER BY feature_index`,
    [JSON.stringify(payload), sourceSrid]
  );

  if (result.rows.length !== features.length ||
      result.rows.some((row, index) => row.feature_id !== String(features[index].id))) {
    throw new Error("PostGIS returned an incomplete or out-of-order batch validation result.");
  }

  const results = result.rows.map((row) => {
    const valid = !row.is_empty && row.is_valid;
    return {
      featureId: row.feature_id,
      status: valid ? "valid" : "invalid",
      geometryType: row.geometry_type,
      srid: row.srid,
      isEmpty: row.is_empty,
      reason: row.is_empty ? "Empty geometries are not accepted." : row.validity_reason
    };
  });

  const validCount = results.filter((item) => item.status === "valid").length;
  const invalidCount = results.length - validCount;

  return {
    status: invalidCount === 0 ? "valid" : "review_required",
    sourceSrid,
    totalFeatures: results.length,
    validCount,
    invalidCount,
    results
  };
}
