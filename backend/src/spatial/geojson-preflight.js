const allowedSourceTypes = new Set(["synthetic", "official", "licensed", "user_provided"]);
const requiredRights = [
  "accessApproved",
  "commercialUseApproved",
  "storageApproved",
  "derivativeCreationApproved",
  "displayApproved"
];

function issue(code, path, message) {
  return { code, path, message };
}

function validTimestamp(value) {
  if (typeof value !== "string") return false;
  const match = /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.\d+)?(Z|[+-](\d{2}):(\d{2}))$/.exec(value);
  if (!match) return false;

  const yearText = match[1];
  const monthText = match[2];
  const dayText = match[3];
  const hourText = match[4];
  const minuteText = match[5];
  const secondText = match[6];
  const offsetHourText = match[8];
  const offsetMinuteText = match[9];
  const year = Number(yearText);
  const month = Number(monthText);
  const day = Number(dayText);
  const hour = Number(hourText);
  const minute = Number(minuteText);
  const second = Number(secondText);

  if (hour > 23 || minute > 59 || second > 59) return false;
  if (offsetHourText !== undefined &&
      (Number(offsetHourText) > 23 || Number(offsetMinuteText) > 59)) return false;

  const calendar = new Date(0);
  calendar.setUTCFullYear(year, month - 1, day);
  calendar.setUTCHours(0, 0, 0, 0);
  if (calendar.getUTCFullYear() !== year ||
      calendar.getUTCMonth() !== month - 1 ||
      calendar.getUTCDate() !== day) return false;

  return Number.isFinite(Date.parse(value));
}

function validatePosition(position, path, issues) {
  if (!Array.isArray(position) || position.length !== 2) {
    issues.push(issue("INVALID_POSITION", path, "Positions must contain exactly longitude and latitude."));
    return;
  }
  const [longitude, latitude] = position;
  if (!Number.isFinite(longitude) || !Number.isFinite(latitude)) {
    issues.push(issue("NON_FINITE_COORDINATE", path, "Coordinates must be finite numbers."));
    return;
  }
  if (longitude < -180 || longitude > 180 || latitude < -90 || latitude > 90) {
    issues.push(issue("COORDINATE_OUT_OF_RANGE", path, "Coordinates must use longitude/latitude ranges."));
  }
}

function validateRing(ring, path, issues) {
  if (!Array.isArray(ring) || ring.length < 4) {
    issues.push(issue("INVALID_LINEAR_RING", path, "A linear ring needs at least four positions."));
    return;
  }
  ring.forEach((position, index) => validatePosition(position, `${path}[${index}]`, issues));
  const first = ring[0];
  const last = ring[ring.length - 1];
  if (Array.isArray(first) && Array.isArray(last) &&
      (first[0] !== last[0] || first[1] !== last[1])) {
    issues.push(issue("OPEN_LINEAR_RING", path, "The first and last positions of a linear ring must match."));
  }
}

function validatePolygon(coordinates, path, issues) {
  if (!Array.isArray(coordinates) || coordinates.length === 0) {
    issues.push(issue("INVALID_POLYGON", path, "A polygon must contain an exterior ring."));
    return;
  }
  coordinates.forEach((ring, index) => validateRing(ring, `${path}[${index}]`, issues));
}

function validateGeometry(geometry, path, issues) {
  if (!geometry || typeof geometry !== "object" || Array.isArray(geometry)) {
    issues.push(issue("INVALID_GEOMETRY", path, "A geometry object is required."));
    return;
  }
  if (geometry.type === "Polygon") {
    validatePolygon(geometry.coordinates, `${path}.coordinates`, issues);
    return;
  }
  if (geometry.type === "MultiPolygon") {
    if (!Array.isArray(geometry.coordinates) || geometry.coordinates.length === 0) {
      issues.push(issue("INVALID_MULTIPOLYGON", `${path}.coordinates`, "A multipolygon must contain at least one polygon."));
      return;
    }
    geometry.coordinates.forEach((polygon, index) =>
      validatePolygon(polygon, `${path}.coordinates[${index}]`, issues));
    return;
  }
  issues.push(issue("UNSUPPORTED_GEOMETRY", `${path}.type`, "Only Polygon and MultiPolygon are accepted for parcel-boundary candidates."));
}

