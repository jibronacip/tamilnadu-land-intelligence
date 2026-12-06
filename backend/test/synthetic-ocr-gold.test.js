import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));

test("synthetic Tamil-English OCR gold manifest is versioned and backed by its fixture", async () => {
  const fixtureDirectory = path.join(here, "fixtures/documents");
  const gold = JSON.parse(await readFile(
    path.join(fixtureDirectory, "synthetic-tamil-record.gold.json"),
    "utf8"
  ));
  const source = await readFile(path.join(fixtureDirectory, gold.source));

  assert.equal(gold.schemaVersion, 1);
  assert.equal(gold.fixtureId, "synthetic-tamil-record-v2");
  assert.ok(source.length > 0);
  assert.equal(gold.expectedRegions.length, 5);
  assert.equal(new Set(gold.expectedRegions).size, gold.expectedRegions.length);
  assert.ok(gold.expectedRegions.some((text) => text.includes("தமிழ்நாடு")));
  assert.ok(gold.expectedRegions.some((text) => text.includes("பட்டா")));
  assert.ok(gold.expectedRegions.some((text) => text.includes("Survey No")));
  assert.match(gold.annotationMethod, /fixture-author transcription/i);
});
