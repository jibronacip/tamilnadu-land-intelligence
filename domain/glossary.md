# Working Glossary

Keep Tamil terms in the data model. Translations are explanatory labels, not replacements for the source wording. Have a Tamil Nadu revenue/survey subject-matter reviewer validate definitions.

| Term | Working explanation | Product handling |
|---|---|---|
| Patta | Revenue record/passbook associated with landholder and land particulars | Capture exact fields, issue/update date, verification |
| Chitta | Revenue record historically associated with landholding/classification details | Verify current portal representation and applicability |
| Adangal | Village account record with cultivation/land-use related entries | Capture period and exact fields; do not treat as title |
| A-Register | Village land register containing survey and classification particulars | Preserve original field labels and values |
| TSLR | Town Survey Land Register for urban survey contexts | Confirm urban survey jurisdiction |
| FMB | Field Measurement Book sketch/measurement record | Preserve image, scale, dimensions, survey references |
| EC | Encumbrance Certificate search result for a defined search scope and period | Store exact search parameters and limitations |
| SRO | Sub-Registrar Office | Map by jurisdiction and transaction record |
| Nanjai | Tamil land classification term commonly associated with wet land | Never infer current legal classification without the relevant record |
| Punjai | Tamil land classification term commonly associated with dry land | Preserve source term and official classification |
| Natham | Separate dwelling-site settlement and record context in Tamil Nadu; the exact classification and record set depend on settlement history and locality | Route to Natham-specific intake; distinguish Natham A-Register, Natham Chitta/Adangal, settlement/patta orders, and urban correlation records |
| Poramboke | Government/public-use classification term used in revenue records | Do not equate label alone with final legal status; verify record and applicable law |
| Survey number | Parcel identifier in a survey record | Store as text, not integer |
| Subdivision | A parcel subdivision identifier | Store as structured text and preserve source formatting |
| Mutation | Change to a revenue record following an event/application | Record date, reason, order, and authority separately from title transfer |

## Units and geometry
Preserve raw area expressions. Store parsed values with explicit unit and conversion provenance. Common Tamil Nadu land units may include hectare, are, square metre, square feet, acre, cent, and local expressions. Validate conversion constants and rounding policy before production use.

## Name normalisation
Never overwrite the original Tamil/English spelling. Store transliteration, normalised search key, and user-confirmed alias as separate fields with provenance.
