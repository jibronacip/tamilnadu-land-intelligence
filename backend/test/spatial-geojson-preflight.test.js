import test from "node:test";
import assert from "node:assert/strict";
import { preflightGeoJsonImport } from "../src/spatial/geojson-preflight.js";

const manifest = {
  datasetId: "synthetic-parcels-v1",
  sourceType: "synthetic",
  sourceTitle: "Synthetic parcel geometry fixture",
  sourceAuthority: "Project-generated test data",
  accessedAt: "2026-12-04T00:00:00.000Z",
  sourceCrs: "OGC:CRS84",
  rights: {
    accessApproved: true,
    commercialUseApproved: true,
    storageApproved: true,
    derivativeCreationApproved: true,
    displayApproved: true
  }
};

const featureCollection = {
  type: "FeatureCollection",
  features: [{
    type: "Feature",
    id: "synthetic-001",
    properties: { fixture: true },
    geometry: {
      type: "Polygon",
      coordinates: [[
        [10, 10],
        [10.001, 10],
        [10.001, 10.001],
        [10, 10.001],
        [10, 10]
      ]]
    }
  }]
};

test("GeoJSON preflight accepts a permitted synthetic polygon fixture", () => {
  const result = preflightGeoJsonImport({ featureCollection, manifest });
  assert.equal(result.status, "ready_for_spatial_validation");
  assert.deepEqual(result.issues, []);
});

test("GeoJSON preflight blocks commercial data without explicit rights", () => {
  const result = preflightGeoJsonImport({
    featureCollection,
    manifest: {
      ...manifest,
      sourceType: "official",
      approvalReference: "pending",
      rights: { ...manifest.rights, commercialUseApproved: false }
    }
  });
  assert.equal(result.status, "blocked");
  assert.ok(result.issues.some((entry) =>
    entry.code === "RIGHTS_NOT_APPROVED" &&
    entry.path === "manifest.rights.commercialUseApproved"
  ));
});

test("GeoJSON preflight requires a written permission reference for official data", () => {
  const result = preflightGeoJsonImport({
    featureCollection,
    manifest: { ...manifest, sourceType: "official" }
  });
  assert.ok(result.issues.some((entry) => entry.code === "APPROVAL_REFERENCE_REQUIRED"));
});

test("GeoJSON preflight rejects unsupported coordinate reference systems", () => {
  const result = preflightGeoJsonImport({
    featureCollection,
    manifest: { ...manifest, sourceCrs: "EPSG:32644" }
  });
  assert.ok(result.issues.some((entry) => entry.code === "UNSUPPORTED_SOURCE_CRS"));
});

test("GeoJSON preflight rejects open polygon rings", () => {
  const result = preflightGeoJsonImport({
    featureCollection: {
      ...featureCollection,
      features: [{
        ...featureCollection.features[0],
        geometry: {
          type: "Polygon",
          coordinates: [[[10, 10], [10.001, 10], [10.001, 10.001], [10, 10.001]]]
        }
      }]
    },
    manifest
  });
  assert.ok(result.issues.some((entry) => entry.code === "OPEN_LINEAR_RING"));
});

test("GeoJSON preflight rejects coordinates outside longitude/latitude ranges", () => {
  const result = preflightGeoJsonImport({
    featureCollection: {
      ...featureCollection,
      features: [{
        ...featureCollection.features[0],
        geometry: {
          type: "Polygon",
          coordinates: [[[181, 10], [181, 11], [179, 11], [179, 10], [181, 10]]]
        }
      }]
    },
    manifest
  });
  assert.ok(result.issues.some((entry) => entry.code === "COORDINATE_OUT_OF_RANGE"));
});

test("GeoJSON preflight rejects legacy CRS metadata and unsupported point geometry", () => {
  const result = preflightGeoJsonImport({
    featureCollection: {
      ...featureCollection,
      crs: { type: "name", properties: { name: "EPSG:4326" } },
      features: [{
        ...featureCollection.features[0],
        geometry: { type: "Point", coordinates: [10, 10] }
      }]
    },
    manifest
  });
  assert.ok(result.issues.some((entry) => entry.code === "LEGACY_CRS_MEMBER"));
  assert.ok(result.issues.some((entry) => entry.code === "UNSUPPORTED_GEOMETRY"));
});
