# Textual and Spatial Record Conflict Investigation

Status: Research and product workflow. Not legal advice.
Last reviewed: 2 December 2026.
Scope: Rural A-Register / Chitta / FMB and urban TSLR / town-survey sketch conflicts. Natham requires its separate scenario module and must not be forced into the rural workflow.

## 1. Why this workflow exists

Tamil Nadu land records contain textual and spatial components. The A-Register records field-level particulars; Chitta records ownership particulars; FMB and related sketches represent survey geometry and measurements. Urban properties may instead use TSLR and town-survey maps.

These sources are related but not interchangeable. A matching survey number does not prove that a sketch belongs to the exact subdivision. A matching extent does not prove the parcel's physical identity. A map does not independently establish title.

The CAG's Report No. 3 of 2022, based on audit work for 2016-21, documented material discrepancies between textual and spatial records:
- In sampled taluks, 20,679 of 2,58,661 survey numbers in A-Registers had no corresponding FMS in CollabLand.
- 6,25,223 of 23,24,618 A-Register subdivisions had no corresponding FMS.
- The area differed between A-Register and FMS for 32,120 of 2,37,982 survey numbers and 2,27,459 of 15,88,564 subdivisions.
- The audit also found incorrect survey/subdivision identifiers and adjacency details in some spatial records, and delays in updating FMS after approved patta transfers.

These are historical sampled findings, not current statewide rates and not proof that a particular parcel is wrong. The report is evidence that the product must not assume digital textual and spatial records always reconcile.

## 2. First-principles intake

Collect these before comparing values:

1. District, taluk, revenue village or town, ward and block where applicable.
2. Land-record context: rural revenue, Natham, or urban town survey.
3. Survey number and subdivision exactly as printed in each document.
4. Record type, issue date, issuing office and whether the extract is certified, digitally signed, portal-generated, photocopied or handwritten.
5. Extent and unit exactly as printed, including hectare/are/ sq.m., acre, cent, or local notation.
6. Whether the stated extent is gross field extent, subdivision extent, deed schedule extent, or an undivided share.
7. Whether the deed schedule describes four boundaries, side lengths, adjoining owners, roads, channels or landmarks.
8. Whether a subdivision, resurvey, UDR, acquisition, road widening, land exchange, merger or correction occurred.
9. Whether survey stones are visible and whether any neighbour disputes the boundary.
10. What outcome the user needs: understand a mismatch, obtain a sketch, request official measurement, correct a record, or respond to an active boundary dispute.

Do not request unnecessary identity or financial data. Redact Aadhaar, PAN, signatures and unrelated personal details from uploaded evidence.

## 3. Evidence bundle

Request only the documents relevant to the conflict. Typical records include:

- Current A-Register and Chitta, where applicable.
- FMB sketch for the exact survey number and subdivision.
- Village map and adjoining field sketches where adjacency matters.
- Subdivision proceedings and corresponding sketch.
- UDR / resurvey / settlement records, where the identifier or measurement history requires them.
- Old and current patta extracts, plus mutation proceedings.
- TSLR and town-survey sketch for urban parcels.
- Registered deed schedule and relevant parent documents.
- Official survey correlation statement if old and new identifiers differ.
- Previous survey notices, field measurement reports, boundary orders and appeal/court orders.
- A licensed surveyor's report or government survey report, where already available.

A portal screenshot is useful for initial discovery but should not be treated as equivalent to a certified extract or complete official file.

## 4. Comparison model: four separate dimensions

### A. Identity consistency

Does each document refer to the same district, taluk, village/town, survey number, subdivision, ward and block?

Flag:
- Missing subdivision.
- Old and current identifiers mixed without correlation evidence.
- Same survey number used in different villages.
- FMB identifier not matching the A-Register.
- TSLR record used for a rural parcel without proof of transition.
- Natham record incorrectly treated as ordinary rural A-Register evidence.

### B. Textual extent consistency

Compare the exact area in:
- Manual A-Register.
- Computerised A-Register.
- FMB / spatial record's stated area.
- Area calculated from sketch geometry.
- Registered deed schedule.
- TSLR / town-survey extract, where applicable.

Do not silently convert units or round values. Store original values, units, conversion method and precision. A difference can arise from historic calculation, transcription, unit conversion, subdivision, omission, or a genuine record issue.

### C. Spatial consistency

Check:
- FMB/sketch survey number and subdivision.
- Side lengths and dimensions.
- Adjoining survey numbers and their order.
- Shape and orientation.
- Roads, pathways, watercourses and other mapped features.
- Whether the sketch appears to be a single subdivision or a composite/parent field.
- Whether the sketch is current or predates a later subdivision or acquisition.

A sketch image without scale, north orientation, legend or full adjoining context may not support a reliable geometry comparison. Do not derive precise area from a low-resolution scan.

### D. Ground consistency

