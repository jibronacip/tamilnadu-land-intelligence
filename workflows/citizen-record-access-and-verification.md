# Citizen Record Access and Verification Workflow

Status: research-backed workflow design, checked 2 December 2026. Portal screens, fees, office assignments and service availability must be rechecked before each user journey. This is not a legal opinion or title certification.

## 1. Purpose

Guide a citizen from an incomplete description of land to a documented set of records, with clear provenance and safe escalation when records conflict.

The workflow must first identify the land-record system and administrative jurisdiction. It must not assume every parcel is rural, urban, Natham or covered by the same online service.

## 2. Minimum parcel locator

Collect only what is needed:
- District
- Taluk
- Revenue village or town
- Ward and block, where applicable
- Current survey number and subdivision, if known
- Old survey number, if known
- Patta number, if known
- Rural / Natham / urban / unknown
- User's reason: view records, inheritance, mutation, purchase, boundary issue, government-land concern, correction, historical research

Do not require Aadhaar or PAN to start a document checklist. Do not collect identity documents unless a specific official process requires them and the user chooses to proceed.

If the user knows only a street address, treat it as a lead, not a parcel identity. Ask the user to obtain the survey locator through official local-body/property-tax/registration records or the relevant survey office. Do not geocode an address into a definitive survey number.

## 3. Classify the land-record pathway

### Rural revenue land
Typical record set:
- A-Register
- Chitta / Patta
- FMB sketch
- Village map
- e-Adangal, where relevant to cultivation/use
- Patta transfer history, if available and within its stated coverage

### Urban town-survey land
Typical record set:
- TSLR extract
- Town Survey FMB / sketch
- Town survey block map
- Old-to-current correlation statement, if old identifiers are involved
- Relevant municipal property-tax record as a separate civic record, not title proof

### Grama Natham
Do not assume the ordinary rural online record set is complete. Check Natham A-Register, Natham Chitta, Natham FMB and original settlement records. Confirm whether current online records cover the specific village and record generation. If a record is absent online, route to the Taluk Office, District Survey Office or Tamil Nadu Archives according to record age and custody.

### Historical / pre-UDR / settlement records
Potential sources:
- Taluk Office for specified current UDR records
- District Collectorate / District Survey Office for older settlement and pre-UDR material
- Tamil Nadu Archives, Egmore for records specifically held there, including original UDR and Natham FMB records in the district custody example
- Central Survey Office, Chennai for original Town Survey records in the district custody example

Never generalise one district's record custody table to all districts. Check the current district's official survey page and confirm before a physical visit or RTI.

## 4. Official access routes

### A. Tamil Nadu e-Services land portal
Official entry point: https://eservices.tn.gov.in/eservicesnew/

Chengalpattu District lists:
- Patta and FMB / Chitta / TSLR extracts
- A-Register extract
- Patta verification
- Poramboke verification

The district page points to the same state portal. The user should select the correct land category and administrative identifiers. The product should store the portal URL, access date, selected locator and exact record retrieved.

### B. Integrated Land Record (ILR)
Tamil Nadu NIC announced ILR on 4 March 2026 as a single digitised document combining textual Record of Rights, FMB/maps and Chitta. Treat it as a consolidated access format, not a new title instrument and not proof that all historic records or every land category are included.

### C. Patta Transfer History
Tamil Nadu NIC described this service as showing online patta transfers from 2016 onwards for private lands. It is not a complete history of all historical ownership changes, registered conveyances, court proceedings or unregistered interests. The service's coverage statement must appear next to every result.

### D. e-Sevai
The published service list includes:
- REV-501: Tamil Nilam Full Field Patta Transfer
- REV-502: Tamil Nilam Joint Patta Transfer
- REV-503: Tamil Nilam Subdivision
- REV-701: Grievance Day Petition
- REV-702: A-Register extract
- REV-703: Chitta extract

The listed service charge in the currently indexed catalogue is ₹60 for REV-501/502/503 and ₹20 for REV-701/702/703. These amounts are a dated catalogue observation, not a guaranteed current fee. Confirm the fee and availability on the live e-Sevai portal or authorised centre before payment. Obtain a receipt and application number.

A July 2026 public advisory reported that patta-transfer applications are processed through e-Sevai and should not be submitted as ordinary grievance petitions. Treat that as an important routing warning, but verify current official advisory and live portal instructions.

