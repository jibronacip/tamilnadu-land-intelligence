const supportedTypes = new Set(["Polygon", "MultiPolygon"]);

/**
 * Checks polygon topology with PostGIS.
 * sourceSrid labels the supplied coordinates. This function does not reproject them.
 * The caller must supply a CRS/SRID already verified for the source coordinates.
 */
export async function inspectPolygonalGeometry({ client, geometry, sourceSrid }) {
  if (!client || typeof client.query !== "function") {
    throw new TypeError("A PostgreSQL client with a query method is required.");
  }
  if (!geometry || typeof geometry !== "object" || Array.isArray(geometry) ||
      !supportedTypes.has(geometry.type)) {
    throw new TypeError("Only GeoJSON Polygon and MultiPolygon geometries are supported.");
  }
  if (!Number.isInteger(sourceSrid) || sourceSrid < 1 || sourceSrid > 2147483647) {
    throw new RangeError("A valid, verified source SRID is required.");
  }

  const result = await client.query(
    `WITH candidate AS (
       SELECT ST_SetSRID(ST_GeomFromGeoJSON($1), $2) AS geom
     )
     SELECT
       ST_GeometryType(geom) AS geometry_type,
       ST_SRID(geom) AS srid,
       ST_IsEmpty(geom) AS is_empty,
       ST_IsValid(geom) AS is_valid,
       ST_IsValidReason(geom) AS validity_reason
     FROM candidate`,
    [JSON.stringify(geometry), sourceSrid]
  );

  const row = result.rows[0];
  if (!row) throw new Error("PostGIS returned no geometry validation result.");

  const status = row.is_empty ? "invalid" : row.is_valid ? "valid" : "invalid";
  return {
    status,
    geometryType: row.geometry_type,
    srid: row.srid,
    isEmpty: row.is_empty,
    reason: row.is_empty ? "Empty geometries are not accepted." : row.validity_reason
  };
}
