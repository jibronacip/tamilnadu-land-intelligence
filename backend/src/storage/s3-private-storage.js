import { createHash } from "node:crypto";
import { Transform } from "node:stream";
import { pipeline } from "node:stream/promises";
import {
  DeleteObjectCommand,
  DeleteObjectsCommand,
  GetObjectCommand,
  HeadObjectCommand,
  ListObjectVersionsCommand,
  ListObjectsV2Command,
} from "@aws-sdk/client-s3";
import { Upload } from "@aws-sdk/lib-storage";

function validateKey(key) {
  if (typeof key !== "string" || !/^[a-zA-Z0-9/_-]+$/.test(key) || key.startsWith("/") || key.includes("..")) {
    throw new Error("Invalid private storage key");
  }
  return key;
}

export function createS3PrivateStorage({ client, bucket, UploadClass = Upload, objectVersioningSupported = true }) {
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
      const uploadPromise = upload.done();
      const streamPromise = pipeline(readable, verifier);
      try {
        const [result] = await Promise.all([uploadPromise, streamPromise]);
        return Object.freeze({
          byteSize,
          sha256: hash.digest("hex"),
          versionId: result.VersionId ?? null
        });
      } catch (error) {
        verifier.destroy(error);
        readable.destroy?.(error);
        await Promise.allSettled([uploadPromise, streamPromise]);
        throw error;
      }
    },

    async deleteObject(key) {
      validateKey(key);
      if (!objectVersioningSupported) {
        await client.send(new DeleteObjectCommand({ Bucket: bucket, Key: key }));
        return;
      }

      let keyMarker;
      let versionIdMarker;
      do {
        const listed = await client.send(new ListObjectVersionsCommand({
          Bucket: bucket,
          Prefix: key,
          KeyMarker: keyMarker,
          VersionIdMarker: versionIdMarker,
          MaxKeys: 1000
        }));
        const entries = [
          ...(listed.Versions ?? []),
          ...(listed.DeleteMarkers ?? [])
        ].filter((entry) => entry.Key === key && entry.VersionId !== undefined)
          .map((entry) => ({ Key: key, VersionId: entry.VersionId }));
        if (entries.length) {
          const deleted = await client.send(new DeleteObjectsCommand({
            Bucket: bucket,
            Delete: { Objects: entries, Quiet: true }
          }));
          if (deleted.Errors?.length) {
            throw Object.assign(new Error("Object storage did not delete every object version"), { code: "STORAGE_DELETE_PARTIAL" });
          }
        }
        if (!listed.IsTruncated) break;
        if (!listed.NextKeyMarker && !listed.NextVersionIdMarker) {
          throw Object.assign(new Error("Object storage returned an invalid version-list cursor"), { code: "STORAGE_VERSION_CURSOR_INVALID" });
        }
        keyMarker = listed.NextKeyMarker;
        versionIdMarker = listed.NextVersionIdMarker;
      } while (true);

      // No matching version or delete marker means the object is already absent.
    },

    async listObjects({ prefix, continuationToken = null, maxKeys = 500 }) {
      if (!["quarantine/", "derivatives/", "sources/"].includes(prefix)) {
        throw new Error("Unsupported private storage inventory prefix");
      }
      const safeLimit = Math.max(1, Math.min(Number(maxKeys) || 500, 1000));
      let marker = {};
      if (continuationToken) {
        try {
          marker = JSON.parse(continuationToken);
        } catch {
          throw new Error("Invalid private storage inventory cursor");
        }
      }

      if (!objectVersioningSupported) {
        const listed = await client.send(new ListObjectsV2Command({
          Bucket: bucket,
          Prefix: prefix,
          ContinuationToken: marker.continuationToken,
          MaxKeys: safeLimit
        }));
        if (listed.IsTruncated && !listed.NextContinuationToken) {
          throw Object.assign(new Error("Object storage returned an invalid inventory cursor"), { code: "STORAGE_CURSOR_INVALID" });
        }
        const objects = (listed.Contents ?? []).map((entry) => ({
          key: entry.Key,
          lastModified: entry.LastModified ? new Date(entry.LastModified).toISOString() : new Date(0).toISOString(),
          byteSize: Number(entry.Size ?? 0)
        }));
        return Object.freeze({
          objects,
          nextToken: listed.IsTruncated && listed.NextContinuationToken
            ? JSON.stringify({ continuationToken: listed.NextContinuationToken })
            : null
        });
      }

      const listed = await client.send(new ListObjectVersionsCommand({
        Bucket: bucket,
        Prefix: prefix,
        KeyMarker: marker.keyMarker,
        VersionIdMarker: marker.versionIdMarker,
        MaxKeys: safeLimit
      }));
      const latestEntries = [
        ...(listed.Versions ?? []),
        ...(listed.DeleteMarkers ?? [])
      ].filter((entry) => entry.Key?.startsWith(prefix) && entry.IsLatest);
      const objects = latestEntries.map((entry) => ({
        key: entry.Key,
        lastModified: entry.LastModified ? new Date(entry.LastModified).toISOString() : new Date(0).toISOString(),
        byteSize: Number(entry.Size ?? 0)
      }));
      const nextToken = listed.IsTruncated
        ? JSON.stringify({
            keyMarker: listed.NextKeyMarker ?? null,
            versionIdMarker: listed.NextVersionIdMarker ?? null
          })
        : null;
      return Object.freeze({ objects, nextToken });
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
