# ADR 0008: Cloud provider evaluation for India deployment

- Status: Proposed evaluation baseline. No provider selected.
- Date: 2026-12-04
- Scope: Initial production deployment for Tamil Nadu Land Intelligence.
- Related: [ADR 0006: Cloud-ready modular architecture](0006-cloud-ready-modular-architecture.md), [Backup, restore and retention policy](../../backend/docs/backup-restore-retention.md).

## Context

The application handles parcel identifiers, case workspaces, document uploads, evidence provenance, geographic data and potentially personal information. The initial deployment needs a managed PostgreSQL service with PostGIS, private object storage, background processing, secrets and key management, logs, metrics, backups and a deployable API.

The project has not selected a cloud provider, region, production hosting model, retention period, RPO or RTO. This document narrows the evaluation without creating a premature commitment.

## India region candidates

| Provider | India regions to evaluate | Relevant managed services |
| --- | --- | --- |
| AWS | Asia Pacific (Mumbai), Asia Pacific (Hyderabad) | RDS for PostgreSQL, S3, ECS or App Runner, SQS, KMS, Secrets Manager, CloudWatch |
| Google Cloud | Mumbai (asia-south1), Delhi (asia-south2) | Cloud SQL for PostgreSQL, Cloud Storage, Cloud Run, Pub/Sub, Cloud KMS, Secret Manager, Cloud Logging and Monitoring |
| Microsoft Azure | Central India, South India | Azure Database for PostgreSQL Flexible Server, Blob Storage, Container Apps or App Service, Service Bus, Key Vault, Azure Monitor |

These are candidate regions, not a statement that every listed service or feature is available in every region or SKU. Verify service-by-region availability, supported PostgreSQL and PostGIS versions, high-availability mode, backup location controls, private networking and quotas before procurement.

## Evaluation criteria

Score each provider using the same workload and assumptions. Do not compare headline compute prices alone.

1. Data location and control
   - Keep primary database, uploaded documents, backups, logs and encryption keys in approved locations.
   - Record every cross-region or global control-plane dependency.
   - Review applicable Indian privacy, sector, government-record and contractual requirements with qualified counsel. Do not assume that a cloud region alone establishes compliance.

2. PostgreSQL and PostGIS
   - Confirm supported PostgreSQL major versions and PostGIS extension versions.
   - Verify required extensions, connection limits, private connectivity, point-in-time recovery, maintenance controls and upgrade paths.
   - Test representative parcel geometry queries and index performance.

3. Document storage
   - Private-by-default buckets or containers.
   - Versioning, lifecycle controls, encryption, object lock or equivalent protection where justified.
   - Signed, short-lived upload and download access.
   - Audit logs and a tested deletion process that includes backup expiry.

4. Application and worker hosting
   - Run the modular Node.js API and asynchronous workers without introducing Kubernetes by default.
   - Support private database access, health checks, graceful shutdown, autoscaling limits and controlled deployments.
   - Keep OCR, malware scanning and future AI integrations behind replaceable adapters.

5. Reliability and recovery
   - Multi-zone database availability where affordable and supported.
   - Documented backup location, retention, restore procedure and restore testing.
   - Define RPO and RTO from product requirements before choosing a tier.
   - Separate production credentials and backup permissions.

6. Security and operations
   - IAM roles with least privilege, managed secrets and key management.
   - Private networking, TLS, audit trails, vulnerability scanning and centralized observability.
   - Clear incident support, service quotas and operational ownership.

7. Total cost
   - Estimate a realistic monthly bill for database compute and storage, backup storage, object storage, API compute, worker compute, queue operations, logs, network egress, support and taxes.
   - Model low, expected and peak usage.
   - Include engineering time and operational complexity, not only infrastructure charges.
   - Run a short proof of concept before selecting a long-term commitment.

## Initial assessment

### AWS

Strengths:
- Two India regions are available for evaluation, Mumbai and Hyderabad.
- RDS for PostgreSQL documents PostGIS support.
- S3 has regional endpoints in both India regions.
- Broad managed building blocks for queues, compute, identity, secrets and monitoring.

