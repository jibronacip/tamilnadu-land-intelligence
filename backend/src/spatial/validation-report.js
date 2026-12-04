const REPORT_SCHEMA_VERSION = "1.0.0";

function optionalText(value) {
  return typeof value === "string" && value.trim() !== "" ? value : null;
}

function validSha256(value) {
  return typeof value === "string" && /^[a-f0-9]{64}$/.test(value);
}

/**
 * Builds a geometry-free, machine-readable validation report.
 * The report records validation evidence only, not cadastral authority,
 * positional accuracy, ownership, title, or legal boundary conclusions.
 */
export function buildSpatialValidationReport({
  manifest,
  sourceSha256,
  preflight,
  topology = null,
  generatedAt = new Date().toISOString()
}) {
  if (!validSha256(sourceSha256)) {
    throw new TypeError("A lowercase SHA-256 source checksum is required.");
  }
  if (!preflight || !["ready_for_spatial_validation", "blocked"].includes(preflight.status) ||
      !Array.isArray(preflight.issues)) {
    throw new TypeError("A valid preflight result is required.");
  }
  if (typeof generatedAt !== "string" || !Number.isFinite(Date.parse(generatedAt))) {
    throw new TypeError("generatedAt must be a valid timestamp.");
  }
  if (preflight.status === "ready_for_spatial_validation" &&
      (!topology || !Array.isArray(topology.results))) {
    throw new TypeError("A topology result is required after successful preflight.");
  }
  if (preflight.status === "blocked" && topology !== null) {
    throw new TypeError("Topology results must not be supplied when preflight is blocked.");
  }

  const source = manifest && typeof manifest === "object" && !Array.isArray(manifest)
    ? manifest : {};
  const features = topology?.results.map((item) => ({
    featureId: String(item.featureId),
    status: item.status,
    geometryType: item.geometryType ?? null,
    srid: item.srid ?? null,
    isEmpty: item.isEmpty ?? null,
    reason: item.reason ?? null,
    reviewState: item.status === "invalid" ? "pending_review" : "not_required"
  })) ?? [];

  const validCount = features.filter((item) => item.status === "valid").length;
  const invalidCount = features.length - validCount;

  return {
    schemaVersion: REPORT_SCHEMA_VERSION,
    reportType: "spatial-geometry-validation",
    generatedAt,
    dataset: {
      datasetId: optionalText(source.datasetId),
      sourceType: optionalText(source.sourceType),
      sourceTitle: optionalText(source.sourceTitle),
      sourceAuthority: optionalText(source.sourceAuthority),
      accessedAt: optionalText(source.accessedAt),
      sourceCrs: optionalText(source.sourceCrs),
      sourceSha256,
      approvalReference: optionalText(source.approvalReference)
    },
    outcome: preflight.status === "blocked"
      ? "blocked"
      : invalidCount > 0 ? "review_required" : "valid",
    stage: preflight.status === "blocked" ? "preflight" : "topology",
    counts: {
      totalFeatures: features.length,
      valid: validCount,
      invalid: invalidCount,
      preflightIssues: preflight.issues.length
    },
    preflightIssues: preflight.issues,
    features,
    limitations: [
      "This report records structural and 2D topology checks only.",
      "It does not establish positional accuracy, cadastral authority, ownership, title, or legal boundaries.",
      "Invalid geometries require human review. No automatic geometry repair was performed.",
      "Source geometry is intentionally excluded from this report."
    ]
  };
}
