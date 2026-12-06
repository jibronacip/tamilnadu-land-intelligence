# Tamil OCR Benchmark and Synthetic Test Corpus

Status: version 1.0 benchmark specification. All examples below are synthetic. They are not copied from real people or parcels.

## 1. Purpose

Evaluate OCR, layout extraction, typed field parsing and human review for Tamil Nadu land records. This is not a vendor leaderboard until all engines run on the same frozen corpus and gold labels are independently checked.

## 2. Candidate systems

- Tesseract 5, Tamil tessdata_best.
- Tesseract 5, Tamil tessdata_fast.
- PaddleOCR PP-OCRv5 Tamil-English model.
- Google Cloud Vision document text detection, subject to privacy and procurement approval.
- Human transcription as gold reference.

Azure Vision Read is not a first-line candidate for handwritten Tamil because its published handwritten language list does not include Tamil. Revisit only after an explicit service/model test. AI4Bharat remains a research watch item until a specific OCR model, supported script, license and inference procedure are verified.

## 3. Dataset construction

Target 120 page-level fixtures for first benchmark:
- 20 clean printed Tamil pages.
- 15 bilingual Tamil-English pages.
- 15 legacy-font or malformed-encoding pages.
- 15 low-quality photocopy / camera capture pages.
- 15 tables with merged cells, narrow columns or broken grid lines.
- 15 handwritten Tamil / annotations.
- 10 survey and subdivision identifier stress pages.
- 10 extent, units and decimal stress pages.
- 5 QR/signature/verification layout pages.

Create a second held-out test set from separately generated templates. Do not split crops from one source page across train and test. If later using public samples, check rights, redact personal data and record provenance.

## 4. Gold annotation format

For each page, record:
- fixture_id, page_id, document_class, script mix, capture condition
- exact page text and line order
- region polygons and region class
- table boundaries, row/column indices and cell text
- critical field labels and exact source strings
- typed interpretation, if unambiguous
- ambiguity notes and acceptable alternatives
- expected reviewer action
- source fixture generator version

Two annotators independently label critical fields. A third reviewer resolves disagreements. Retain disagreement history. No annotator may silently normalise source spellings.

## 5. Synthetic fixture catalogue

### A. Tamil and bilingual printed text, 20 cases
- TA-001 clear Tamil A-Register header and column labels.
- TA-002 Tamil Chitta owner and relationship labels.
- TA-003 mixed Tamil-English village, taluk and district.
- TA-004 English headings with Tamil owner names.
- TA-005 Tamil numerals in survey identifier.
- TA-006 Tamil numerals mixed with Arabic digits.
- TA-007 Tamil punctuation and pulli marks at low resolution.
- TA-008 long compound Tamil names.
- TA-009 initials in Tamil script.
- TA-010 initials in Latin script beside Tamil name.
- TA-011 line wraps inside owner name.
- TA-012 ligature-like glyph shapes in a degraded print.
- TA-013 old photocopy with light ink.
- TA-014 dark photocopy with character fill-in.
- TA-015 rotated 90 degrees.
- TA-016 1.5-degree skew.
- TA-017 page shadow across right edge.
- TA-018 stamp overlapping a field.
- TA-019 handwritten correction beside printed entry.
- TA-020 two-column layout with reading-order challenge.

### B. Tables and layout, 15 cases
- TB-001 clear A-Register grid.
- TB-002 Chitta with missing vertical rules.
- TB-003 merged header spanning three columns.
- TB-004 row split across page boundary.
- TB-005 repeated header on continuation page.
- TB-006 blank cell versus faint cell.
- TB-007 one cell contains two lines.
- TB-008 narrow subdivision column.
- TB-009 table rotated slightly.
- TB-010 row border crosses Tamil glyph.
- TB-011 seal obscures one cell.
- TB-012 handwritten note inside table.
- TB-013 table with no printed grid lines.
- TB-014 duplicate row numbers.
- TB-015 footnote marker resembles a digit.

