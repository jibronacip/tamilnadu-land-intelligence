import test from "node:test";
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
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
           'field_review_events_immutable',
           'natham_investigations_delete_guard',
           'natham_investigation_revisions_immutable',
           'natham_investigation_field_sources_immutable'
         )`
    );
    assert.deepEqual(
      triggers.rows.map((row) => row.tgname).sort(),
      [
        "field_review_events_immutable",
        "natham_investigation_field_sources_immutable",
        "natham_investigation_revisions_immutable",
        "natham_investigations_delete_guard",
        "spatial_validation_reports_immutable",
        "spatial_validation_review_events_immutable"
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

test("Natham source field links are immutable, pair-bound and cascade with source document deletion", {
  skip: !databaseUrl && "Set SPATIAL_TEST_DATABASE_URL and apply migrations to run database immutability tests"
}, async () => {
  const client = new pg.Client({ connectionString: databaseUrl });
  await client.connect();

  const ids = {
    user: randomUUID(),
    case: randomUUID(),
    document: randomUUID(),
    version: randomUUID(),
    page: randomUUID(),
    run: randomUUID(),
    field: randomUUID(),
    secondField: randomUUID(),
    thirdField: randomUUID(),
    review: randomUUID(),
    secondReview: randomUUID(),
    investigation: randomUUID()
  };

  try {
    await client.query("BEGIN");
    await client.query(
      "INSERT INTO app.users (id, auth_issuer, auth_subject) VALUES ($1, $2, $3)",
      [ids.user, "https://synthetic.invalid", randomUUID()]
    );
    await client.query(
      "INSERT INTO app.cases (id, owner_user_id, title) VALUES ($1, $2, $3)",
      [ids.case, ids.user, "Synthetic source-link test"]
    );
    await client.query(
      "INSERT INTO app.documents (id, case_id, uploaded_by) VALUES ($1, $2, $3)",
      [ids.document, ids.case, ids.user]
    );
    await client.query(
      `INSERT INTO app.document_versions
         (id, document_id, version_number, original_filename,
          detected_media_type, byte_size, sha256, private_storage_key,
          malware_scan_status, lifecycle_status)
       VALUES ($1, $2, 1, 'synthetic.pdf', 'application/pdf', 5, $3, $4, 'clean', 'available')`,
      [ids.version, ids.document, "a".repeat(64), `quarantine/${ids.version}`]
    );
    await client.query(
      `INSERT INTO app.document_pages
         (id, document_version_id, page_number, source_width, source_height, dimension_unit)
       VALUES ($1, $2, 1, 595, 842, 'pdf_point')`,
      [ids.page, ids.version]
    );
    await client.query(
      `INSERT INTO app.extraction_runs
         (id, document_version_id, engine_name, engine_version, status)
       VALUES ($1, $2, 'synthetic-test', '1.0', 'succeeded')`,
      [ids.run, ids.version]
    );
    await client.query(
      `INSERT INTO app.field_extractions
         (id, extraction_run_id, document_page_id, field_key, raw_text)
       VALUES ($1, $2, $3, 'survey_number', '142/3A'),
              ($4, $2, $3, 'owner_name', 'Synthetic holder'),
              ($5, $2, $3, 'document_date', '2026-12-06')`,
      [ids.field, ids.run, ids.page, ids.secondField, ids.thirdField]
    );
    await client.query(
      `INSERT INTO app.field_review_events
         (id, field_extraction_id, reviewer_user_id, action)
       VALUES ($1, $2, $3, 'confirmed'),
              ($4, $5, $3, 'confirmed')`,
      [ids.review, ids.field, ids.user, ids.secondReview, ids.secondField]
    );
    await client.query("SAVEPOINT review_update");
    await assert.rejects(
      client.query(
        "UPDATE app.field_review_events SET reason = 'mutated' WHERE id = $1",
        [ids.review]
      ),
      /immutable/
    );
    await client.query("ROLLBACK TO SAVEPOINT review_update");
    await client.query("RELEASE SAVEPOINT review_update");

    await client.query("SAVEPOINT review_delete");
    await assert.rejects(
      client.query("DELETE FROM app.field_review_events WHERE id = $1", [ids.review]),
      /immutable/
    );
    await client.query("ROLLBACK TO SAVEPOINT review_delete");
    await client.query("RELEASE SAVEPOINT review_delete");

    await client.query(
      `INSERT INTO app.natham_investigations
         (id, case_id, created_by, title, issue_code, status, input_snapshot, result_snapshot)
       VALUES ($1, $2, $3, 'Synthetic investigation', 'record_access',
               'evidence_collection', '{}'::jsonb, '{}'::jsonb)`,
      [ids.investigation, ids.case, ids.user]
    );
    await client.query(
      `INSERT INTO app.natham_investigation_revisions
         (investigation_id, revision, actor_user_id, input_snapshot, result_snapshot)
       VALUES ($1, 1, $2, '{}'::jsonb, '{}'::jsonb)`,
      [ids.investigation, ids.user]
    );
    await client.query(
      `INSERT INTO app.natham_investigation_field_sources
         (investigation_id, revision, field_extraction_id, review_event_id)
       VALUES ($1, 1, $2, $3)`,
      [ids.investigation, ids.field, ids.review]
    );

    await client.query("SAVEPOINT mismatched_review");
    await assert.rejects(
      client.query(
        `INSERT INTO app.natham_investigation_field_sources
           (investigation_id, revision, field_extraction_id, review_event_id)
         VALUES ($1, 1, $2, $3)`,
        [ids.investigation, ids.thirdField, ids.secondReview]
      ),
      /foreign key/i
    );
    await client.query("ROLLBACK TO SAVEPOINT mismatched_review");
    await client.query("RELEASE SAVEPOINT mismatched_review");

    await client.query("SAVEPOINT direct_update");
    await assert.rejects(
      client.query(
        "UPDATE app.natham_investigation_field_sources SET review_event_id = $1 WHERE investigation_id = $2",
        [ids.secondReview, ids.investigation]
      ),
      /immutable/
    );
    await client.query("ROLLBACK TO SAVEPOINT direct_update");
    await client.query("RELEASE SAVEPOINT direct_update");

    await client.query("SAVEPOINT direct_delete");
    await assert.rejects(
      client.query(
        "DELETE FROM app.natham_investigation_field_sources WHERE investigation_id = $1",
        [ids.investigation]
      ),
      /immutable/
    );
    await client.query("ROLLBACK TO SAVEPOINT direct_delete");
    await client.query("RELEASE SAVEPOINT direct_delete");

    await client.query("DELETE FROM app.document_versions WHERE id = $1", [ids.version]);
    const remaining = await client.query(
      "SELECT count(*)::int AS count FROM app.natham_investigation_field_sources WHERE investigation_id = $1",
      [ids.investigation]
    );
    assert.equal(remaining.rows[0].count, 0);
    await client.query("ROLLBACK");
  } catch (error) {
    await client.query("ROLLBACK").catch(() => {});
    throw error;
  } finally {
    await client.end();
  }
});