### E. Registration Department / TNREGINET
Official portal: https://tnreginet.gov.in/portal/

Use it for registration-related searches and services, including EC search/view and certified-copy routes exposed by the portal. Do not treat an EC as a complete title report:
- Search scope depends on names, identifiers, jurisdiction, SRO and period.
- Indexing, spelling and identifier errors can affect retrieval.
- A nil result does not prove there are no claims, court orders, unregistered arrangements, possession disputes or interests outside the search scope.
- Obtain certified copies of relevant registered instruments when needed.
- Check the original instrument and registration particulars; do not rely only on OCR or a portal summary.

### F. Physical records and RTI
If the required record is not available online:
1. Identify the record name, period and likely custodian.
2. Check the district Survey and Land Records page for the record-custody list.
3. Ask the relevant office how to inspect or obtain a certified copy, and what application/fee applies.
4. If records are held by another office, request transfer or file a focused RTI with the Public Information Officer for the identified custodian.
5. Keep application, acknowledgement, fee receipt, response, transfer notice and appeal chronology.
6. Use RTI to obtain existing records or information held by the public authority. Do not ask the PIO to decide ownership, create a new survey correlation or give legal advice.

## 5. Verification protocol

For each downloaded or obtained item, record:
- Issuing/hosting authority
- Portal or physical office
- Record type and land category
- District, taluk, village/town, ward/block and survey/subdivision
- Search parameters exactly as entered
- Date/time obtained
- File name, page count, checksum
- Digital signature status, if present and technically verifiable
- QR payload, resolved domain and official response, if applicable
- Whether it is a view extract, digitally signed extract, certified copy, ordinary scan or user-supplied copy
- Coverage limitation and next verification step

### QR and digital signature
A QR code that decodes is not itself verification. Check the destination domain and the record returned by the issuing authority. A screenshot or scanned image of a signature is not a cryptographic digital signature. A valid cryptographic signature establishes integrity and signer identity within its certificate context, not title or factual correctness of all fields.

A 2023 report described Tamil Nadu's digitally signed, QR-coded online A-Register and Patta records as valid without further attestation in areas where the online system was fully implemented. Because the underlying government order/circular must be authenticated and scope checked, the product should not make a universal attestation exemption claim from the news report alone.

## 6. Record comparison and discrepancy routing

| Observed issue | First action | Route if unresolved |
|---|---|---|
| Patta/Chitta unavailable online | Confirm land category, village and identifiers | Taluk Office / Survey Office |
| A-Register and Chitta differ | Preserve both versions and retrieval dates | Tahsildar / record custodian; legal review if rights disputed |
| A-Register and FMB extent differ | Check units, subdivision and map version; do not auto-correct | Surveyor / Survey and Land Records authority |
| Old and new survey numbers differ | Obtain official correlation statement and supporting records | District Survey Office / Taluk Surveyor |
| Urban TSLR differs from rural record | Confirm whether jurisdiction or survey system changed | Town Survey / District Survey Office |
| Natham record missing | Identify original/current Natham record custodian | Taluk Office / District Survey Office / Archives |
| EC omits known deed | Check SRO, period, party spelling, document number and certified copy | Sub-Registrar / District Registrar as appropriate |
| Patta transfer rejected or objection raised | Obtain written order, application file and reasons | Appeal/revision route only after checking current governing rule and order |
| Competing heirs or title claims | Preserve documents and orders; avoid revenue-only title conclusion | Civil advocate / competent court |
| Government/poramboke classification concern | Obtain A-Register, settlement records, FMB/map, assignment/alienation order and relevant authority records | Revenue and Survey authorities; advocate if rights contested |

## 7. Escalation map

- Record extract or application status: relevant portal / authorised e-Sevai centre.
- Current revenue entry and mutation: Tahsildar / designated revenue authority.
- Survey sketch, subdivision, correlation or boundary measurement: Taluk Surveyor / Assistant Director of Survey and Land Records, according to jurisdiction.
- Historical record custody: district Survey Office, Collectorate or Tamil Nadu Archives, depending on record type and period.
- Registered deed / EC / certified copy: jurisdictional Sub-Registrar Office / Registration Department.
- Patta-transfer appeal: follow the applicable statute, rules, current government orders and the written order's appeal instructions. The CLA webpage describes RSO 31.8(A) and notes a 2008 withdrawal of second-revision powers. Do not automatically direct every matter to CLA.
- Substantive ownership dispute, inheritance dispute, cancellation of deed, injunction or declaration: civil advocate and competent court.
- RTI: PIO of the authority holding the record, then the statutory first/second appeal route if necessary.

