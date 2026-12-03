import { createHash } from "node:crypto";
import { Transform } from "node:stream";
import {
  DeleteObjectCommand,
  GetObjectCommand,
  HeadObjectCommand
} from "@aws-sdk/client-s3";
import { Upload } from "@aws-sdk/lib-storage";

function validateKey(key) {
  if (typeof key !== "string" || !/^[a-zA-Z0-9/_-]+$/.test(key) || key.startsWith("/") || key.includes("..")) {
    throw new Error("Invalid private storage key");
  }
  return key;
}

export function createS3PrivateStorage({ client, bucket, UploadClass = Upload }) {
  if (!client || !bucket) throw new Error("An S3 client and private bucket are required");

  return Object.freeze({
    async close() {
      client.destroy?.();
    },

    async putStream(key, readable) {
      validateKey(key);
      const hash = createHash("sha256");
      let byteSize = 0;
      const verifier = new Transform({
        transform(chunk, _encoding, callback) {
          byteSize += chunk.length;
          hash.update(chunk);
          callback(null, chunk);
        }
      });
      const upload = new UploadClass({
        client,
        params: {
          Bucket: bucket,
          Key: key,
          Body: verifier,
          ContentType: "application/octet-stream"
        },
        queueSize: 2,
        partSize: 5 * 1024 * 1024,
        leavePartsOnError: false
      });
      try {
        const result = await upload.done();
        return Object.freeze({
          byteSize,
          sha256: hash.digest("hex"),
          versionId: result.VersionId ?? null
        });
      } catch (error) {
        verifier.destroy();
        throw error;
      }
    },

    async deleteObject(key) {
      validateKey(key);
      await client.send(new DeleteObjectCommand({ Bucket: bucket, Key: key }));
    },

    async statObject(key) {
      validateKey(key);
      const result = await client.send(new HeadObjectCommand({ Bucket: bucket, Key: key }));
      return Object.freeze({ byteSize: Number(result.ContentLength ?? 0) });
    },

    async openReadStream(key) {
      validateKey(key);
      const result = await client.send(new GetObjectCommand({ Bucket: bucket, Key: key }));
      if (!result.Body || typeof result.Body.pipe !== "function") {
        throw Object.assign(new Error("Object storage returned no readable body"), { code: "STORAGE_EMPTY_BODY" });
      }
      return result.Body;
    }
  });
}