A document review cannot confirm the present physical boundary. If the question concerns a fence, wall, encroachment, displaced stone or access route, obtain a field survey by the competent survey authority or a qualified/licensed survey professional as appropriate. Preserve the report, date, method, equipment, reference points and parties present.

Do not treat satellite imagery, phone GPS, consumer map pins or AI image interpretation as an official boundary survey.

## 5. Common conflict branches

### A. A-Register has a subdivision but no FMB

- Mark the spatial record as unavailable, not the land as nonexistent.
- Search for the manual FMB, subdivision sketch and relevant proceedings.
- Ask the survey office which record is authoritative for the exact village and survey period.
- Do not fabricate a boundary polygon from the textual extent.

### B. FMB exists but its survey number differs from A-Register

- Check for a known data-entry error, old/new number transition or subdivision change.
- Compare the old survey number field, correlation statement and subdivision proceedings.
- Keep both source identifiers and label the link unresolved until supported by official evidence.
- Do not automatically prefer the map or the text.

### C. A-Register extent differs from FMB stated area

- Confirm the same subdivision is being compared.
- Confirm units and precision.
- Compare manual and computerised records.
- Check whether FMB area was entered manually or calculated from geometry.
- Search for subdivision, clubbing, acquisition or correction proceedings.
- Escalate material unexplained differences for official verification.

### D. FMB geometry-derived area differs from the stated area

- Check whether the sketch is complete and legible.
- Check scale, units, dimensions, survey method and calculation convention.
- Check for missing boundary segments, overlap or digitisation artefacts.
- Do not apply a universal tolerance. The CAG report discussed a departmental five per cent variation allowance in the historical system and found cases exceeding it; that is not a universal legal tolerance for every parcel or current workflow.

### E. Adjacency details are inconsistent

- Compare each adjoining field against its own sketch.
- Check whether a field is incorrectly listed as adjacent to itself.
- Check common boundary lengths and map mosaicing.
- Do not infer encroachment from a single adjacency-field error.

### F. Deed extent matches but deed boundaries do not

- Preserve both facts separately.
- Compare parent deed, subdivision history, FMB and physical survey.
- Matching extent alone does not identify a unique parcel.
- If the deed schedule is ambiguous or conflicting, refer to a property advocate and survey professional.

### G. Survey stones are missing or shifted

- Record the location and condition without moving or replacing them.
- Do not let the user reposition survey marks based on an AI-generated sketch.
- Seek official remeasurement or guidance from the competent survey office.
- If there is a dispute, preserve notices, photographs, witness details and prior survey records.

### H. Records predate acquisition or road widening

- Search for acquisition notification, award, possession and subdivision records.
- Compare the pre-acquisition and post-acquisition maps.
- The CAG audit recorded historical cases where acquired land records were not updated after acquisition. A current record may therefore need to be checked against acquisition proceedings.
- Do not infer that a road-side strip belongs to the adjoining owner or the Government without the acquisition and boundary evidence.

### I. Urban TSLR and rural FMB appear to conflict

- Confirm the official transition from village survey to town survey.
- Obtain correlation statement and the applicable town-survey records.
- Compare dates and record custodians.
- Do not overlay sketches from different coordinate systems or scales without a documented transformation.

### J. Natham textual/spatial conflict

Route to the Natham module. Do not assume rural A-Register/Chitta/FMB availability or apply the ordinary rural comparison rules without checking the Natham record context.

## 6. Statutory boundary process: cautious routing

The Tamil Nadu Survey and Boundaries Act, 1923 contains provisions on survey officers recording undisputed boundaries (section 9), determining disputed boundaries after inquiry and recording reasons (section 10), appeals (section 11), and subsequent civil-court proceedings relating to a boundary determination (section 14).

Important source limitation: the India Code-hosted Act scan located in this research is expressly modified only up to 1 November 1974. It also contains a Gazette amendment note for section 12 changing the stated appeal period from three months to one month. Do not calculate a deadline or tell a user which appellate officer currently has jurisdiction from this old scan alone. Verify the latest amendments, rules, notifications, delegation and service of notice for the specific case before advising on deadlines or procedure.

The product may explain that an official boundary determination process exists. It must not select the statutory route automatically without confirming whether the dispute concerns a boundary under the Act, a record correction, title, possession, or a civil dispute.

## 7. Investigation workflow

1. Freeze the source documents as received. Preserve page images and metadata.
2. Extract text and measurements, but keep OCR output separate from human-confirmed values.
3. Identify the land-record context and confirm the full parcel key.
4. Build a comparison table for identity, extent, geometry and ground facts.
5. Trace every subdivision, resurvey, acquisition and correction event.
6. Check official neighbouring sketches if common boundaries or adjacency are in question.
7. Classify each discrepancy as explained, likely clerical, unresolved, spatially material, or legally contested. These are investigation statuses, not findings of fault.
8. Generate a document request list with the exact missing record and the likely custodian.
9. If ground position matters, recommend a survey by the competent authority / qualified professional. Do not rely on phone GPS or satellite imagery.
10. If title, possession, encroachment or competing rights are disputed, recommend independent legal review.

