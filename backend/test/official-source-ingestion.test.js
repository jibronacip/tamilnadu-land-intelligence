import test from "node:test";
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { mkdtemp, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import path from "node:path";
import { Readable } from "node:stream";
import {
  ingestOfficialSourceDocument,
  inspectOfficialSourceFile,
  validateOfficialSourceIngestionManifest
} from "../src/official-sources/ingestion.js";

const manifest = {
  sourceId: "tn-land-eservices",
  sourceVersionNumber: 1,
  sourceDocumentUrl: "https://eservices.tn.gov.in/eservicesnew/sample.pdf",
  title: "Synthetic official source scan",
  documentKind: "official_pdf",
  accessMethod: "manual_download",
  permissionReference: "AUTH-2026-001",
  permissionEvidenceSha256: "a".repeat(64),
  acquiredBy: "00000000-0000-4000-8000-000000000001",
  publicationDate: "2026-01-01"
};

function permissionRow(overrides = {}) {
  return {
    sourceId: "tn-land-eservices",
    canonicalUrl: "https://eservices.tn.gov.in/eservicesnew/",
    sourceVersionId: "00000000-0000-4000-8000-000000000002",
    sourceVersionNumber: 1,
    permissionId: "00000000-0000-4000-8000-000000000003",
    decision: "approved",
    permissionReference: "AUTH-2026-001",
    permissionEvidenceSha256: "a".repeat(64),
    allowedStore: true,
    allowedExtract: false,
    allowedDerive: false,
    allowedDisplay: false,
    allowedRedistribute: false,
    automatedAccess: false,
    commercialUse: false,
    validFrom: new Date("2026-01-01T00:00:00.000Z"),
    validUntil: null,
    ...overrides
  };
}

function fakePool({ grant = permissionRow(), permissionCurrent = true } = {}) {
  const statements = [];
  const inserted = {
    id: "00000000-0000-4000-8000-000000000004",
    documentVersionNumber: 1,
    mediaType: "application/pdf",
    byteSize: 18,
    sha256: createHash("sha256").update("%PDF-1.4\nsynthetic").digest("hex"),
    acquiredAt: "2026-12-06T00:00:00.000Z"
  };
  const client = {
    async query(sql, values = []) {
      statements.push({ sql, values });
      if (sql === "BEGIN" || sql === "COMMIT" || sql === "ROLLBACK") {
        return { rowCount: 0, rows: [] };
      }
      if (sql.includes("FROM app.official_sources s")) {
        return { rowCount: 1, rows: [grant] };
      }
      if (sql.includes("CURRENT_DATE")) {
        return {
          rowCount: 1,
          rows: [{ isStarted: permissionCurrent, isCurrent: permissionCurrent }]
        };
      }
      if (sql.includes("MAX(document_version_number)")) {
        return { rowCount: 1, rows: [{ nextVersion: 1 }] };
      }
      if (sql.includes("INSERT INTO app.official_source_documents")) {
        return { rowCount: 1, rows: [inserted] };
      }
      if (sql.includes("INSERT INTO app.official_source_document_events")) {
        return { rowCount: 1, rows: [] };
      }
      return { rowCount: 1, rows: [] };
    },
    release() {}
  };
  return {
    pool: { connect: async () => client },
    statements
  };
}

async function temporaryPdf() {
  const root = await mkdtemp(path.join(tmpdir(), "tli-source-ingestion-"));
  const filePath = path.join(root, "source.bin");
  await writeFile(filePath, Buffer.from("%PDF-1.4\nsynthetic"));
  return { root, filePath };
}

function fakeStorage() {
  const objects = new Map();
  return {
    objects,
    async putStream(key, readable) {
      const chunks = [];
      for await (const chunk of readable) chunks.push(Buffer.from(chunk));
      const bytes = Buffer.concat(chunks);
      objects.set(key, bytes);
      return {
        byteSize: bytes.length,
        sha256: createHash("sha256").update(bytes).digest("hex")
      };
    },
    async deleteObject(key) {
      objects.delete(key);
    }
  };
}

test("manifest requires an exact source version, permission evidence and HTTPS URL", () => {
  assert.equal(validateOfficialSourceIngestionManifest(manifest).ok, true);
  assert.equal(validateOfficialSourceIngestionManifest({
    ...manifest,
    permissionEvidenceSha256: "bad"
  }).code, "INVALID_MANIFEST");
  assert.equal(validateOfficialSourceIngestionManifest({
    ...manifest,
    sourceDocumentUrl: "http://eservices.tn.gov.in/sample.pdf"
  }).code, "UNSAFE_SOURCE_URL");
  assert.equal(validateOfficialSourceIngestionManifest({
    ...manifest,
    sourceDocumentUrl: "https://eservices.tn.gov.in/sample.pdf?token=secret"
  }).code, "UNSAFE_SOURCE_URL");
  assert.equal(validateOfficialSourceIngestionManifest({
    ...manifest,
    unexpected: "field"
  }).code, "INVALID_MANIFEST");
});

test("file type is detected from PDF signature, not filename", async () => {
  const { root, filePath } = await temporaryPdf();
  try {
    assert.deepEqual(await inspectOfficialSourceFile(filePath), {
      byteSize: 18,
      mediaType: "application/pdf"
    });
  } finally {
    await rm(root, { recursive: true, force: true });
  }
});

test("source ingestion refuses link-only permissions before writing private storage", async () => {
  const { root, filePath } = await temporaryPdf();
  const { pool, statements } = fakePool({ grant: permissionRow({ decision: "link_only", allowedStore: false }) });
  const storage = fakeStorage();
  try {
    await assert.rejects(
      ingestOfficialSourceDocument({ pool, storage, manifest, filePath }),
      (error) => error.code === "SOURCE_STORAGE_NOT_PERMITTED"
    );
    assert.equal(storage.objects.size, 0);
    assert.equal(statements.some((entry) => entry.sql === "ROLLBACK"), true);
  } finally {
    await rm(root, { recursive: true, force: true });
  }
});

test("source ingestion rejects a URL outside the registered official origin", async () => {
  const { root, filePath } = await temporaryPdf();
  const { pool } = fakePool();
  const storage = fakeStorage();
  try {
    await assert.rejects(
      ingestOfficialSourceDocument({
        pool,
        storage,
        manifest: { ...manifest, sourceDocumentUrl: "https://mirror.example.test/source.pdf" },
        filePath
      }),
      (error) => error.code === "SOURCE_URL_ORIGIN_MISMATCH"
    );
    assert.equal(storage.objects.size, 0);
  } finally {
    await rm(root, { recursive: true, force: true });
  }
});

test("source ingestion refuses an expired permission before storing bytes", async () => {
  const { root, filePath } = await temporaryPdf();
  const { pool } = fakePool({ permissionCurrent: false });
  const storage = fakeStorage();
  try {
    await assert.rejects(
      ingestOfficialSourceDocument({ pool, storage, manifest, filePath }),
      (error) => error.code === "SOURCE_PERMISSION_EXPIRED"
    );
    assert.equal(storage.objects.size, 0);
  } finally {
    await rm(root, { recursive: true, force: true });
  }
});

test("approved source ingestion stores a private, immutable pending-scan artifact", async () => {
  const { root, filePath } = await temporaryPdf();
  const { pool, statements } = fakePool();
  const storage = fakeStorage();
  try {
    const result = await ingestOfficialSourceDocument({ pool, storage, manifest, filePath });
    assert.equal(result.sourceId, manifest.sourceId);
    assert.equal(result.documentVersionNumber, 1);
    assert.equal(result.scanStatus, "pending");
    assert.equal(result.extractionPermitted, false);
    assert.equal(storage.objects.size, 1);
    const [key] = storage.objects.keys();
    assert.match(key, /^sources\/tn-land-eservices\/[0-9a-f-]{36}$/);
    const event = statements.find((entry) => entry.sql.includes("INSERT INTO app.official_source_document_events"));
    const metadata = JSON.parse(event.values[2]);
    assert.equal(metadata.extractionPermitted, false);
    assert.equal(metadata.scanStatus, "pending");
    assert.equal(metadata.ingestionMode, "manual_file");
    assert.equal(statements.some((entry) => entry.sql.includes("INSERT INTO app.official_source_processing_outbox")), true);
    assert.equal(statements.some((entry) => entry.sql === "COMMIT"), true);
  } finally {
    await rm(root, { recursive: true, force: true });
  }
});

test("failed metadata insertion removes the private object and rolls back", async () => {
  const { root, filePath } = await temporaryPdf();
  const { pool } = fakePool();
  const storage = fakeStorage();
  const failingPool = {
    connect: async () => {
      const client = await pool.connect();
      const query = client.query.bind(client);
      client.query = async (sql, values) => {
        if (sql.includes("INSERT INTO app.official_source_documents")) {
          throw new Error("synthetic database failure");
        }
        return query(sql, values);
      };
      return client;
    }
  };
  try {
    await assert.rejects(
      ingestOfficialSourceDocument({ pool: failingPool, storage, manifest, filePath }),
      /synthetic database failure/
    );
    assert.equal(storage.objects.size, 0);
  } finally {
    await rm(root, { recursive: true, force: true });
  }
});
