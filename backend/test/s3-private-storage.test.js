import test from "node:test";
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { Readable } from "node:stream";
import {
  DeleteObjectCommand,
  DeleteObjectsCommand,
  GetObjectCommand,
  HeadObjectCommand,
  ListObjectVersionsCommand
} from "@aws-sdk/client-s3";
import { createS3PrivateStorage } from "../src/storage/s3-private-storage.js";

test("S3 adapter streams uploads and returns provider-neutral checksum metadata", async () => {
  let uploadOptions;
  class FakeUpload {
    constructor(options) { uploadOptions = options; }
    async done() {
      for await (const _chunk of uploadOptions.params.Body) { /* consume stream */ }
      return { VersionId: "version-1" };
    }
  }
  const storage = createS3PrivateStorage({
    client: { send: async () => ({}) },
    bucket: "private-documents",
    UploadClass: FakeUpload
  });
  const result = await storage.putStream("quarantine/object-1", Readable.from([Buffer.from("land-record")]));
  assert.equal(uploadOptions.params.Bucket, "private-documents");
  assert.equal(uploadOptions.params.Key, "quarantine/object-1");
  assert.equal(result.byteSize, 11);
  assert.equal(result.sha256, createHash("sha256").update("land-record").digest("hex"));
  assert.equal(result.versionId, "version-1");
});

test("S3 adapter maps head, get and delete operations to bucket-scoped commands", async () => {
  const calls = [];
  const body = Readable.from([Buffer.from("private")]);
  const client = {
    async send(command) {
      calls.push(command);
      if (command instanceof HeadObjectCommand) return { ContentLength: 7 };
      if (command instanceof GetObjectCommand) return { Body: body };
      return {};
    }
  };
  const storage = createS3PrivateStorage({ client, bucket: "private-documents" });
  assert.deepEqual(await storage.statObject("clean/object-2"), { byteSize: 7 });
  assert.equal(await storage.openReadStream("clean/object-2"), body);
  await storage.deleteObject("clean/object-2");
  assert.equal(calls.length, 4);
  assert.ok(calls[0] instanceof HeadObjectCommand);
  assert.ok(calls[1] instanceof GetObjectCommand);
  assert.ok(calls[2] instanceof ListObjectVersionsCommand);
  assert.ok(calls[3] instanceof DeleteObjectCommand);
  assert.ok(calls.every((command) => command.input.Bucket === "private-documents"));
});

test("S3 adapter rejects unsafe object keys before making requests", async () => {
  let calls = 0;
  const storage = createS3PrivateStorage({
    client: { send: async () => { calls += 1; return {}; } },
    bucket: "private-documents"
  });
  await assert.rejects(storage.statObject("../public/file"), /Invalid private storage key/);
  assert.equal(calls, 0);
});

test("S3 deletion purges every matching object version and delete marker", async () => {
  const calls = [];
  let page = 0;
  const client = {
    async send(command) {
      calls.push(command);
      if (command instanceof ListObjectVersionsCommand) {
        page += 1;
        if (page === 1) {
          return {
            Versions: [
              { Key: "quarantine/object-3", VersionId: "v1" },
              { Key: "quarantine/object-30", VersionId: "sibling" },
              { Key: "quarantine/object-3", VersionId: "v2" }
            ],
            DeleteMarkers: [{ Key: "quarantine/object-3", VersionId: "marker-1" }],
            IsTruncated: true,
            NextKeyMarker: "quarantine/object-3",
            NextVersionIdMarker: "v2"
          };
        }
        return {
          Versions: [{ Key: "quarantine/object-3", VersionId: "v3" }],
          IsTruncated: false
        };
      }
      return { Errors: [] };
    }
  };
  const storage = createS3PrivateStorage({ client, bucket: "private-documents" });
  await storage.deleteObject("quarantine/object-3");
  const deletes = calls.filter((command) => command instanceof DeleteObjectsCommand);
  assert.equal(deletes.length, 2);
  assert.deepEqual(
    deletes.flatMap((command) => command.input.Delete.Objects.map((entry) => entry.VersionId)),
    ["v1", "v2", "marker-1", "v3"]
  );
  assert.equal(calls.filter((command) => command instanceof ListObjectVersionsCommand).length, 2);
});