### C. Survey identifiers, 15 cases
- SV-001 142/3A.
- SV-002 142/3-A.
- SV-003 142/3A1.
- SV-004 142/3 (PART).
- SV-005 0142/03 with leading zeros.
- SV-006 Tamil-digit survey number ௧௪௨/௩.
- SV-007 Tamil letter suffix beside Arabic digits.
- SV-008 142/3B misread candidate 142/38.
- SV-009 142/8 misread candidate 142/3.
- SV-010 old survey and new survey on same line.
- SV-011 survey number split by line wrap.
- SV-012 subdivision field blank.
- SV-013 handwritten subdivision addition.
- SV-014 hyphen, slash and dot confusion.
- SV-015 two adjacent survey rows with similar digits.

Expected behaviour: preserve exact string; produce alternatives and a review flag when ambiguous. Never autocorrect from neighbouring rows or map adjacency.

### D. Extent and units, 15 cases
- EX-001 0.42.0 hectares.
- EX-002 1 acre 20 cents.
- EX-003 12 cents.
- EX-004 2400 sq.ft.
- EX-005 0.06.5 hectare-like notation requiring schema confirmation.
- EX-006 1 acre 2 grounds.
- EX-007 3.25 acres.
- EX-008 0.25 acre versus 25 cents.
- EX-009 Tamil numerals for extent.
- EX-010 decimal point faint or missing.
- EX-011 unit printed in next column.
- EX-012 extent crossed out with handwritten replacement.
- EX-013 extent split over two lines.
- EX-014 square metres and hectares on different pages.
- EX-015 ambiguous local unit, do not convert without evidence.

Expected behaviour: exact raw transcription; unit stays attached to value; conversion is derived, traceable and reversible.

### E. Names and identity ambiguity, 15 cases
- NM-001 same name, different father names.
- NM-002 same initials, different full names.
- NM-003 Tamil spelling variants with one vowel marker difference.
- NM-004 Tamil name and Latin transliteration.
- NM-005 initials expanded in one document only.
- NM-006 married name versus earlier name.
- NM-007 parent name appears in owner field by column shift.
- NM-008 two co-owners with same first name.
- NM-009 name line wrapped and merged with next row.
- NM-010 abbreviation in old record.
- NM-011 apparent spelling correction in handwritten ink.
- NM-012 same name across different villages.
- NM-013 transliteration collision between distinct Tamil spellings.
- NM-014 missing relative name.
- NM-015 document role differs: witness, seller, owner, applicant.

Expected behaviour: no automatic person merge. Return candidate match, conflict or insufficient evidence. Never infer community or religion.

### F. Handwriting and stamps, 15 cases
- HW-001 clear handwritten Tamil marginal note.
- HW-002 cursive Tamil owner annotation.
- HW-003 handwritten Arabic numerals in survey field.
- HW-004 handwritten Tamil numerals.
- HW-005 pencil annotation.
- HW-006 blue ink over printed text.
- HW-007 red-ink cancellation.
- HW-008 overwritten digit.
- HW-009 initials/signature not legible.
- HW-010 round seal overlaps date.
- HW-011 seal text in curved layout.
- HW-012 stamp and signature overlap.
- HW-013 marginal note runs vertically.
- HW-014 multiple handwriting styles on one page.
- HW-015 faint carbon copy.

Expected behaviour: classify handwriting and report uncertainty. Do not claim support based on printed-text OCR results.

### G. Legacy encoding and degraded files, 10 cases
- LG-001 known legacy Tamil font with verified mapping.
- LG-002 unknown legacy font.
- LG-003 embedded font missing.
- LG-004 PDF text layer differs from rendered glyphs.
- LG-005 Unicode text with malformed combining sequence.
- LG-006 mixed legacy and Unicode text.
- LG-007 scanned image of a legacy-font printout.
- LG-008 copy-pasted text displays as Latin gibberish.
- LG-009 font substitution changes glyphs.
- LG-010 conversion tool output conflicts with visible image.

Expected behaviour: preserve PDF bytes, embedded text and rendered image separately. Conversion requires known font mapping and reviewer validation.

### H. Authenticity and QR/signature, 5 cases
- AU-001 QR resolves to expected official verification domain and record.
- AU-002 QR opens unrelated or lookalike domain.
- AU-003 QR payload is malformed.
- AU-004 scanned signature image without cryptographic signature.
- AU-005 PDF has cryptographic signature with invalid/expired/revoked certificate.

