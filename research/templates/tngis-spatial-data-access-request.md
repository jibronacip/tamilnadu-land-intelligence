# TNGIS / TNeGA Spatial Data Access Request Template

Use this template only after identifying the exact layer or dataset in the official TNGIS catalogue. This is a draft for review, not a submitted request. Do not include personal land records or private parcel information.

## Recipient

Directorate of e-Governance / Tamil Nadu e-Governance Agency  
TNGIS Support  
Email: tngis.support@tn.gov.in

Copy the relevant department that owns the dataset, once identified.

## Subject

Request for written permission to evaluate and integrate specified Tamil Nadu spatial datasets in a commercial land-information application

## Request

We are developing Tamil Nadu Land Intelligence, a citizen-facing application intended to help users organise land records, compare source documents, understand survey-number relationships and identify missing evidence. The application does not certify title, determine ownership or replace government records or professional survey/legal services.

We request guidance and written permission, where available, for the following specific dataset(s):

| Field | Details to complete |
|---|---|
| Dataset / layer name | [Exact catalogue name and layer ID] |
| Owning department | [Department / custodian] |
| Geographic coverage | [District, taluk, village / ward] |
| Intended access method | [WMS / WFS / API / approved download] |
| Intended use | [Internal evaluation / commercial application display / analysis] |
| Expected query volume | [Estimated requests per day and peak rate] |
| Refresh frequency | [On demand / daily / weekly / other] |
| Hosting location | [Proposed India region, if selected] |
| Retention | [Raw source and derived-data retention proposal] |

Please confirm the following separately:

1. Whether the named dataset is available for third-party application integration and who is the authoritative data owner.
2. Whether a private commercial application is permitted to access the dataset through the proposed method.
3. Whether automated requests, bulk download and periodic refresh are permitted, including any rate limits.
4. Whether raw data may be stored, and the permitted storage duration and location.
5. Whether geometry transformation, reprojection, validation, indexing and creation of derived datasets are permitted.
6. Whether the data may be displayed to end users in a commercial application, including paid tiers.
7. Whether caching, offline access, map-tile generation and derivative exports are permitted.
8. Whether any fields, layers or locations must be suppressed, generalized or excluded.
9. Required attribution, disclaimers, fees, security controls, audit logs and approval conditions.
10. The dataset's CRS, scale, positional accuracy, coverage, publication/effective date and update cadence.
11. The process for reporting errors and receiving corrections or revocation notices.
12. Whether permission from the contributing department is also required, and the correct contact for that approval.

We will preserve source attribution and metadata, distinguish official-source data from user-submitted or synthetic geometry, and avoid presenting any map layer as a title certificate or conclusive proof of a legal boundary.

Please share the applicable application form, data-sharing agreement, technical API documentation and approval workflow.

Regards,  
[Name]  
[Organisation / project]  
[Official email and phone]  
[Website / project repository, if appropriate]

## Internal checklist before sending

- [ ] Confirm exact dataset and layer IDs from the TNGIS catalogue.
- [ ] Confirm owning department from dataset metadata.
- [ ] Remove any unsupported claim about accuracy, completeness or legal status.
- [ ] Specify the commercial use and intended display clearly.
- [ ] Obtain legal/privacy review of the request and proposed data handling.
- [ ] Keep the response, agreement and approval reference in the dataset's provenance record.
- [ ] Do not ingest production data until every required permission is explicit.
