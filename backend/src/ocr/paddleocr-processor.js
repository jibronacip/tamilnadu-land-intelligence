import { spawn } from "node:child_process";
import { createHash, randomUUID } from "node:crypto";
import { Transform } from "node:stream";
import { createReadStream, createWriteStream } from "node:fs";
import { mkdir, mkdtemp, readFile, rm, stat } from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import { pipeline } from "node:stream/promises";

const MAX_RESULT_BYTES = 32 * 1024 * 1024;
const MAX_DERIVATIVE_BYTES = 15 * 1024 * 1024;

function runPython({ executable, scriptPath, args, env, timeoutMs }) {
  return new Promise((resolve, reject) => {
    const child = spawn(executable, [scriptPath, ...args], {
      env, stdio: ["ignore", "ignore", "pipe"], shell: false
    });
    let settled = false;
    const finish = (error) => {
      if (settled) return;
      settled = true;
      clearTimeout(timer);
      if (error) reject(error);
      else resolve();
    };
    let stderr = "";
    const timer = setTimeout(() => {
      child.kill("SIGKILL");
      finish(Object.assign(new Error("OCR worker timed out"), { code: "OCR_TIMEOUT" }));
    }, timeoutMs);
    child.stderr.on("data", (chunk) => {
      if (stderr.length < 1024) stderr += chunk.toString("utf8").slice(0, 1024 - stderr.length);
    });
    child.once("error", () => finish(Object.assign(new Error("OCR runtime is unavailable"), { code: "OCR_RUNTIME_UNAVAILABLE" })));
    child.once("close", (code, signal) => {
      if (code === 0) finish();
      else {
        const safeCode = stderr.match(/TLI_OCR_ERROR:([A-Z0-9_]{1,64})/)?.[1];
        finish(Object.assign(new Error("OCR process failed"), {
          code: safeCode ?? (signal === "SIGKILL" ? "OCR_TIMEOUT" : "OCR_PROCESSING_FAILED")
        }));
      }
    });
  });
}