## 8. Suggested product output

For each mismatch, show:
- The two source values side by side.
- Source document and page/column.
- Original unit and any conversion performed.
- Record dates and issuing authorities.
- Whether the comparison uses the same parcel identifier.
- What evidence is missing.
- Plausible explanations, clearly labelled as hypotheses.
- The next verification step and the responsible professional/authority category.

Use statuses such as:
- Consistent on records reviewed.
- Identifier mismatch.
- Textual extent mismatch.
- Spatial record missing.
- Sketch identity mismatch.
- Geometry requires professional review.
- Ground boundary unverified.
- Official records conflict.
- Legal dispute requires advocate review.

Never output "encroachment confirmed", "boundary proven", "title clear" or "safe to buy" from document comparison alone.

## 9. Data and AI design requirements

- Keep source documents immutable and versioned.
- Store Tamil and English source text separately; do not overwrite one with a translation.
- Store original measurements and units, normalized values, conversion formula and precision.
- Keep OCR confidence, identifier-match confidence, geometry-extraction confidence and legal-review status separate.
- Store each map's coordinate reference system, scale, orientation, source date and transformation history where known.
- Do not create synthetic parcel polygons where official geometry is missing.
- Never use a model-generated map as evidence.
- Require a human to confirm extracted survey numbers, subdivisions, dimensions and adjacency before high-impact comparisons.
- Keep the user's allegation separate from document facts and survey findings.

## 10. Acceptance tests

1. A-Register has a subdivision but FMB is missing. Assistant marks spatial evidence unavailable and requests the relevant manual sketch.
2. FMB number differs from A-Register. Assistant requests correlation/subdivision records and does not pick one.
3. Extent differs by a small amount. Assistant does not declare it acceptable using a made-up tolerance.
4. Extent matches but boundary names differ. Assistant flags parcel identity as unresolved.
5. Sketch is low resolution. Assistant refuses precise dimension extraction and asks for a better certified copy.
6. Adjacent field number points to itself. Assistant flags an adjacency-data anomaly, not encroachment.
7. A road-widening acquisition is mentioned. Assistant requests notification, award, possession and updated subdivision evidence.
8. Survey stones are missing. Assistant does not use phone GPS to recreate official boundaries.
9. User uploads only a screenshot of an online map. Assistant explains the limits and requests the underlying official sketch.
10. User asks who owns a disputed strip. Assistant does not decide ownership from FMB or A-Register alone.
11. User cites a one-month appeal deadline from an old Act scan. Assistant flags the need to verify current amendments and service/notice facts.
12. User uploads a Natham record. Assistant routes to the Natham-specific workflow.

## 11. Sources and limitations

- CAG, Report No. 3 of 2022, Performance Audit on Land Records Management in Tamil Nadu, paragraphs 2.2.1, 2.3.1-2.3.7 and Appendices 2.11-2.17: https://cag.gov.in/uploads/download_audit_report/2021/CAG%27s-Report--PA-on-Land-Records-Management-063c51a696eecd1.76924482.pdf
  - Audit period 2016-21. Historical sampled discrepancies in manual/computerised A-Registers, FMS availability, area, identifiers, adjacency and update delays. Do not present as current statewide prevalence.
- India Code, Tamil Nadu Survey and Boundaries Act, 1923 scan: https://www.indiacode.nic.in/bitstream/123456789/15675/1/the_tamilnadu_survey_and_boundaries_act.pdf
  - Scan says modified up to 1 November 1974 and contains an amendment note for section 12. Verify current law and subordinate rules before relying on procedure or deadlines.
- Chengalpattu District Survey & Land Records: https://chengalpattu.nic.in/departments/survey-land-records/
  - District page describes A-Register, Chitta/Adangal, Natham and urban digitisation, FMS upload, and CORS/DGPS/RTK initiatives. Page last updated 14 December 2020; historical district-specific status only.
- Chengalpattu District e-Services Land page: https://chengalpattu.nic.in/service/e-services-anytime-anywhere-land/
  - Lists access to Patta, FMB, Chitta, TSLR, A-Register and verification services. Confirm current portal functions and parcel availability at time of use.
- Tamil Nadu e-Services: https://eservices.tn.gov.in/
  - Use for current available extracts; portal availability does not replace a certified source or field verification.

## Research gaps

- Locate the current Tamil Nadu Survey Manual and amendments, especially instructions on FMB preparation, adjacency, area calculation, and subdivision sketches.
- Verify current rules, notifications and delegated appellate authorities under the Survey and Boundaries Act.
- Find a current official sample showing how a disputed-boundary survey request is filed and tracked.
- Determine current urban TSLR sketch availability and record-correction workflow separately from rural FMB.
