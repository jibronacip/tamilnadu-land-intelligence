# Document Review and Parcel Evidence Dashboard

Status: MVP interaction and data specification.

## 1. Dashboard purpose

Give the citizen one reliable view of the documents supplied, facts extracted, facts confirmed, cross-record comparisons, unresolved questions and next actions.

The dashboard is an evidence workspace, not a title-clearance report.

## 2. Page structure

### Header
- Case nickname
- Parcel locator summary
- Case goal
- Last updated timestamp
- Overall processing state, never an ownership status

### Evidence coverage
Show document cards with:
- Document type
- Uploaded filename (user-controlled display name)
- Upload date
- Page count
- Extraction state
- Verification state
- User review progress
- Actions: open, replace with version, reprocess, delete

Suggested starter categories:
- Revenue record: Patta/Chitta/ILR, A-Register, TSLR
- Survey: FMB, town survey/block map, correlation statement
- Registration: deed, EC, certified copy
- Other: legal-heir/relationship certificate, death certificate, court order, planning/local-body record

The required categories depend on the user's goal and parcel type. Do not imply all categories apply to every parcel.

### Parcel identity panel
Display:
- District, taluk, village/town
- Survey/subdivision or ward/block/T.S. number
- Patta number if supplied
- Parcel type: rural, Natham, urban or unknown
- Identity confidence and supporting sources

Keep the user's entered locator separate from document-extracted identifiers. Show possible correlations as evidence-backed links, not silent replacements.

### Key facts panel
Each fact has:
- Human-readable label
- Raw source text
- Parsed value
- Source document and page
- Extraction method/model version
- Confidence
- Review status
- Valid time / document date where relevant

Examples: recorded name, survey number, subdivision, extent, classification, deed date, registration number, SRO and boundary text.

### Comparison panel
Rows compare one concept across source records. Each row shows source values side by side and one of:
- Match
- Possible formatting difference
- Material difference
- Missing in one source
- Not comparable
- Needs review

Do not use a single numeric risk score. Materiality depends on the field, source authority, time and parcel identity.

### Issues panel
Each issue includes:
- Issue title
- Plain-language explanation
- Why it matters
- Evidence supporting the observation
- Alternative explanations / limitations
- What is not established
- Suggested next check
- Review state and assigned reviewer

### Action plan panel
Ordered actions with:
- Action
- Reason
- Required evidence
- Responsible office / professional category
- Official source link and last checked date
- User status
- Draft generator, if appropriate

## 3. Verification state model

Document-level states:
- uploaded_unreviewed
- processing
- extraction_ready
- extraction_failed
- user_review_in_progress
- user_reviewed
- official_source_checked
- professionally_reviewed
- superseded
- deleted

Field-level states:
- machine_extracted
- user_confirmed
- user_corrected
- disputed
- unreadable
- source_verified
- professionally_reviewed

Never use "verified" without specifying what was verified, by whom, against which source and when. A portal lookup verifies only the result and scope of that lookup, not the legal truth of every field.

## 4. Discrepancy detection rules

### Exact identifiers
Compare exact strings first. Keep leading zeros, slash, hyphen, suffix, PART/PT notation and original script. Any normalisation is a parallel value with an audit trail.

### Names
Use exact and transliteration comparisons to surface candidates. Similarity is not identity. Never merge parties solely from fuzzy matching.

### Extent
Retain original string, unit and source. Convert only when unit and conversion rule are known. Show both raw and converted values. Distinguish rounding, unit ambiguity and genuine disagreement.

### Dates
Preserve date precision and source context: execution, registration, issue, retrieval, mutation or order date are different events.

### Parcel identity
A survey number without village/town and administrative context is insufficient. Split/merge and old/new survey mappings require a sourced correlation edge.

### Classification
Do not collapse A-Register classification, remarks, assignment terms, physical use, planning zoning and statutory vesting into one label.

### EC
Display SRO, search identifiers, name(s), survey references, search period, date retrieved and result. "No result" is not proof of no encumbrance or dispute.

### Spatial records
A visual mismatch between FMB/map and text is a review flag. It is not a survey measurement or boundary verdict.

## 5. Explainability card template

- Observation: "The extent shown in the uploaded deed differs from the extent in the uploaded revenue extract."
- Sources: deed page N and revenue extract page M.
- Values: preserve exact text and units.
- Why flagged: the values are not equal after the stated conversion method.
- Limit: the platform has not established whether the documents refer to the same parcel or whether a later subdivision explains the difference.
- Next step: verify parcel correlation and obtain the relevant survey / subdivision record; consult a qualified surveyor or advocate where needed.

## 6. Source freshness and coverage

Every official-source check stores:
- source name and URL
- source owner / authority
- retrieval timestamp
- query parameters and scope
- response checksum or immutable capture reference where lawful
- result state: success, no result, partial, unavailable, error
- verification method and reviewer

For ILR and Patta Transfer History, explain the announced scope. Patta Transfer History coverage described by the State announcement is online private-land transfers from 2016 onwards. Absence from that history must not be interpreted as absence of earlier transfer events.

## 7. Export

Generate a PDF report with:
- case scope and disclaimer
- parcel locator as supplied
- document inventory and verification state
- user-confirmed facts with source/page citations
- unresolved discrepancies
- missing evidence
- action plan
- source and retrieval dates
- export timestamp and version

Mask personal identifiers by default. Do not include full identity numbers. Add a warning that the report is an organisational aid and is not a title certificate or legal opinion.

## 8. Privacy and security

- Private object storage with per-object access control.
- Short-lived download URLs.
- Encryption in transit and at rest.
- Malware scanning and file-type validation.
- No document contents in application logs, analytics or crash reports.
- Separate case authorisation from document storage paths.
- Audit view, download, export, correction and deletion.
- User-facing retention and deletion controls.
- No training on user documents by default.
- No third-party OCR or LLM transfer without disclosed purpose, lawful basis and appropriate processor controls.

## 9. Dashboard acceptance criteria

- Every displayed extracted field opens the source page and region.
- Every comparison row identifies its source documents.
- User correction never overwrites raw OCR.
- Conflicting sources remain visible.
- A failed or unavailable source check is not displayed as a clean result.
- No colour-only status encoding.
- Tamil source text remains accessible.
- Export includes scope, limitations and source dates.
- User can delete a case and associated derived data under the retention policy.
- No title score or "safe to buy" status appears anywhere.