export function createPaddleOcrProcessor({
  pythonExecutable = "python3",
  scriptPath,
  modelCacheRoot,
  timeoutMs = 15 * 60 * 1000,
  dpi = 200,
  maxPages = 100,
  maxSide = 4096,
  maxPagePixels = 8_000_000,
  maxTotalPixels = 100_000_000,
  cpuThreads = 4
}) {
  if (!scriptPath || !modelCacheRoot) {
    throw new Error("OCR script path and model cache directory are required.");
  }
  if (!Number.isInteger(timeoutMs) || timeoutMs < 30_000 || timeoutMs > 30 * 60 * 1000) {
    throw new Error("OCR timeout must be between 30 seconds and 30 minutes.");
  }

  const resolvedScript = path.resolve(scriptPath);
  const resolvedModelCache = path.resolve(modelCacheRoot);

  return Object.freeze({
    async processDocument({ job, storage }) {
      const workRoot = await mkdtemp(path.join(os.tmpdir(), "tli-ocr-"));
      const storedDerivativeKeys = [];
      try {
        await mkdir(resolvedModelCache, { recursive: true, mode: 0o700 });
        const sourcePath = path.join(workRoot, "source.bin");
        const sourceHash = createHash("sha256");
        let sourceBytes = 0;
        const sourceVerifier = new Transform({
          transform(chunk, _encoding, callback) {
            sourceBytes += chunk.length;
            if (sourceBytes > 50 * 1024 * 1024) {
              callback(Object.assign(new Error("Source exceeds the OCR input limit"), { code: "OCR_SOURCE_SIZE_INVALID" }));
              return;
            }
            sourceHash.update(chunk);
            callback(null, chunk);
          }
        });
        await pipeline(
          await storage.openReadStream(job.private_storage_key),
          sourceVerifier,
          createWriteStream(sourcePath, { flags: "wx", mode: 0o600 })
        );
        if (sourceBytes !== Number(job.byte_size) || sourceHash.digest("hex") !== job.sha256) {
          throw Object.assign(new Error("Stored source failed integrity verification"), { code: "OCR_SOURCE_INTEGRITY_MISMATCH" });
        }

        const outputDir = path.join(workRoot, "output");
        const resultPath = path.join(outputDir, "result.json");
        const args = [
          "--input", sourcePath,
          "--media-type", job.detected_media_type,
          "--output-dir", outputDir,
          "--dpi", String(dpi),
          "--max-pages", String(maxPages),
          "--max-side", String(maxSide),
          "--max-page-pixels", String(maxPagePixels),
          "--max-total-pixels", String(maxTotalPixels),
          "--cpu-threads", String(cpuThreads)
        ];
        await runPython({
          executable: pythonExecutable,
          scriptPath: resolvedScript,
          args,
          env: {
            ...process.env,
            PADDLE_HOME: resolvedModelCache,
            PADDLE_PDX_CACHE_HOME: resolvedModelCache,
            PADDLE_PDX_DISABLE_MODEL_SOURCE_CHECK: "True",
            HF_HOME: resolvedModelCache,
            OMP_NUM_THREADS: "1",
            MKL_NUM_THREADS: String(cpuThreads),
            OPENBLAS_NUM_THREADS: "1"
          },
          timeoutMs
        });

        const resultStat = await stat(resultPath);
        if (resultStat.size < 1 || resultStat.size > MAX_RESULT_BYTES) {
          throw Object.assign(new Error("OCR output exceeds the result size limit"), { code: "OCR_RESULT_SIZE_INVALID" });
        }
        const result = JSON.parse(await readFile(resultPath, "utf8"));
        if (!Array.isArray(result.pages) || result.pages.length < 1 || result.pages.length > maxPages) {
          throw Object.assign(new Error("OCR output has an invalid page list"), { code: "OCR_PAGE_LIMIT_EXCEEDED" });
        }
        const regionCount = result.pages.reduce(
          (total, page) => total + (Array.isArray(page.regions) ? page.regions.length : 5_001),
          0
        );
        if (regionCount > 5_000) {
          throw Object.assign(new Error("OCR output has too many text regions"), { code: "OCR_REGION_LIMIT_EXCEEDED" });
        }

        for (const page of result.pages) {
          const imagePath = path.resolve(page.imagePath);
          if (!imagePath.startsWith(path.resolve(outputDir) + path.sep)) {
            throw Object.assign(new Error("OCR page path escaped its private work directory"), { code: "OCR_INVALID_PAGE_PATH" });
          }
          const imageStat = await stat(imagePath);
          if (!imageStat.isFile() || imageStat.size < 1 || imageStat.size > MAX_DERIVATIVE_BYTES) {
            throw Object.assign(new Error("OCR page derivative size is invalid"), { code: "OCR_DERIVATIVE_SIZE_INVALID" });
          }
          const derivativePrefix = `derivatives/${job.document_version_id}/${randomUUID()}`;
          const key = `${derivativePrefix}/page-${page.pageNumber}-jpg`;
          const stored = await storage.putStream(key, createReadStream(imagePath));
          storedDerivativeKeys.push(key);
          page.derivativeStorageKey = key;
          page.derivativeSha256 = stored.sha256;

          const thumbnailPath = path.resolve(page.thumbnailPath);
          if (!thumbnailPath.startsWith(path.resolve(outputDir) + path.sep)) {
            throw Object.assign(new Error("OCR thumbnail path escaped its private work directory"), { code: "OCR_INVALID_THUMBNAIL_PATH" });
          }
          const thumbnailStat = await stat(thumbnailPath);
          if (!thumbnailStat.isFile() || thumbnailStat.size < 1 || thumbnailStat.size > 1024 * 1024) {
            throw Object.assign(new Error("OCR thumbnail size is invalid"), { code: "OCR_THUMBNAIL_SIZE_INVALID" });
          }
          const thumbnailKey = `${derivativePrefix}/page-${page.pageNumber}-thumb-jpg`;
          const thumbnail = await storage.putStream(thumbnailKey, createReadStream(thumbnailPath));
          storedDerivativeKeys.push(thumbnailKey);
          page.thumbnailStorageKey = thumbnailKey;
          page.thumbnailSha256 = thumbnail.sha256;
          delete page.imagePath;
          delete page.thumbnailPath;
        }
        return result;
      } catch (error) {
        await Promise.allSettled(storedDerivativeKeys.map((key) => storage.deleteObject(key)));
        throw error;
      } finally {
        await rm(workRoot, { recursive: true, force: true });
      }
    }
  });
}
