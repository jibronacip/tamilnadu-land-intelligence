import { S3Client } from "@aws-sdk/client-s3";
import { createLocalPrivateStorage } from "./local-private-storage.js";
import { createS3PrivateStorage } from "./s3-private-storage.js";

export function createPrivateStorage(config) {
  if (config.storage.provider === "disabled") return null;
  if (config.storage.provider === "local") {
    return createLocalPrivateStorage({ root: config.storage.root });
  }
  if (config.storage.provider === "s3") {
    const client = new S3Client({
      region: config.storage.region,
      endpoint: config.storage.endpoint,
      forcePathStyle: config.storage.forcePathStyle,
      objectVersioningSupported: config.storage.objectVersioningSupported,
      credentials: {
        accessKeyId: config.storage.accessKeyId,
        secretAccessKey: config.storage.secretAccessKey
      },
      maxAttempts: 3
    });
    return createS3PrivateStorage({ client, bucket: config.storage.bucket });
  }
  throw new Error("Unsupported private document storage provider");
}
