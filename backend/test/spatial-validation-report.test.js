import test from "node:test";
import assert from "node:assert/strict";
import { buildSpatialValidationReport } from "../src/spatial/validation-report.js";

const manifest = {
  datasetId: "synthetic-demo",
  sourceType: "synthetic",
  sourceTitle: "Synthetic parcel fixture",
  sourceAuthority: "Project test fixture",
  accessedAt: "2026-12-05T00:00:00Z",
  sourceCrs: "OGC:CRS84"
};
const checksum = "a".repeat(64);
const ready = { status: "ready_for_spatial_validation", issues: [] };

test("report contains provenance, aggregate counts and feature review state without geometry", () => {
  const report = buildSpatialValidationReport({
    manifest,
    sourceSha256: checksum,
    preflight: ready,
    topology: {
      results: [
        { featureId: "parcel-1", status: "valid", geometryType: "ST_Polygon", srid: 4326, isEmpty: false },
        { featureId: "parcel-2", status: "invalid", geometryType: "ST_Polygon", srid: 4326, isEmpty: false, reason: "Self-intersection" }
      ]
    },
    generatedAt: "2026-12-05T01:00:00Z"
  });

  assert.equal(report.schemaVersion, "1.0.0");
  assert.equal(report.outcome, "review_required");
  assert.deepEqual(report.counts, { totalFeatures: 2, valid: 1, invalid: 1, preflightIssues: 0 });
  assert.equal(report.features[1].reviewState, "pending_review");
  assert.equal(report.dataset.sourceSha256, checksum);
  assert.equal(JSON.stringify(report).includes("coordinates"), false);
});

test("blocked preflight produces a report without topology findings", () => {
  const report = buildSpatialValidationReport({
    manifest,
    sourceSha256: checksum,
    preflight: { status: "blocked", issues: [{ code: "RIGHTS_NOT_APPROVED" }] },
    generatedAt: "2026-12-05T01:00:00Z"
  });
  assert.equal(report.outcome, "blocked");
  assert.equal(report.stage, "preflight");
  assert.equal(report.counts.preflightIssues, 1);
  assert.deepEqual(report.features, []);
});

test("report rejects missing source checksum and topology after blocked preflight", () => {
  assert.throws(() => buildSpatialValidationReport({
    manifest, sourceSha256: "bad", preflight: ready,
    topology: { results: [] }
  }), /SHA-256/);
  assert.throws(() => buildSpatialValidationReport({
    manifest, sourceSha256: checksum,
    preflight: { status: "blocked", issues: [] },
    topology: { results: [] }
  }), /must not be supplied/);
});
