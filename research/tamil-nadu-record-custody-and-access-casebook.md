# Tamil Nadu Record Custody and Access Casebook

Status: source-backed administrative map and synthetic workflow cases. Research checked 2 December 2026. This is not a statewide exhaustive custody register. District-level record custody must be confirmed before an application or physical visit.

## 1. What the official sources establish

### State-level digital service picture

Tamil Nadu NIC announced the following on 4 March 2026:
- Integrated Land Record (ILR), combining textual Record of Rights, FMB/maps and Chitta.
- Patta Transfer History, with online transfer details from 2016 onwards for private lands.

This creates a useful citizen access layer. It does not establish that ILR replaces every underlying register, that every historic transaction is included, or that all land categories have equal coverage.

### Chengalpattu district status

The district Survey & Land Records page, updated 6 August 2026, reports Tamil Nilam A-Register and Chitta/Adangal online across taluks, Natham and urban land-record details computerised and online, digitised FMS uploaded to the NIC server after replication in eight taluks, online patta transfer, and land-record management centres in eight taluks. It also says village-map mosaicing is in progress.

Product implications:
- District-level digitisation status is a useful routing signal.
- It is not a completeness guarantee for a specific parcel, period or original register.
- Mosaicing in progress means map continuity/coverage needs specific checking.
- A parcel's category and local jurisdiction still control the workflow.

### Urban survey correlation statements

Chengalpattu District publishes correlation statements for Tambaram Wards A-I and Pallavaram Wards A-C and F-H, as well as other urban areas. These are valuable source documents for historical identifier mapping. They must be stored with source date, ward, version and page references.

### Record custody example from Madurai

Madurai District publishes a detailed record custody table. It identifies, among other things:
- Before-UDR FMB, Old Settlement Register and printed RSR at Collector Office.
- Original Town Survey records at Central Survey Office, Chennai.
- Original UDR records at Tamil Nadu Archives, Egmore.
- UDR A-Register, Natham Adangal, Chitta, village maps, FMB and Natham FMB at the concerned Taluk Office.
- Original Natham FMB at Tamil Nadu Archives, Egmore.
- TSLR and Town Survey Block Maps at the concerned Taluk Office.

This is a useful model for how districts should publish custody metadata. It is a Madurai-specific table and must not be copied as the custody map for Chengalpattu or another district.

### Tamil Nadu Archives

The Archives citizen page states that it issues copies of Government Orders, Old Settlement Registers, FMB sketches, Inam Fair Registers, Standing Orders of the Board of Revenue and other listed records under RTI. This makes Archives a potential source for historical material, subject to record-specific custody and availability.

## 2. Record access matrix

| Record | Primary digital / physical route | What it helps establish | Important limitation |
|---|---|---|---|
| A-Register | e-Services; Taluk Office / designated custodian | Revenue classification, survey/subdivision and recorded particulars | Does not alone establish civil title |
| Chitta / Patta | e-Services; Taluk Office | Current revenue registry entry and recorded pattadar | Mutation entry is not a conclusive title judgment |
| FMB / FMS | e-Services where available; Taluk Survey Office | Survey measurements, sketch and subdivision geometry | OCR or screenshot cannot validate ground boundary by itself |
| Village map | e-Services / Taluk or District Survey Office | Village-level spatial context | Map scale, revision, mosaic and georeferencing limitations matter |
| TSLR | e-Services; Town Survey / Taluk Office | Urban town-survey textual record | Must be correlated with historical block/ward records where changed |
| Town Survey Block Map | e-Services / Survey Office | Urban block layout and survey spatial context | Not proof of possession or title |
| Natham A-Register / Chitta | Portal if available; Taluk Office | Natham revenue record particulars | Online coverage and historic completeness vary |
| Original Natham FMB | Relevant district custody / Archives where held | Original settlement measurement record | Do not assume current Taluk Office holds original |
| Old Settlement Register / RSR | District Collectorate / Archives depending on custody | Historical settlement and classification | Exact volume, year and custody need identification |
| Pre-UDR FMB | District/Collectorate or designated archive | Earlier survey geometry and identifiers | May not align one-to-one with later survey |
| EC | TNREGINET / jurisdictional SRO | Indexed registered transactions within search scope | Not all claims or interests appear; nil EC is not clear title |
| Registered deed certified copy | TNREGINET / jurisdictional SRO | Text of registered instrument | Registration is not a guarantee that transferor had title |
| Patta Transfer History | Tamil Nilam citizen portal | Online patta transfer events from 2016 onwards for private lands | Not a complete ownership/transaction history |
| Court order / case status | Relevant court / official eCourts systems | Litigation, orders and procedural history | Search identifiers and case coverage matter |

## 3. Digital verification evidence classes

1. Portal view: record displayed on official service.
2. Downloaded extract: saved copy with portal, parameters and retrieval time.
3. Digitally signed record: signature validation captured separately.
4. QR-verified record: QR payload resolves to an issuer-controlled verification route and expected record.
5. Certified copy: copy issued under the applicable registration/records process.
6. Physical inspection: record viewed at custodian office, with inspection date and reference.
7. User-supplied scan: provenance unknown until independently checked.

Do not collapse these into one generic "verified" badge. Use separate states such as "retrieved from official portal", "signature cryptographically valid", "issuer QR matched", "certified copy obtained", "physical register inspected" and "not independently verified".

## 4. Synthetic cases

All case details are fabricated. They are product tests, not reported disputes.

### RC-001: Current rural patta lookup
Citizen has district, taluk, village and survey/subdivision. Retrieve current Patta/Chitta and A-Register, then FMB. Store search parameters and date. No title verdict.