export function preflightGeoJsonImport({ featureCollection, manifest, sourceSha256 }) {
  const issues = [];

  if (!manifest || typeof manifest !== "object" || Array.isArray(manifest)) {
    issues.push(issue("MANIFEST_REQUIRED", "manifest", "A dataset manifest is required."));
  } else {
    if (typeof manifest.datasetId !== "string" || !/^[a-z0-9][a-z0-9._-]{2,79}$/.test(manifest.datasetId)) {
      issues.push(issue("INVALID_DATASET_ID", "manifest.datasetId", "Use a stable lowercase dataset identifier."));
    }
    if (!allowedSourceTypes.has(manifest.sourceType)) {
      issues.push(issue("INVALID_SOURCE_TYPE", "manifest.sourceType", "The source type is not supported."));
    }
    for (const field of ["sourceTitle", "sourceAuthority"]) {
      if (typeof manifest[field] !== "string" || !manifest[field].trim()) {
        issues.push(issue("SOURCE_METADATA_REQUIRED", `manifest.${field}`, "Source title and authority are required."));
      }
    }
    if (!validTimestamp(manifest.accessedAt)) {
      issues.push(issue("INVALID_ACCESS_TIMESTAMP", "manifest.accessedAt", "An ISO timestamp is required."));
    }
    if (typeof manifest.sourceSha256 !== "string" ||
        !/^[a-f0-9]{64}$/.test(manifest.sourceSha256)) {
      issues.push(issue("SOURCE_CHECKSUM_REQUIRED", "manifest.sourceSha256", "A lowercase SHA-256 checksum of the exact source file bytes is required."));
    } else if (sourceSha256 !== manifest.sourceSha256) {
      issues.push(issue("SOURCE_CHECKSUM_MISMATCH", "manifest.sourceSha256", "The source file bytes do not match the manifest checksum."));
    }
    if (manifest.sourceCrs !== "OGC:CRS84") {
      issues.push(issue("UNSUPPORTED_SOURCE_CRS", "manifest.sourceCrs", "Preflight accepts RFC 7946 longitude/latitude GeoJSON only. Transform other CRSs in a separately documented process."));
    }
    if (!manifest.rights || typeof manifest.rights !== "object" || Array.isArray(manifest.rights)) {
      issues.push(issue("RIGHTS_DECLARATION_REQUIRED", "manifest.rights", "Explicit rights declarations are required."));
    } else {
      for (const right of requiredRights) {
        if (manifest.rights[right] !== true) {
          issues.push(issue("RIGHTS_NOT_APPROVED", `manifest.rights.${right}`, `The ${right} permission must be explicitly approved.`));
        }
      }
    }
    if (manifest.sourceType !== "synthetic" &&
        (typeof manifest.approvalReference !== "string" || !manifest.approvalReference.trim())) {
      issues.push(issue("APPROVAL_REFERENCE_REQUIRED", "manifest.approvalReference", "A written permission or license reference is required for non-synthetic data."));
    }
  }

  if (!featureCollection || typeof featureCollection !== "object" ||
      featureCollection.type !== "FeatureCollection" || !Array.isArray(featureCollection.features)) {
    issues.push(issue("INVALID_FEATURE_COLLECTION", "featureCollection", "A GeoJSON FeatureCollection is required."));
  } else {
    if (Object.hasOwn(featureCollection, "crs")) {
      issues.push(issue("LEGACY_CRS_MEMBER", "featureCollection.crs", "RFC 7946 GeoJSON must not include the legacy crs member."));
    }
    if (featureCollection.features.length === 0 || featureCollection.features.length > 5000) {
      issues.push(issue("FEATURE_COUNT_OUT_OF_RANGE", "featureCollection.features", "Provide between 1 and 5000 features per import batch."));
    }
    const featureIds = new Set();
    featureCollection.features.forEach((feature, index) => {
      const path = `featureCollection.features[${index}]`;
      if (!feature || typeof feature !== "object" || feature.type !== "Feature") {
        issues.push(issue("INVALID_FEATURE", path, "Each item must be a GeoJSON Feature."));
        return;
      }
      if (typeof feature.id !== "string" && !(typeof feature.id === "number" && Number.isFinite(feature.id))) {
        issues.push(issue("FEATURE_ID_REQUIRED", `${path}.id`, "Each feature needs a stable string or numeric source identifier."));
      } else {
        const stableId = String(feature.id);
        if (featureIds.has(stableId)) {
          issues.push(issue("DUPLICATE_FEATURE_ID", `${path}.id`, "Feature identifiers must be unique within an import batch."));
        }
        featureIds.add(stableId);
      }
      if (!feature.properties || typeof feature.properties !== "object" || Array.isArray(feature.properties)) {
        issues.push(issue("FEATURE_PROPERTIES_REQUIRED", `${path}.properties`, "Feature properties must be an object."));
      }
      validateGeometry(feature.geometry, `${path}.geometry`, issues);
    });
  }

  return {
    status: issues.length === 0 ? "ready_for_spatial_validation" : "blocked",
    issues
  };
}