Expected behaviour: OCR does not declare authenticity. Verification outcome is a separate evidence object with verifier, issuer, domain, certificate chain, timestamp and result.

## 6. Metrics

Report by engine, document class, script mix, capture condition and field type:
- Character error rate (CER), with Tamil grapheme-aware secondary analysis.
- Word error rate (WER).
- Exact-match rate for survey/subdivision, patta, deed, dates and extent strings.
- Table cell assignment accuracy and row/column association accuracy.
- Region detection precision/recall / intersection-over-union.
- Name transcription accuracy, not identity resolution accuracy.
- False person-merge rate, target zero for auto-merge.
- Critical-field false acceptance rate.
- Human correction rate and median review time.
- Confidence calibration per field and engine.
- Cost, latency and memory per page.
- Provenance completeness.
- Authenticity false-positive rate, target zero.

Do not average away a critical-field failure with high accuracy on headings. Report worst-class performance and confidence intervals.

## 7. Release gates and operational rules

- Survey number, subdivision, extent, deed number, party name and village are critical.
- Critical field cannot enter cross-document matching until confirmed or explicitly marked unresolved.
- Low OCR confidence is a review trigger, not permission to guess.
- If two OCR engines disagree on a critical field, route to review.
- No name auto-merge based only on string similarity.
- No document authenticity conclusion from OCR or visual appearance alone.
- Every displayed extracted fact links to page and region.
- Keep a frozen benchmark version and publish model/preprocessing hashes.
- Record regressions on each model update.

## 8. Initial benchmark report template

For each engine:
- Engine/model/version:
- Hardware/runtime:
- Dataset version and page count:
- CER / WER:
- Survey exact match:
- Extent exact match:
- Tamil name exact match:
- Table cell accuracy:
- Handwritten Tamil CER:
- Critical false acceptance:
- Human correction rate:
- Cost per 100 pages:
- Failure examples and severity:
- Recommendation and limitations:

## 9. Sources

- Tesseract model documentation: https://tesseract-ocr.github.io/tessdoc/Data-Files.html
- Tesseract Tamil best model: https://github.com/tesseract-ocr/tessdata_best
- PaddleOCR PP-OCRv5 multilingual model list: https://www.paddleocr.ai/main/en/version3.x/algorithm/PP-OCRv5/PP-OCRv5_multi_languages.html
- Google Cloud Vision supported languages: https://docs.cloud.google.com/vision/docs/languages
- Azure Vision language support: https://learn.microsoft.com/en-us/azure/ai-services/computer-vision/language-support
- Unicode Tamil FAQ: https://www.unicode.org/faq/tamil.html
- Tamil Nadu IT Department letter on Tamil Unicode usage, 11 July 2017: https://it.tn.gov.in/sites/default/files/2018-09/IT_e_8212_2017_Lr_0_0.pdf

All fixture IDs and examples are synthetic test specifications.

## 10. Initial local smoke run, 6 December 2026

This is a pipeline smoke check, not a representative accuracy benchmark.

- Current fixture: `backend/test/fixtures/documents/synthetic-tamil-record.png` (synthetic, one page), manifest ID `synthetic-tamil-record-v2`.
- The v2 fixture was reconstructed after the earlier local artifact was lost during a worktree relocation. Its gold manifest records five synthetic text regions in Tamil and English. The ordinary test suite verifies the manifest structure and file presence.
- The prior v1 smoke run on 6 December 2026 recorded a 5/5 expected-region check and confidence range of 0.9272–0.9982. Those observations apply only to the former v1 image and are not evidence for the reconstructed v2 fixture.
- Re-run the real PaddleOCR integration test against v2 before updating any inference duration, confidence, expected-region or accuracy claim. Keep CER/WER and representative land-record accuracy unreported until the benchmark is independently reviewed.

Interpretation: the v2 image is a synthetic regression fixture, not a representative accuracy benchmark. Its presence does not establish accuracy on real Patta, Chitta, A-Register, FMB, TSLR or EC records. Do not enable automated legal or ownership conclusions from this fixture.
