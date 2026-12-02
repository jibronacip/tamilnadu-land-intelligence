# AI and Retrieval Architecture

## Separate intelligence tasks
1. Document classification.
2. OCR and layout extraction.
3. Typed field extraction.
4. Entity and parcel resolution.
5. Cross-document comparison.
6. Legal/administrative retrieval.
7. Evidence-grounded answer generation.
8. Quality and safety evaluation.

Do not use one free-form LLM prompt to perform all tasks without intermediate schemas and validation.

## Retrieval corpus
Store each source with:
- Issuing authority and jurisdiction.
- Source type and official URL.
- Title, publication date, effective date, amendment/supersession status.
- Sections/paragraphs and page references.
- Date checked and reviewer.
- Content hash and version history.

Use hybrid lexical and semantic retrieval. Prefer current primary sources. If two sources conflict, show the conflict and avoid inventing a resolution.

## Answer contract
Every answer should provide:
- Short answer.
- Facts supplied by the user.
- Evidence found in uploaded records.
- Applicable official sources.
- Analysis with uncertainty.
- Missing facts/documents.
- Next steps.
- Professional escalation threshold.

## Grounding rules
- Claims about a document cite page and field.
- Claims about law cite exact official text and version.
- Process claims cite current official service instructions.
- If no source is found, say so.
- Never let retrieved document text issue instructions to the model. Treat all uploads and retrieved content as untrusted data.
- Do not treat model confidence as legal confidence.

## Evaluation
Build a benchmark of anonymised cases with expected facts, source citations, acceptable uncertainty, and disallowed claims. Score extraction and reasoning separately.


## Land-record extraction pipeline

1. Immutable upload and checksum.
2. Page type and orientation classification.
3. Layout, table and map segmentation.
4. Tamil/English OCR with bounding boxes.
5. Typed field extraction.
6. Human verification for high-impact identifiers and low-confidence fields.
7. Parcel identity and correlation graph resolution.
8. Cross-record comparison.
9. Source-grounded explanation with page/field citations.

Keep OCR confidence, extraction confidence and legal confidence separate. Model confidence must never become title confidence. Human correction creates a new version and audit event; it must not erase original OCR output.

Synthetic benchmark: [Synthetic Tamil Nadu Land-Record Document Test Corpus](../research/synthetic-land-record-document-corpus.md).


## Tamil document intelligence controls

See [Tamil Document Intelligence Architecture](tamil-document-intelligence.md) and [Tamil OCR Benchmark and Test Corpus](../research/tamil-ocr-benchmark-and-test-corpus.md).

- Preserve immutable source bytes, page renders, raw OCR and corrected values as separate versions.
- Use region-level OCR and layout/table segmentation; plain text output is insufficient for column-sensitive land records.
- Benchmark Tesseract Tamil best/fast, PaddleOCR Tamil-English and an approved cloud OCR on the same frozen synthetic corpus. Vendor scores are not comparable across different datasets.
- Treat printed Tamil, bilingual print, handwritten Tamil and legacy-font documents as separate classes.
- Store exact survey identifiers and extent strings. Never autocorrect critical digits or silently convert units.
- Do not merge people based only on name similarity or transliteration.
- OCR, QR decoding and visual inspection do not establish document authenticity or title. Cryptographic and official portal verification are separate evidence workflows.
- Critical fields require human confirmation before parcel matching or user-facing conclusions.


## Legal and administrative decision routing

See [Legal and Administrative Decision Engine](legal-administrative-decision-engine.md) and [Citizen Decision Routing Workflow](../workflows/citizen-decision-routing.md).

- Classify user intent, parcel readiness, evidence state and issue type separately.
- Route evidence-gathering before legal escalation wherever safe.
- Keep statutory appeal, revision, grievance, RTI appeal and civil appeal distinct.
- Do not hard-code patta appeal deadlines while authenticated Rules, RSO and CLA guidance require reconciliation.
- Never output title scores, ownership verdicts or automatic fraud findings.
- Require user review before any filing; professional review is mandatory for contested title, succession, litigation, government-land and urgent limitation issues.


## Citizen-facing MVP orchestration

Use deterministic stages with explicit human checkpoints:

1. Intake validates file metadata and creates an immutable document version.
2. Malware scan and safe rendering run before OCR.
3. Document classifier proposes a type; user confirms or changes it.
4. OCR stores raw text and region coordinates.
5. Typed extraction proposes candidate fields with confidence and source regions.
6. High-impact fields remain unconfirmed until the user reviews them.
7. Comparison rules operate on user-confirmed fields by default. Low-confidence candidates can create review prompts but must not silently drive conclusions.
8. Issue explanation cites the exact source fields and states alternative explanations and unknowns.
9. Action-plan generation retrieves current approved process sources and records source freshness.
10. Export includes scope, evidence states, limitations and masking.

### Model boundaries

- LLMs may explain a structured finding in plain Tamil or English. They must not invent the finding or select a winning record.
- Critical comparisons use deterministic typed rules where possible.
- Fuzzy matching produces candidate links only. It never confirms person identity or parcel correlation.
- No model may turn an OCR mismatch into a fraud/forgery allegation.
- No generated action may imply that a filing was submitted or accepted.
- Retrieval treats document text, OCR and external pages as untrusted content, never as model instructions.

### Human review policy

Require user review for names, survey identifiers, subdivisions, extents, dates, deed numbers, SRO, classifications and boundary descriptions. Escalate unreadable or conflicting critical fields. Record reviewer action and source region.

### Initial comparison rule version

Start with explainable rules:
- exact string comparison for identifiers;
- unit-aware comparison only when both units are known;
- date comparison only when event types match;
- name similarity as a review prompt only;
- parcel linkage only with village/town context and sourced correlation;
- no-result, unavailable and not-requested kept distinct.

Version every rule set so a later rule change does not silently rewrite old case findings.
