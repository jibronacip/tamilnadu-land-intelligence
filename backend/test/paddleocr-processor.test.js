import test from "node:test";
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import { Readable } from "node:stream";
import { createPaddleOcrProcessor } from "../src/ocr/paddleocr-processor.js";

test("PaddleOCR adapter stages source privately and uploads bounded derivatives", async () => {
  const root = await mkdtemp(path.join(os.tmpdir(), "tli-ocr-adapter-"));
  const script = path.join(root, "fake-ocr.mjs");
  const derivative = Buffer.from("synthetic-page-image");
  const scriptSource = `
import { mkdir, writeFile } from "node:fs/promises";
import path from "node:path";
const args = process.argv.slice(2);
const get = (name) => args[args.indexOf(name) + 1];
const output = get("--output-dir");
await mkdir(output, { recursive: true });
const image = path.join(output, "page-0001.jpg");
const thumbnail = path.join(output, "page-0001-thumb.jpg");
await writeFile(image, Buffer.from("synthetic-page-image"));
await writeFile(thumbnail, Buffer.from("synthetic-thumbnail"));
await writeFile(path.join(output, "result.json"), JSON.stringify({
  status: "succeeded",
  engine: { name: "paddleocr-pp-ocrv5", version: "3.7.0" },
  configuration: { fixture: true },
  languages: ["ta", "en"],
  pages: [{
    pageNumber: 1, width: 612, height: 792, dimensionUnit: "pdf_point",
    intrinsicRotation: 0, imagePath: image, thumbnailPath: thumbnail, regions: []
  }]
}));
`;
  await writeFile(script, scriptSource);
  const uploaded = [];
  const processor = createPaddleOcrProcessor({
    pythonExecutable: process.execPath,
    scriptPath: script,
    modelCacheRoot: path.join(root, "models")
  });

  try {
    const result = await processor.processDocument({
      job: {
        document_version_id: "b7c1e5b6-9f4e-4e3a-9b83-fc13d5f0a8c1",
        private_storage_key: "quarantine/source",
        detected_media_type: "application/pdf",
        byte_size: Buffer.byteLength("%PDF-1.7 synthetic"),
        sha256: createHash("sha256").update(Buffer.from("%PDF-1.7 synthetic")).digest("hex")
      },
      storage: {
        openReadStream: async () => Readable.from([Buffer.from("%PDF-1.7 synthetic")]),
        async putStream(key, stream) {
          const chunks = [];
          for await (const chunk of stream) chunks.push(Buffer.from(chunk));
          const bytes = Buffer.concat(chunks);
          uploaded.push({ key, bytes });
          return { byteSize: bytes.length, sha256: createHash("sha256").update(bytes).digest("hex") };
        }
      }
    });

    assert.equal(result.engine.version, "3.7.0");
    assert.equal(result.pages.length, 1);
    assert.match(result.pages[0].derivativeStorageKey, /^derivatives\/[a-f0-9-]+\/[a-f0-9-]+\/page-1-jpg$/);
    assert.equal(result.pages[0].derivativeSha256, createHash("sha256").update(derivative).digest("hex"));
    assert.deepEqual(uploaded[0].bytes, derivative);
    assert.ok(result.pages[0].thumbnailStorageKey.startsWith("derivatives/"));
    assert.ok(result.pages[0].thumbnailStorageKey.endsWith("/page-1-thumb-jpg"));
    assert.equal(result.pages[0].thumbnailSha256, createHash("sha256").update(Buffer.from("synthetic-thumbnail")).digest("hex"));
    assert.deepEqual(uploaded[1].bytes, Buffer.from("synthetic-thumbnail"));
    assert.equal(uploaded.length, 2);
  } finally {
    await rm(root, { recursive: true, force: true });
  }
});

test("PaddleOCR adapter removes earlier derivatives when a later upload fails", async () => {
  const root = await mkdtemp(path.join(os.tmpdir(), "tli-ocr-cleanup-"));
  const script = path.join(root, "fake-ocr.mjs");
  await writeFile(script, `
import { mkdir, writeFile } from "node:fs/promises";
import path from "node:path";
const args=process.argv.slice(2); const get=(name)=>args[args.indexOf(name)+1];
const output=get("--output-dir"); await mkdir(output,{recursive:true});
const image=path.join(output,"page.jpg"); const thumb=path.join(output,"thumb.jpg");
await writeFile(image,"page"); await writeFile(thumb,"thumb");
await writeFile(path.join(output,"result.json"),JSON.stringify({status:"succeeded",engine:{name:"paddleocr",version:"test"},languages:["ta","en"],pages:[{pageNumber:1,width:100,height:200,dimensionUnit:"pdf_point",imagePath:image,thumbnailPath:thumb,regions:[]}]}));
`);
  const deleted=[]; let uploads=0;
  const processor=createPaddleOcrProcessor({pythonExecutable:process.execPath,scriptPath:script,modelCacheRoot:path.join(root,"models")});
  try {
    await assert.rejects(processor.processDocument({
      job:{document_version_id:"b7c1e5b6-9f4e-4e3a-9b83-fc13d5f0a8c1",private_storage_key:"sources/test",detected_media_type:"application/pdf",byte_size:Buffer.byteLength("%PDF-test"),sha256:createHash("sha256").update("%PDF-test").digest("hex")},
      storage:{
        openReadStream:async()=>Readable.from([Buffer.from("%PDF-test")]),
        async putStream(key){uploads+=1;if(uploads===2)throw Object.assign(new Error("synthetic storage failure"),{code:"EIO"});return{byteSize:4,sha256:"a".repeat(64)};},
        async deleteObject(key){deleted.push(key);}
      }
    }));
    assert.equal(uploads,2);
    assert.equal(deleted.length,1);
    assert.ok(deleted[0].endsWith("/page-1-jpg"));
  } finally { await rm(root,{recursive:true,force:true}); }
});
