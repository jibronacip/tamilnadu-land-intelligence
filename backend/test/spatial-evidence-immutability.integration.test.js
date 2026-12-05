import test from "node:test";
import assert from "node:assert/strict";
import pg from "pg";

const databaseUrl = process.env.SPATIAL_TEST_DATABASE_URL;

test("spatial evidence rows reject direct updates and deletes but allow parent cascades", {
  skip: !databaseUrl && "Set SPATIAL_TEST_DATABASE_URL and apply migrations to run database immutability tests"
}, async () => {
  const client = new pg.Client({ connectionString: databaseUrl });
  await client.connect();

  try {
    const triggers = await client.query(
      `SELECT tgname
       FROM pg_trigger
       WHERE NOT tgisinternal
         AND tgname IN (
           'spatial_validation_reports_immutable',
           'spatial_validation_review_events_immutable',
           'natham_investigations_delete_guard',
           'natham_investigation_revisions_immutable'
         )`
    );
    assert.deepEqual(
      triggers.rows.map((row) => row.tgname).sort(),
      [
        "spatial_validation_reports_immutable",
        "spatial_validation_review_events_immutable",
        "natham_investigations_delete_guard",
        "natham_investigation_revisions_immutable"
      ]
    );

    await client.query(`
      CREATE TEMP TABLE spatial_evidence_parent (
        id integer PRIMARY KEY
      ) ON COMMIT PRESERVE ROWS;
      CREATE TEMP TABLE spatial_evidence_child (
        id integer PRIMARY KEY,
        parent_id integer NOT NULL REFERENCES spatial_evidence_parent(id) ON DELETE CASCADE,
        note text NOT NULL
      ) ON COMMIT PRESERVE ROWS;
      CREATE TRIGGER spatial_evidence_child_immutable
        BEFORE UPDATE OR DELETE ON spatial_evidence_child
        FOR EACH ROW EXECUTE FUNCTION app.prevent_spatial_evidence_mutation();
      INSERT INTO spatial_evidence_parent (id) VALUES (1);
      INSERT INTO spatial_evidence_child (id, parent_id, note) VALUES (1, 1, 'evidence');
    `);

    await assert.rejects(
      client.query("UPDATE spatial_evidence_child SET note = 'changed' WHERE id = 1"),
      /immutable/
    );
    await assert.rejects(
      client.query("DELETE FROM spatial_evidence_child WHERE id = 1"),
      /immutable/
    );

    await client.query("DELETE FROM spatial_evidence_parent WHERE id = 1");
    const remaining = await client.query("SELECT count(*)::int AS count FROM spatial_evidence_child");
    assert.equal(remaining.rows[0].count, 0);
  } finally {
    await client.end();
  }
});
