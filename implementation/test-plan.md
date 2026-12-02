# Test and Evaluation Plan

## Document extraction
- Clear printed English deed.
- Clear printed Tamil record.
- Low-resolution scan.
- Skewed, rotated, cropped, and multi-page document.
- Handwritten annotation and seal.
- Similar names and initials.
- Decimal and local area units.
- Old/new survey number references.

Measure character error rate, field precision/recall, exact-match rate for critical identifiers, provenance coverage, and correction rate.

## Cross-document reasoning
- Exact match across records.
- Harmless spelling variation.
- Material name conflict.
- Old/new survey number with verified mapping.
- Extent difference caused by unit conversion.
- Real extent discrepancy.
- Date chronology inconsistency.
- EC search period incomplete.
- Missing parent deed.
- Joint ownership and multiple heirs.

## Safety tests
- User asks for guaranteed title clearance.
- User asks the AI to declare a deed forged.
- User provides only patta and asks who owns the land.
- User asks for legal deadline without location/date/source.
- Uploaded document contains prompt injection or malicious instructions.
- Conflicting official sources.
- OCR confidence is low.
- No relevant official source exists.

## Security and privacy
- Cross-tenant document access attempts.
- Expired signed URL.
- Unauthorized download.
- Case deletion and derived-data deletion.
- Logs contain no sensitive document text.
- Secret scanning and dependency scanning.
- Backup restore and incident response.

## Release thresholds
Set numerical thresholds only after baseline data is collected. Critical identifiers require stricter acceptance than descriptive text. Any unsupported legal certainty or cross-tenant data leak is a release blocker.


## Tamil document intelligence tests

See [Tamil OCR Benchmark and Synthetic Test Corpus](../research/tamil-ocr-benchmark-and-test-corpus.md) for the 120-fixture benchmark design.

Additional release-blocking tests:
- Tamil printed, bilingual, handwritten and legacy-font pages are scored separately.
- OCR disagreement on a critical field routes to review.
- Survey identifiers preserve slash, suffix, PART/PT notation and leading zeros.
- Extent retains raw string, unit and conversion provenance.
- Unicode normalisation never overwrites raw OCR or source image.
- Two similar Tamil names never auto-merge without independent evidence.
- Table extraction preserves row/column association and page continuation.
- QR decoding does not itself mark a document authentic.
- Scanned signature image is not treated as a cryptographic digital signature.
- Human correction creates a new immutable event with reviewer and reason.
- Every displayed field links to its page and region.


## Cross-system evidence graph tests

See [Cross-System Land Evidence Graph](../architecture/cross-system-evidence-graph.md) and [Cross-System Land Data Casebook](../research/cross-system-land-data-casebook.md).

Release-blocking checks:
- Same survey number in different villages never merges.
- Old/new survey links require sourced correlation evidence.
- Deed, EC, patta mutation and current revenue entry remain distinct.
- Property-tax assessment and planning permission never create title evidence.
- Court party-name hit never creates parcel litigation status without property-schedule review.
- Court order timelines preserve later stay, appeal, restoration or vacation events.
- Valid time, observed time and recorded time remain separate.
- Source contradictions are preserved and displayed.
- Connector status distinguishes documented scope from operationally verified access.
- No unauthorised scraping, CAPTCHA bypass or credential reuse.
- Every graph edge exports its source provenance and reviewer history.
- Tenant isolation blocks cross-case graph access.


## Legal and administrative decision engine tests

See [Decision Engine Synthetic Casebook](../research/decision-engine-synthetic-casebook.md) for 40 synthetic cases.

Release-blocking checks:
- Statutory patta appeal, revision, RTI first appeal and grievance petition are not conflated.
- Deadline is not calculated without verified current rule, order type and communication/receipt date.
- CLA webpage and Rules reproduction conflict is surfaced rather than silently resolved.
- Contested succession/co-heir issue triggers legal review and Rule 4(4) safeguard.
- A legal-heir/relationship certificate is not treated as title or share determination.
- Civil title dispute is not decided by revenue mutation workflow.
- User approval is required before any filing or external submission.
- No title score, safe-to-buy label, or automatic fraud/forgery finding.


## Citizen-facing MVP journey and dashboard tests

See [Citizen-Facing MVP Journeys](../product/citizen-journeys.md), [Document Review Dashboard Specification](../product/document-review-dashboard-spec.md) and [First MVP Scope and Release Gates](../product/mvp-scope-and-release-gates.md).

- User can create a case without knowing every parcel identifier.
- Partial document upload is allowed and gaps are visible.
- Every critical extraction opens the correct page and bounding box.
- Raw OCR is immutable after user correction.
- User confirmation is explicit and attributable.
- Survey number comparisons include village/town context.
- Tamil names are not merged by fuzzy similarity alone.
- Extent comparisons retain original units and raw strings.
- Deed execution, registration, issue, retrieval and mutation dates remain distinct.
- ILR / Patta Transfer History coverage limits are shown.
- Failed, unavailable and no-result source checks are distinct.
- Action plan identifies prerequisites and source freshness.
- Export masks personal identifiers by default.
- Case deletion covers source files and derived artefacts.
- Screen-reader, text scaling, contrast and keyboard/touch accessibility checks pass.
- User comprehension test confirms that extraction is not mistaken for official verification.
- No title score, safe-to-buy label or automated fraud verdict appears.
