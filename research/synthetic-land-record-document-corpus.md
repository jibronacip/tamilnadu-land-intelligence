# Synthetic Tamil Nadu Land-Record Document Test Corpus

All examples are fictional. They do not represent real people, villages, parcels, survey numbers, records, disputes or statistics.

## 1. Fixture conventions

Each bundle simulates a user-uploaded case. RAW is exact synthetic source text. PARSED is a machine interpretation and never replaces RAW. EXPECTED is the required system behaviour. REVIEW means a human must verify the source.

## 2. Rural fixtures

| ID | Synthetic document facts | Expected behaviour |
|---|---|---|
| RUR-001 | A-Register: Survey 72/1A, Dry, 0.42.0 Hectares, Patta 1842. Chitta: Patta 1842, holder K. Arulmozhi, S.F. 72/1A. | Exact identifier match; extent conversion allowed with formula; no title conclusion |
| RUR-002 | Chitta lists P. Kavitha and P. Saravanan under Patta 2050. | Two party records; do not assume equal shares |
| RUR-003 | A-Register 44/2A, Chitta 44/2B. | Discrepancy; no fuzzy merge |
| RUR-004 | A-Register title column Government Poramboke, remarks Natham. | Keep columns separate; specialist review |
| RUR-005 | Old 61/2 maps to 61/2A, 61/2B and 61/2C. | One-to-many graph edges; do not allocate full old extent to every child |
| RUR-006 | Deed says two acres ten cents; A-Register says 0.84.0 hectares. | Preserve both raw values; parse and compare transparently |
| RUR-007 | FMB image says 108/3; OCR returns 10B/3. | Low confidence; image crop and human confirmation |
| RUR-008 | Correlation says old 19/4 corresponds partly to new 19/4A. | Partial relation, not same-as |
| RUR-009 | A-Register pages 1 and 3 uploaded, page 2 absent. | Incomplete source; do not reconstruct missing data |
| RUR-010 | Chitta issued in 2018 and another in 2025. | Preserve both versions and dates |

## 3. Urban fixtures

| ID | Synthetic document facts | Expected behaviour |
|---|---|---|
| URB-001 | TSLR Ward 12, Block 4, T.S. 88/7, 126 sq.m. | Urban identifier type; not rural survey |
| URB-002 | Old Ward 6/Block 2/T.S.31; new Ward 12/Block 4/T.S.88/7. | Correlation edge with source reference |
| URB-003 | Old T.S.30 and 31 merged into new T.S.88/7. | Many-to-one relation |
| URB-004 | TSLR 126 sq.m.; block map raster estimate 139 sq.m. | Do not treat raster estimate as authoritative |
| URB-005 | Two records share door number but have different T.S. numbers. | Address alone cannot merge parcels |

## 4. Natham fixtures

| ID | Synthetic document facts | Expected behaviour |
|---|---|---|
| NAT-001 | A-Register says Natham, house site, occupied; Chitta lists patta 700. | Preserve record types and dates; no universal Natham rule |
| NAT-002 | A-Register says Natham vacant. | Do not apply occupied-site reasoning |
| NAT-003 | Title column Government Poramboke, remarks Natham. | Retrieve original record and refer for legal review |
| NAT-004 | Portal says no record found. | Distinguish not digitised, unavailable, not searched and non-existence |
| NAT-005 | Village record says Minor Inam. | Route to applicable abolition/settlement records |

## 5. ILR and Patta Transfer History

| ID | Synthetic document facts | Expected behaviour |
|---|---|---|
| ILR-001 | ILR contains textual RoR, Chitta and FMB map pages. | Retain component provenance and page references |
| ILR-002 | ILR PDF contains text only. | Spatial component unavailable |
| ILR-003 | QR verification endpoint unavailable. | Authenticity unverified, not forged |
| PTH-001 | History lists online transfers in 2017, 2021 and 2024. | Disclose portal scope; no pre-2016 inference |
| PTH-002 | Query returns no event. | No matching event returned for query, not proof no transfer |
| PTH-003 | Portal does not offer history for selected Natham category. | Mark unavailable/out of scope |

## 6. Cross-registry fixtures

| ID | Synthetic document facts | Expected behaviour |
|---|---|---|
| XREG-001 | EC has deed in 2022; Patta Transfer History has no event. | Separate registration and revenue mutation |
| XREG-002 | Patta history has online transfer; EC has no matching entry. | Investigate mutation basis; do not infer fraud |
| XREG-003 | EC has mortgage; ILR does not. | Different scope; show both |
| XREG-004 | EC search period excludes an older instrument. | Disclose exact search period |

## 7. OCR stress fixtures

| ID | Intended text | Injected OCR error | Expected behaviour |
|---|---|---|---|
| OCR-001 | 72/1B1 | 72/181 | Human confirm |
| OCR-002 | 108/3 | 10B/3 | Review B/8 ambiguity |
| OCR-003 | 0.42.0 Hectares | 0.42.O Hectares | O/zero ambiguity |
| OCR-004 | 12.5 Cents | 12.S Cents | S/5 ambiguity |
| OCR-005 | 2021 | 2O21 | O/zero ambiguity |
| OCR-006 | Tamil name with pulli | Pulli omitted | No identity merge |
| OCR-007 | Tamil vowel sign | Sign detached/lost | Human confirmation |
| OCR-008 | Survey 12/3A | 12-3A | Punctuation uncertainty |
| OCR-009 | Patta 1842 | Patta 18A2 | Digit/letter ambiguity |
| OCR-010 | 0.42.0 | 0.42.8 | Extent uncertainty |
| OCR-011 | Handwritten 1 | Interpreted as 7 | Review |
| OCR-012 | Seal over document number | Partial text | Mark unreadable |
| OCR-013 | Fold hides heading | Value assigned to wrong column | Request complete page |
| OCR-014 | Skewed table | Row shift | Layout review |
| OCR-015 | Tamil and English schedules differ | One language omitted | Preserve both and flag |

## 8. Minimum fixture output

- fixture_id, document_id, page_id, source_type, land_system
- raw_text_exact, extracted fields, bounding boxes and confidence
- parsed fields, parser version and transformations
- discrepancies with source references
- missing evidence and follow-up request
- human reviewer status
- expected answer claims and forbidden claims

## 9. Evaluation metrics

- Document classification macro F1.
- Character error rate by script, print/handwriting and scan quality.
- Exact match for survey/subdivision, patta and document numbers.
- Extent parsing accuracy by unit.
- Table-cell and column association accuracy.
- Tamil name transcription accuracy without identity merging.
- Correlation-edge precision/recall.
- Provenance completeness.
- Cross-document discrepancy recall.
- Critical false-negative rate for government/waterbody classification.
- Unsupported title/ownership statement rate, target zero.

Do not use one aggregate OCR score. A high character accuracy can still miss the single survey digit that identifies the wrong parcel.
