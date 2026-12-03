import { createHash } from "node:crypto";
import { Transform } from "node:stream";
import { createWriteStream } from "node:fs";
import { chmod, mkdir, rm, stat } from "node:fs/promises";
import path from "node:path";
import { pipeline } from "node:stream/promises";

function resolveObjectPath(root, key) {
  if (typeof key !== "string" || !/^[a-zA-Z0-9/_-]+$/.test(key) || key.startsWith("/") || key.includes("..")) {
    throw new Error("Invalid private storage key");
  }
  const resolvedRoot = path.resolve(root);
  const resolved = path.resolve(resolvedRoot, key);
  if (!resolved.startsWith(resolvedRoot + path.sep)) {
    throw new Error("Private storage key escaped its root");
  }
  return resolved;
}

export function createLocalPrivateStorage({ root }) {
  if (!root) throw new Error("A private storage root is required");
  const resolvedRoot = path.resolve(root);

  return Object.freeze({
    async putStream(key, readable) {
      const destination = resolveObjectPath(resolvedRoot, key);
      await mkdir(resolvedRoot, { recursive: true, mode: 0o700 });
      await chmod(resolvedRoot, 0o700);
      await mkdir(path.dirname(destination), { recursive: true, mode: 0o700 });
      const hash = createHash("sha256");
      const verifier = new Transform({
        transform(chunk, _encoding, callback) {
          hash.update(chunk);
          callback(null, chunk);
        }
      });
      let created = false;
      const output = createWriteStream(destination, { flags: "wx", mode: 0o600 });
      output.once("open", () => { created = true; });
      try {
        await pipeline(readable, verifier, output);
        const details = await stat(destination);
        return Object.freeze({ byteSize: details.size, sha256: hash.digest("hex") });
      } catch (error) {
        if (created) await rm(destination, { force: true }).catch(() => {});
        throw error;
      }
    },

    async deleteObject(key) {
      const destination = resolveObjectPath(resolvedRoot, key);
      await rm(destination, { force: true });
    },

    async statObject(key) {
      const destination = resolveObjectPath(resolvedRoot, key);
      const details = await stat(destination);
      return Object.freeze({ byteSize: details.size });
    },

    async openReadStream(key) {
      const { createReadStream } = await import("node:fs");
      return createReadStream(resolveObjectPath(resolvedRoot, key));
    }
  });
}
