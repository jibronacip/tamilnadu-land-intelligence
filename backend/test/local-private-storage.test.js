import test from "node:test";
import assert from "node:assert/strict";
import { mkdtemp, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import path from "node:path";
import { Readable } from "node:stream";
import { createLocalPrivateStorage } from "../src/storage/local-private-storage.js";

test("local storage inventory paginates private objects by key", async () => {
  const root = await mkdtemp(path.join(tmpdir(), "tli-storage-"));
  const storage = createLocalPrivateStorage({ root });
  try {
    await storage.putStream("quarantine/b", Readable.from([Buffer.from("b")]));
    await storage.putStream("quarantine/a", Readable.from([Buffer.from("a")]));
    await storage.putStream("derivatives/page-1", Readable.from([Buffer.from("page")]));
    await storage.putStream("sources/tn-land-eservices/source-1", Readable.from([Buffer.from("official")]));
    const sourceInventory = await storage.listObjects({ prefix: "sources/" });
    assert.equal(sourceInventory.objects[0].key, "sources/tn-land-eservices/source-1");
    const first = await storage.listObjects({ prefix: "quarantine/", maxKeys: 1 });
    assert.equal(first.objects.length, 1);
    assert.equal(first.objects[0].key, "quarantine/a");
    assert.equal(first.nextToken, "quarantine/a");
    const second = await storage.listObjects({
      prefix: "quarantine/",
      continuationToken: first.nextToken,
      maxKeys: 1
    });
    assert.equal(second.objects[0].key, "quarantine/b");
    assert.equal(second.nextToken, null);
  } finally {
    await rm(root, { recursive: true, force: true });
  }
});

test("local storage inventory rejects unsupported prefixes", async () => {
  const root = await mkdtemp(path.join(tmpdir(), "tli-storage-"));
  try {
    const storage = createLocalPrivateStorage({ root });
    await assert.rejects(storage.listObjects({ prefix: "public/" }), /Unsupported private storage inventory prefix/);
    assert.equal((await storage.listObjects({ prefix: "sources/" })).objects.length, 0);
  } finally {
    await rm(root, { recursive: true, force: true });
  }
});
