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