Risks and checks:
- Confirm the exact RDS engine and PostGIS versions, HA options, backup behavior and service availability in the selected region.
- Compare ECS/Fargate, App Runner and other supported hosting options using actual operational needs.
- Hyderabad is opt-in in AWS accounts, so enablement and service availability need checking.

### Google Cloud

Strengths:
- Cloud SQL for PostgreSQL lists Mumbai and Delhi.
- Cloud Run is a potential low-operations fit for the API and workers.
- Cloud Storage, Pub/Sub, Secret Manager and Cloud KMS provide managed building blocks.

Risks and checks:
- Confirm PostGIS extension/version support and all required Cloud SQL features for the selected edition and region.
- Confirm Cloud Run, Pub/Sub and other required products in the selected region.
- Validate network egress, logging and database connection costs.

### Microsoft Azure

Strengths:
- Azure Database for PostgreSQL Flexible Server lists Central India and South India.
- Blob Storage, Key Vault, Service Bus and Azure Monitor provide the core platform services.
- Worth evaluating if customer, institutional or future enterprise integrations favor the Microsoft ecosystem.

Risks and checks:
- Confirm the selected region supports the required compute generation, HA mode, backup configuration and PostGIS version.
- Verify the exact availability of the chosen application hosting service and messaging tier in the same region.
- Include networking and monitoring costs in the estimate.

## Provisional direction

Keep the application provider-neutral. Take AWS and Google Cloud into the first cost and capability proof of concept. Keep Azure as a valid candidate and include it if enterprise requirements, pricing or regional capabilities make it competitive.

This is a shortlist for testing, not a final provider decision. Do not create production cloud resources until the following gates pass:

- A documented data classification and location policy.
- A provider-by-provider service availability check for the selected region.
- A monthly cost model at low, expected and peak usage.
- A working proof of concept for PostgreSQL/PostGIS, private document storage, API hosting and background jobs.
- A successful database and object-storage restore exercise.
- Approved RPO, RTO, retention and deletion requirements.
- Security review of IAM, network boundaries, encryption, audit logs and operational access.

## Proof-of-concept acceptance tests

1. Deploy the API and one worker into a private network.
2. Connect to managed PostgreSQL without exposing the database publicly.
3. Install and query PostGIS using representative Tamil Nadu parcel geometry.
4. Upload, scan, retrieve and delete a private document using short-lived access.
5. Verify that application credentials cannot delete or alter backup copies.
6. Restore database and object data into an isolated environment and verify integrity.
7. Capture p50/p95 API latency, database query latency, worker throughput and monthly cost estimates.
8. Export logs, metrics and traces in a portable format.

## Regulatory note

The Digital Personal Data Protection Act, 2023 and the Digital Personal Data Protection Rules, 2025 must be included in the privacy and security review. The commencement schedule is phased. This ADR is not a legal interpretation and does not claim that all data must be hosted in India. Confirm applicable obligations for the actual data categories, processing purposes, users, contracts and any sector-specific rules before launch.

## Sources

- AWS India regions: https://aws.amazon.com/local/india/
- AWS region availability: https://docs.aws.amazon.com/global-infrastructure/latest/regions/aws-regions.html
- AWS S3 regional endpoints: https://docs.aws.amazon.com/general/latest/gr/s3.html
- AWS RDS PostGIS: https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/Appendix.PostgreSQL.CommonDBATasks.PostGIS.html
- Google Cloud locations: https://cloud.google.com/about/locations/
- Cloud SQL PostgreSQL regions: https://docs.cloud.google.com/sql/docs/postgres/locations
- Azure Database for PostgreSQL overview and regional availability: https://learn.microsoft.com/en-us/azure/postgresql/flexible-server/overview
- MeitY DPDP Rules, 2025: https://www.meity.gov.in/documents/act-and-policies/digital-personal-data-protection-rules-2025-gDOxUjMtQWa

## Decision

Deferred. No provider or production region is selected by this ADR.