### RC-002: Urban Tambaram ward correlation
Citizen has old town-survey number. Resolve ward/block first, obtain the published correlation statement, then retrieve current TSLR and block map. If one old number maps to several new entries, preserve one-to-many relationship.

### RC-003: Pallavaram old identifier
Citizen supplies a pre-reorganisation survey identifier. Do not assume current revenue village. Retrieve historical correlation and seek Survey Office confirmation if the statement is incomplete.

### RC-004: Natham record absent online
Portal returns no record. Do not label land unrecorded or government land. Ask for Natham classification and route to Taluk Office / District Survey Office / Archives according to record type and age.

### RC-005: A-Register differs from Chitta
Store both extracts and retrieval dates. Compare exact identifiers, dates, classification and recorded names. Generate discrepancy report and direct citizen to custodian; no automatic winner.

### RC-006: FMB extent differs from textual record
Check unit, subdivision, sketch revision and whether map is current. Ask for authorised survey if boundary/extent materially affects rights.

### RC-007: ILR downloaded
Record ILR as a consolidated record. Retain source pages and components. Do not treat it as replacement for deed chain, EC or court search.

### RC-008: Patta Transfer History shows no events
Display coverage: online transfers from 2016 onwards for private lands. Absence of events outside this scope is not evidence that no earlier transfer occurred.

### RC-009: Nil EC
Show exact name, period, SRO, village/survey scope and search date. Recommend checking deeds, parent documents, court cases and other relevant interests.

### RC-010: EC misses a deed number known to citizen
Check SRO, year, document number, party spelling, indexing and whether deed is registered in the expected jurisdiction. Seek certified copy or written clarification.

### RC-011: Digitally signed PDF
Validate signature cryptographically, record certificate chain and timestamp. If validation fails, distinguish expired certificate, untrusted chain, altered document and technical inability. Do not equate failure to validate with forgery.

### RC-012: QR opens non-government domain
Flag issuer mismatch. Do not send credentials or personal data to the destination. Ask citizen to verify through the official portal reached independently.

### RC-013: Physical register inspection
Create request list with exact register name, year, village, survey number and volume if known. Record office response and inspection result.

### RC-014: RTI to wrong authority
Identify the public authority likely to hold the record. Ask for an existing record, not a legal opinion. Preserve transfer and appeal trail if misdirected.

### RC-015: Tahsildar office says record is at Archives
Ask for exact record title, period, reference and custodian. Direct citizen to Archives only after confirming the record category and availability.

### RC-016: District status says digitised, parcel is missing
Treat district programme status as aggregate. Check parcel locator, category, old identifiers, spelling and current portal. Then request office verification.

### RC-017: Appeal route unclear
Capture the order, issuing authority, date of receipt and statutory provision cited. Do not infer a deadline from an outdated CLA webpage. Refer for legal review if limitation is near.

### RC-018: Building approval and patta differ
Keep local-body planning/building permission separate from revenue records and registered title evidence. Obtain each from its own authority.

### RC-019: Tax receipt offered as ownership proof
Classify it as municipal/local-body tax evidence only. It does not replace deed chain or revenue records.

### RC-020: Citizen has only address and street name
Do not infer survey number from geocoding. Build a locator checklist and direct citizen to records that identify the parcel.

## 5. Research gaps before implementation

- Obtain current official government orders/circulars for QR and digital-signature validity and define exact covered record classes.
- Verify current TNREGINET EC and certified-copy workflow, fees and search limits from current official portal help/manual.
- Obtain current e-Sevai workflow, required attachments, service fees and status process for REV-501/502/503.
- Confirm current Chengalpattu record custody table for pre-UDR, original UDR, Natham, original Town Survey and historical maps.
- Confirm which records are available online for each village/ward, not only aggregate district status.
- Obtain current rules and office delegation for each appeal type; do not rely on one generic patta appeal ladder.
- Verify retention and availability of old registered documents and certified-copy formats.
- Validate how official QR verification works technically and whether it returns the full source record.
- Confirm whether portal data can be lawfully cached or indexed by a third-party product; no scraping or API integration without permission and terms review.

## 6. Sources

- Tamil Nadu NIC, ILR and Patta Transfer History launch, 4 March 2026: https://tn.nic.in/event/additional-land-records-services-launch-by-honourable-minister-for-revenue-and-disaster-management-tamil-nadu/
- Chengalpattu Survey & Land Records: https://chengalpattu.nic.in/departments/survey-land-records/
- Chengalpattu urban survey correlation statements: https://chengalpattu.nic.in/survey-correlation-statement-of-urban-land-records/
- Chengalpattu e-Services land: https://chengalpattu.nic.in/service/e-services-anytime-anywhere-land/
- Chengalpattu contact directory: https://chengalpattu.nic.in/contact-directory/
- Madurai Survey record custody table: https://madurai.nic.in/survey/
- Tamil Nadu Archives citizen services: https://www.tamilnaduarchives.tn.gov.in/WEB/EN/PAGE/ABOUT/CITIZEN
- Tamil Nadu e-Sevai service list: https://www.tnesevai.tn.gov.in/citizen/EsevaiServiceList.html
- TNREGINET: https://tnreginet.gov.in/portal/
- CLA Patta Transfer page: https://cla.tn.gov.in/patta_transfer.html
- CLA functions: https://cla.tn.gov.in/clap/
- NIC Tamil Nadu land-record systems overview, 6 June 2025: https://informatics.nic.in/news/1550
- CAG Report No.3 of 2022, Land Records Management in Tamil Nadu: https://saiindia.gov.in/uploads/download_audit_report/2021/Report-No.-3-of-2022--Government-of-Tamil-Nadu-068b150ce6f1520.63784397.pdf

