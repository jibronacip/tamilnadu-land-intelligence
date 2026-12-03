import test from "node:test";
import assert from "node:assert/strict";
import os from "node:os";
import path from "node:path";
import { mkdtemp, readFile, rm } from "node:fs/promises";
import { Readable } from "node:stream";
import { createLocalPrivateStorage } from "../src/storage/local-private-storage.js";

test("private filesystem storage writes and reads opaque object keys", async () => {
  const root = await mkdtemp(path.join(os.tmpdir(), "tli-storage-"));
  try {
    const storage = createLocalPrivateStorage({ root });
    const bytes = Buffer.from("private test fixture");
    const result = await storage.putStream("quarantine/test-object", Readable.from(bytes));
    assert.equal(result.byteSize, bytes.length);
    assert.deepEqual(await readFile(path.join(root, "quarantine/test-object")), bytes);
    assert.equal((await storage.statObject("quarantine/test-object")).byteSize, bytes.length);
    await storage.deleteObject("quarantine/test-object");
    await assert.rejects(readFile(path.join(root, "quarantine/test-object")));
  } finally {
    await rm(root, { recursive: true, force: true });
  }
});

test("private filesystem storage rejects traversal and absolute keys", async () => {
  const root = await mkdtemp(path.join(os.tmpdir(), "tli-storage-"));
  try {
    const storage = createLocalPrivateStorage({ root });
    await assert.rejects(storage.statObject("../outside"), /Invalid private storage key/);
    await assert.rejects(storage.statObject("/etc/passwd"), /Invalid private storage key/);
  } finally {
    await rm(root, { recursive: true, force: true });
  }
});

test("exclusive object creation never deletes an existing object on key collision", async () => {
  const root = await mkdtemp(path.join(os.tmpdir(), "tli-storage-"));
  try {
    const storage = createLocalPrivateStorage({ root });
    const original = Buffer.from("original object");
    await storage.putStream("quarantine/collision", Readable.from(original));
    await assert.rejects(
      storage.putStream("quarantine/collision", Readable.from(Buffer.from("replacement"))),
      /EEXIST/
    );
    assert.deepEqual(await readFile(path.join(root, "quarantine/collision")), original);
  } finally {
    await rm(root, { recursive: true, force: true });
  }
});
