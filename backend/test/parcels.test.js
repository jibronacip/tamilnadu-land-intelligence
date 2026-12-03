import test from "node:test";
import assert from "node:assert/strict";
import pino from "pino";
import request from "supertest";
import { createApp } from "../src/app.js";

const config = { corsOrigins: ["http://localhost:3000"], oidc: null };
const logger = pino({ level: "silent" });
const principal = {
  userId: "6b8c18c0-7b9e-4c1b-8f14-9d67a4d8a8a1",
  preferredLanguage: "en"
};
const authenticate = (req, _res, next) => {
  req.auth = principal;
  next();
};
const caseId = "a6e8c3e1-04e6-49e0-9c4d-1d55d1a4a911";
const parcelId = "bb16f80d-5b6d-4d75-8e82-cff1f8c0d21a";

function appWith(pool) {
  return createApp({ config, pool, logger, authenticate });
}

test("parcel creation preserves source identifiers and commits all writes atomically", async () => {
  const statements = [];
  const client = {
    query: async (sql, values = []) => {
      statements.push({ sql, values });
      if (sql.includes("SELECT cm.role")) {
        return { rowCount: 1, rows: [{ role: "owner" }] };
      }
      if (sql.includes("INSERT INTO app.parcels")) {
        return { rows: [{
          id: parcelId,
          caseId,
          localityType: "rural",
          district: "Villupuram",
          taluk: "Gingee",
          revenueVillage: "Example Village",
          town: null,
          ward: null,
          block: null,
          description: null,
          createdAt: "2026-12-03T00:00:00Z"
        }] };
      }
      if (sql.includes("INSERT INTO app.parcel_identifiers")) {
        return { rows: [{
          id: "identifier-1",
          system: values[1],
          rawValue: values[2],
          normalizedValue: values[3],
          validFrom: values[4],
          validTo: values[5]
        }] };
      }
      return { rows: [], rowCount: 1 };
    },
    release: () => {}
  };
  const response = await request(appWith({ connect: async () => client }))
    .post(`/api/v1/cases/${caseId}/parcels`)
    .send({
      localityType: "rural",
      district: "Villupuram",
      taluk: "Gingee",
      revenueVillage: "Example Village",
      identifiers: [
        { system: "survey_number", rawValue: " 142/3A " },
        { system: "old_survey_number", rawValue: "Old-142" }
      ]
    });

  assert.equal(response.status, 201);
  assert.equal(response.body.data.identifiers[0].rawValue, " 142/3A ");
  assert.deepEqual(statements.map((entry) => entry.sql.trim().split(/\s+/)[0]), [
    "BEGIN", "SELECT", "INSERT", "INSERT", "INSERT", "INSERT", "COMMIT"
  ]);
  const identifierInsert = statements.find((entry) => entry.sql.includes("parcel_identifiers"));
  assert.equal(identifierInsert.values[2], " 142/3A ");
  assert.match(statements[5].sql, /audit_events/);
});

test("reviewer role cannot create or modify parcel records", async () => {
  const statements = [];
  const client = {
    query: async (sql) => {
      statements.push(sql);
      if (sql.includes("SELECT cm.role")) {
        return { rowCount: 1, rows: [{ role: "reviewer" }] };
      }
      return { rows: [], rowCount: 1 };
    },
    release: () => {}
  };
  const response = await request(appWith({ connect: async () => client }))
    .post(`/api/v1/cases/${caseId}/parcels`)
    .send({ localityType: "urban", town: "Tambaram" });

  assert.equal(response.status, 403);
  assert.equal(response.body.error.code, "FORBIDDEN");
  assert.equal(statements.some((sql) => sql.includes("INSERT INTO app.parcels")), false);
  assert.equal(statements.at(-1), "ROLLBACK");
});

test("parcel creation rejects duplicate identifiers before database access", async () => {
  const pool = {
    connect: async () => {
      throw new Error("Database must not be reached for invalid input");
    }
  };
  const response = await request(appWith(pool))
    .post(`/api/v1/cases/${caseId}/parcels`)
    .send({
      identifiers: [
        { system: "survey_number", rawValue: "12/4" },
        { system: "survey_number", rawValue: "12/4" }
      ]
    });
  assert.equal(response.status, 400);
  assert.equal(response.body.error.code, "VALIDATION_ERROR");
});

test("parcel listing is scoped to case membership and returns no unrelated records", async () => {
  let query;
  const pool = {
    query: async (...args) => {
      query = args;
      return { rows: [{ id: parcelId, caseId, identifiers: [] }] };
    }
  };
  const response = await request(appWith(pool))
    .get(`/api/v1/cases/${caseId}/parcels`);

  assert.equal(response.status, 200);
  assert.equal(response.body.data[0].id, parcelId);
  assert.deepEqual(query[1], [caseId, principal.userId]);
  assert.match(query[0], /cm\.user_id = \$2/);
  assert.match(query[0], /p\.case_id = \$1/);
});

test("parcel detail returns not found for a non-member or parcel outside the case", async () => {
  const pool = { query: async () => ({ rows: [], rowCount: 0 }) };
  const response = await request(appWith(pool))
    .get(`/api/v1/cases/${caseId}/parcels/${parcelId}`);
  assert.equal(response.status, 404);
  assert.equal(response.body.error.code, "NOT_FOUND");
});

test("parcel routes fail closed when authentication is not configured", async () => {
  const response = await request(createApp({
    config,
    pool: { query: async () => ({ rows: [] }) },
    logger
  })).get(`/api/v1/cases/${caseId}/parcels`);
  assert.equal(response.status, 503);
  assert.equal(response.body.error.code, "AUTHENTICATION_NOT_CONFIGURED");
});
