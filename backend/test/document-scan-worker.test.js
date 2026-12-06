import test from "node:test";
import assert from "node:assert/strict";
import net from "node:net";
import { once } from "node:events";
import { Readable } from "node:stream";
import { createClamAvScanner } from "../src/scanning/clamav-scanner.js";
import { processNextDocumentScanJob } from "../src/workers/document-scan-worker.js";

const job = {
  id: "e51c4c4d-8d0a-4f90-8ad7-8e5e3a6a4a11",
  case_id: "a6e8c3e1-04e6-49e0-9c4d-1d55d1a4a911",
  document_version_id: "b7c1e5b6-9f4e-4e3a-9b83-fc13d5f0a8c1",
  private_storage_key: "quarantine/test-file",
  attempt_count: 0
};

function fakePool({ hasJob = true } = {}) {
  const statements = [];
  const client = {
    async query(sql, values = []) {
      statements.push({ sql, values });
      if (sql.includes("SELECT outbox.id")) return hasJob ? { rowCount: 1, rows: [job] } : { rowCount: 0, rows: [] };
      if (sql.includes("RETURNING lease_token")) return { rowCount: 1, rows: [{ lease_token: "lease-token-1" }] };
      if (sql.includes("SELECT status, lease_token FROM app.document_processing_outbox")) return { rowCount: 1, rows: [{ status: "processing", lease_token: "lease-token-1" }] };
      return { rowCount: 1, rows: [] };
    },
    release() {}
  };
  return { pool: { connect: async () => client }, statements };
}

test("ClamAV scanner streams framed chunks and recognises a clean response", async () => {
  const server = net.createServer((socket) => {
    let buffer = Buffer.alloc(0);
    socket.on("data", (chunk) => {
      buffer = Buffer.concat([buffer, chunk]);
      const command = Buffer.from("zINSTREAM\0");
      if (buffer.length < command.length || !buffer.subarray(0, command.length).equals(command)) return;
      let offset = command.length;
      while (buffer.length >= offset + 4) {
        const length = buffer.readUInt32BE(offset);
        offset += 4;
        if (length === 0) {
          socket.write(Buffer.from("stream: OK\0"));
          return;
        }
        if (buffer.length < offset + length) return;
        offset += length;
      }
    });
  });
  server.listen(0, "127.0.0.1");
  await once(server, "listening");
  try {
    const address = server.address();
    const scanner = createClamAvScanner({ host: "127.0.0.1", port: address.port, timeoutMs: 2_000 });
    const result = await scanner.scanStream(Readable.from([Buffer.from("chunk-a"), Buffer.from("chunk-b")]));
    assert.deepEqual(result, { status: "clean" });
  } finally {
    server.close();
    await once(server, "close");
  }
});

test("worker makes a clean document available and completes its outbox event", async () => {
  const { pool, statements } = fakePool();
  let openedKey;
  const result = await processNextDocumentScanJob({
    pool,
    storage: { openReadStream: async (key) => { openedKey = key; return Readable.from([Buffer.from("private")]); } },
    scanner: { scanStream: async () => ({ status: "clean" }) },
    logger: { info() {}, warn() {} }
  });
  assert.equal(result, true);
  assert.equal(openedKey, job.private_storage_key);
  const claim = statements.find((entry) => entry.sql.includes("SELECT outbox.id"));
  assert.match(claim.sql, /locked_at < now\(\) - interval '10 minutes'/);
  assert.equal(statements.some((entry) => entry.sql.includes("malware_scan_status = $1") && entry.values[0] === "clean"), true);
  assert.equal(statements.some((entry) => entry.sql.includes("SET status = 'completed'")), true);
  assert.equal(statements.some((entry) => entry.values.includes("document.scan_clean")), true);
  const ocrEnqueue = statements.find((entry) => entry.sql.includes("process_document_ocr"));
  assert.ok(ocrEnqueue, "clean scan must enqueue OCR in the same transaction");
});

test("worker rejects infected documents and never makes them available", async () => {
  const { pool, statements } = fakePool();
  await processNextDocumentScanJob({
    pool,
    storage: { openReadStream: async () => Readable.from([Buffer.from("infected-fixture")]) },
    scanner: { scanStream: async () => ({ status: "infected" }) },
    logger: { info() {}, warn() {} }
  });
  assert.equal(statements.some((entry) => entry.sql.includes("malware_scan_status = $1") && entry.values[0] === "rejected"), true);
  assert.equal(statements.some((entry) => entry.values.includes("document.scan_rejected")), true);
  assert.equal(statements.some((entry) => entry.sql.includes("process_document_ocr")), false);
});

test("scanner outages leave documents quarantined and schedule a retry", async () => {
  const { pool, statements } = fakePool();
  await processNextDocumentScanJob({
    pool,
    storage: { openReadStream: async () => Readable.from([Buffer.from("private")]) },
    scanner: { scanStream: async () => { throw Object.assign(new Error("offline"), { code: "ECONNREFUSED" }); } },
    logger: { info() {}, warn() {} }
  });
  assert.equal(statements.some((entry) => entry.sql.includes("malware_scan_status = 'error'")), true);
  assert.equal(statements.some((entry) => entry.sql.includes("SET status = 'failed'") && entry.values[1] === "ECONNREFUSED"), true);
});

test("worker returns false when the outbox has no eligible jobs", async () => {
  const { pool } = fakePool({ hasJob: false });
  const processed = await processNextDocumentScanJob({
    pool, storage: {}, scanner: {}, logger: { info() {}, warn() {} }
  });
  assert.equal(processed, false);
});