## 8. Chengalpattu / Tambaram pilot notes

The Chengalpattu District Survey & Land Records page, last updated 6 August 2026, reports:
- Tamil Nilam A-Register and Chitta/Adangal online management across district taluks.
- Natham and urban land-record details computerised and brought to online management.
- Digitised FMS uploaded to the NIC central server after replication in eight taluks.
- Online Patta Transfer implemented and monitored.
- Land Records Management Centres created in eight taluks, with further expansion stated as planned.
- Village-map mosaicing still described as in progress.

These are district-reported programme status statements, not a guarantee that every historic page is complete or error-free.

The district publishes urban survey correlation statements for Tambaram Wards A-I and Pallavaram Wards A-C and F-H. The platform should index these as dated source documents, preserve their page images and avoid assuming every ward or revision is represented.

Published district contact directory (verify before use):
- Tahsildar, Tambaram: 044-22382210
- RDO, Tambaram: 044-22410050
- District Survey Office: Collectorate Campus, Chengalpattu

The exact office for a parcel depends on its revenue village, taluk, town-survey jurisdiction and record type. Do not route all West Tambaram property matters to one office without checking the parcel locator.

## 9. Citizen evidence pack

Generate a checklist, not a title certificate:
- Parcel locator sheet
- Current revenue extracts
- Relevant FMB / TSLR / block map
- Old-to-current correlation evidence
- Registered deed chain and certified copies
- EC search scope and result
- Patta transfer history with coverage caveat
- Relevant court orders / litigation searches
- Assignment, alienation, acquisition or government-land records where relevant
- Physical survey report where boundary/extent is material
- Missing records and office requests
- Discrepancy register
- Professional review notes

## 10. Acceptance tests

1. Rural parcel routes to rural record set.
2. Urban parcel routes to TSLR and block map.
3. Natham parcel does not assume complete online availability.
4. Historic survey identifier triggers correlation lookup.
5. Address-only input does not create a definitive parcel ID.
6. ILR is not described as title certification.
7. Patta Transfer History displays its 2016-onwards/private-land scope.
8. EC nil result displays search scope and limitations.
9. QR decode alone does not mark a document verified.
10. Digitally signed extract is distinguished from scan/printout.
11. District custody list is not generalised statewide.
12. Current e-Sevai fee is rechecked before quoting.
13. Patta transfer application is not routed as ordinary grievance.
14. Appeal destination is based on order type and current rule.
15. Title dispute is routed to legal review, not resolved by mutation workflow.
16. RTI request asks for existing identifiable records.
17. Every item records source, retrieval date and search parameters.
18. User can export an evidence pack with unresolved items clearly labelled.

## 11. Sources

- Tamil Nadu NIC, ILR and Patta Transfer History launch, 4 March 2026: https://tn.nic.in/event/additional-land-records-services-launch-by-honourable-minister-for-revenue-and-disaster-management-tamil-nadu/
- Tamil Nadu e-Services land portal: https://eservices.tn.gov.in/eservicesnew/
- Chengalpattu District e-Services land: https://chengalpattu.nic.in/service/e-services-anytime-anywhere-land/
- Chengalpattu Survey & Land Records: https://chengalpattu.nic.in/departments/survey-land-records/
- Chengalpattu urban survey correlation statements: https://chengalpattu.nic.in/survey-correlation-statement-of-urban-land-records/
- Chengalpattu contact directory: https://chengalpattu.nic.in/contact-directory/
- Tamil Nadu e-Sevai service catalogue: https://www.tnesevai.tn.gov.in/citizen/EsevaiServiceList.html
- Tamil Nadu Registration Department: https://tnreginet.gov.in/portal/
- Commissionerate of Land Administration, Patta Transfer: https://cla.tn.gov.in/patta_transfer.html
- CLA, functions and authority: https://cla.tn.gov.in/clap/
- Tamil Nadu Archives citizen services: https://www.tamilnaduarchives.tn.gov.in/WEB/EN/PAGE/ABOUT/CITIZEN

Related workflows: [Buyer due diligence](buyer-due-diligence.md), [Inheritance to patta mutation](inheritance-to-patta-mutation.md), [Government land and waterbody checks](government-land-waterbody-assigned-land.md).
