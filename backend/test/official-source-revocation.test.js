import test from "node:test";
import assert from "node:assert/strict";
import { revokeOfficialSourcePermission } from "../src/official-sources/revocation.js";

const actor = "00000000-0000-4000-8000-000000000001";
const versionId = "00000000-0000-4000-8000-000000000002";
const documents = [
  { id: "00000000-0000-4000-8000-000000000003" },
  { id: "00000000-0000-4000-8000-000000000004" }
];

function fakePool({ latestDecision = "approved", documentRows = documents } = {}) {
  const statements = [];
  const client = {
    async query(sql, values = []) {
      statements.push({ sql, values });
      if (sql === "BEGIN" || sql === "COMMIT" || sql === "ROLLBACK") {
        return { rowCount: 0, rows: [] };
      }
      if (sql.includes("SELECT version.id AS")) {
        return { rowCount: 1, rows: [{ sourceVersionId: versionId }] };
      }
      if (sql.includes("SELECT permission.id, permission.decision")) {
        return { rowCount: 1, rows: [{ id: "permission-1", decision: latestDecision }] };
      }
      if (sql.includes("SELECT id FROM app.official_source_documents")) {
        return { rowCount: documentRows.length, rows: documentRows };
      }
      return { rowCount: 1, rows: [] };
    },
    release() {}
  };
  return { pool: { connect: async () => client }, statements };
}

const input = {
  sourceId: "tn-land-eservices",
  sourceVersionNumber: 1,
  actorUserId: actor,
  revocationReference: "PUBLISHER-REVOCATION-17",
  revocationIssuer: "Tamil Nadu e-Sevai publisher",
  revocationEvidenceSha256: "c".repeat(64),
  reason: "Publisher withdrew the storage permission."
};

test("revocation appends a denied-scope decision and queues every stored document", async () => {
  const { pool, statements } = fakePool();
  const result = await revokeOfficialSourcePermission({ pool, ...input });
  assert.deepEqual(result, {
    sourceId: input.sourceId,
    sourceVersionNumber: 1,
    permissionDecision: "revoked",
    documentsQueuedForDeletion: 2
  });
  const permission = statements.find((entry) =>
    entry.sql.includes("INSERT INTO app.official_source_permissions")
  );
  assert.ok(permission);
  assert.match(permission.sql, /'revoked'/);
  assert.deepEqual(permission.values.slice(1, 5), [
    input.revocationReference, input.revocationIssuer,
    input.revocationEvidenceSha256, actor
  ]);
  assert.equal(permission.values.slice(0, 1)[0], versionId);
  assert.equal(statements.filter((entry) =>
    entry.sql.includes("INSERT INTO app.official_source_deletion_jobs")
  ).length, 2);
  assert.equal(statements.filter((entry) =>
    entry.sql.includes("UPDATE app.official_source_processing_outbox") &&
    entry.sql.includes("PERMISSION_REVOKED")
  ).length, 2);
  assert.equal(statements.filter((entry) =>
    entry.sql.includes("UPDATE app.official_source_extraction_outbox") &&
    entry.sql.includes("PERMISSION_REVOKED")
  ).length, 2);
  assert.equal(statements.filter((entry) =>
    entry.sql.includes("'deletion_requested'")
  ).length, 2);
  assert.equal(statements.at(-1).sql, "COMMIT");
});

test("revocation refuses an already revoked source version", async () => {
  const { pool, statements } = fakePool({ latestDecision: "revoked" });
  await assert.rejects(
    revokeOfficialSourcePermission({ pool, ...input }),
    (error) => error.code === "SOURCE_PERMISSION_ALREADY_REVOKED"
  );
  assert.equal(statements.some((entry) =>
    entry.sql.includes("INSERT INTO app.official_source_permissions")
  ), false);
  assert.equal(statements.at(-1).sql, "ROLLBACK");
});

test("revocation refuses unknown source versions", async () => {
  const { pool, statements } = fakePool();
  const clientPool = {
    connect: async () => {
      const client = await pool.connect();
      const query = client.query.bind(client);
      client.query = async (sql, values) => {
        if (sql.includes("SELECT version.id AS")) return { rowCount: 0, rows: [] };
        return query(sql, values);
      };
      return client;
    }
  };
  await assert.rejects(
    revokeOfficialSourcePermission({ pool: clientPool, ...input }),
    (error) => error.code === "SOURCE_VERSION_NOT_FOUND"
  );
  assert.equal(statements.at(-1).sql, "ROLLBACK");
});

test("revocation validates actor and reason before opening a transaction", async () => {
  let connected = false;
  const pool = { connect: async () => { connected = true; throw new Error("unexpected"); } };
  await assert.rejects(
    revokeOfficialSourcePermission({ pool, ...input, actorUserId: "invalid" }),
    (error) => error.code === "INVALID_SOURCE_REVOCATION"
  );
  await assert.rejects(
    revokeOfficialSourcePermission({ pool, ...input, reason: " " }),
    (error) => error.code === "INVALID_SOURCE_REVOCATION"
  );
  await assert.rejects(
    revokeOfficialSourcePermission({ pool, ...input, revocationEvidenceSha256: "bad" }),
    (error) => error.code === "INVALID_SOURCE_REVOCATION"
  );
  assert.equal(connected, false);
});


test("revocation refuses a source version without an active approved permission", async () => {
  const { pool, statements } = fakePool({ latestDecision: "link_only" });
  await assert.rejects(
    revokeOfficialSourcePermission({ pool, ...input }),
    (error) => error.code === "SOURCE_PERMISSION_NOT_ACTIVE"
  );
  assert.equal(statements.some((entry) =>
    entry.sql.includes("INSERT INTO app.official_source_permissions")
  ), false);
  assert.equal(statements.at(-1).sql, "ROLLBACK");
});
