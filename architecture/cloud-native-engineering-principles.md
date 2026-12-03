# Cloud-Native Engineering Principles

Status: adopted as guiding principles. Specific cloud vendors and managed services remain undecided.

## Purpose

Build a cloud-enabled platform that is straightforward to run locally, secure to operate, observable, resilient under failure, and affordable as usage grows. Cloud adoption must reduce operational burden or improve user outcomes. It is not a reason to add infrastructure without a demonstrated need.

## Architecture approach

### Start modular, separate by workload

Begin with a modular backend and explicit domain boundaries. Keep API request handling separate from long-running document processing. Introduce independently deployable services only when security boundaries, scaling patterns, release cadence or operational evidence justify the split.

Initial logical modules:

- Identity and case access.
- Case and parcel workspace.
- Document intake and private storage.
- OCR and document processing workers.
- Evidence extraction and human review.
- Comparison and discrepancy analysis.
- Grounded Q&A and source retrieval.
- Official-source catalogue and freshness checks.
- Notifications and audit.

These are logical boundaries, not a commitment to deploy each as a microservice.

### Local-first developer experience

Every cloud-dependent capability must have a documented local development path.

- Use containers or compose-based dependencies when they materially simplify setup.
- Provide synthetic seed data and disposable local infrastructure.
- Keep local and cloud configuration separate.
- Do not require a paid cloud account to run unit tests or explore the basic application.
- Use interfaces and adapters for object storage, queues, OCR engines, maps and AI providers.
- Document any feature that requires a real cloud service or external credentials.

## Cloud deployment principles

- Keep compute stateless where practical. Store durable state in PostgreSQL and private object storage.
- Use managed PostgreSQL and object storage when operating them ourselves would create unnecessary risk or toil.
- Separate development, staging and production accounts/projects and credentials.
- Keep databases, queues and object storage private. Expose only required application entry points.
- Use workload identity or managed identities where supported. Avoid long-lived cloud credentials.
- Store secrets in a managed secret store, never in source control or mobile binaries.
- Encrypt data in transit and at rest. Define key ownership, rotation and recovery.
- Deploy infrastructure from reviewed, version-controlled configuration.
- Keep provider-specific resources behind documented adapters where portability has practical value.
- Select a cloud provider only after comparing India-region availability, data residency requirements, managed PostgreSQL, object storage, queueing, observability, security controls, pricing and exit costs.

## Observability by default

Use OpenTelemetry-compatible instrumentation so traces, metrics and logs are not tightly coupled to one monitoring vendor.

Every API request and background job should carry a correlation or trace context across service boundaries. Record:

- Request and job identifiers.
- Operation name and outcome.
- Duration and bounded error category.
- Retry count and dependency status.
- Processing stage and safe document/job identifiers.

Never log document contents, OCR text, identity numbers, access tokens, signed URLs or raw personal data. Telemetry must not block core work or cause a service failure if the telemetry collector is unavailable.

Initial service indicators:

- API availability and request latency percentiles.
- Error rate by route and dependency.
- Database pool saturation and query latency.
- Queue depth, oldest job age, processing duration and retry count.
- OCR success, failure and manual-review rates by engine/version.
- Upload rejection and malware-scan outcomes.
- Storage and compute cost per completed workflow.

Define user-facing service-level objectives only after collecting a baseline and understanding the pilot's needs. Avoid arbitrary availability promises.

## Background processing and event flow

Long-running OCR, rendering, document conversion, large comparisons and bulk source refreshes must not hold open mobile API requests.

Use a durable queue when asynchronous processing is introduced. Design every job for:

- A stable job ID and idempotency key.
- Explicit state transitions and attempt limits.
- Bounded retries with exponential backoff and jitter.
- Timeouts and cancellation where safe.
- Dead-letter or failed-job handling with operator visibility.
- Safe replay after fixing a defect.
- Versioned payload contracts.
- Audit events for meaningful state changes.

Use a transactional outbox when a database change must reliably publish an event. Do not introduce a streaming platform until throughput, fan-out or replay requirements justify its operational cost.

## Caching

Cache only data whose freshness and privacy rules are understood.

- Begin with small, explicit caches for public reference data, configuration and expensive repeatable lookups.
- Define owner, key, TTL, invalidation rule and stale-data behaviour for every cache.
- Version cache keys when source or schema semantics change.
- Avoid caching private citizen documents or case data in shared caches.
- Do not treat a cache hit as proof that an official record is current.
- Provide safe cache bypass and refresh paths for support and verification.
- Measure hit rate, stale responses, eviction and backend load before tuning.

## Resilience and dependency protection

- Set explicit connection, request and job timeouts.
- Retry only transient failures and only when the operation is idempotent.
- Use exponential backoff with jitter and retry budgets.
- Add circuit breakers or concurrency limits where a failing dependency can exhaust the service.
- Apply rate limits and backpressure to protect shared dependencies.
- Return clear partial/unavailable states rather than inventing results.
- Keep user-facing workflows usable when optional AI, OCR, map or external-source services are unavailable.
- Test backup restoration and failure recovery, not only successful requests.

## Security, privacy and data lifecycle

- Authenticate with a standards-based identity provider. Authorize every case and document operation on the server.
- Enforce tenant and case isolation at API and data layers.
- Use private object storage and short-lived, scoped download/upload access.
- Scan and validate files before processing. Treat documents and extracted text as untrusted input.
- Separate originals, derivatives, OCR output, human corrections, embeddings and exports.
- Keep immutable provenance where needed, while supporting deletion obligations across derived data and backups according to the approved retention policy.
- Minimise collection of personal data. Do not collect Aadhaar or PAN for ordinary document understanding.
- Never use citizen records to train models by default.
- Maintain metadata-only audit trails and redacted operational logs.

## Delivery and operations

- Run formatting, static analysis, unit tests, integration tests and security checks in CI.
- Build immutable versioned artifacts.
- Promote the same artifact through environments.
- Use health/readiness checks and graceful shutdown.
- Prefer small deployments with rollback capability.
- Use infrastructure as code after the initial cloud provider and deployment shape are selected.
- Keep operational runbooks for migrations, queue backlogs, failed OCR jobs, storage incidents, restore, credential rotation and rollback.
- Alert on user impact and actionable thresholds, not every noisy log line.

## Cost discipline

- Start with managed services that remove meaningful operational burden, not premium tiers by default.
- Set budgets and alerts before enabling paid cloud resources.
- Apply lifecycle policies to temporary derivatives and processing artefacts.
- Scale workers independently from API instances.
- Use queue depth and oldest-job age to guide worker scaling.
- Track cost per successful document workflow and per active case.
- Avoid Kubernetes, multi-region active-active, always-on streaming clusters and complex service meshes until measurable needs justify them.

## Adoption sequence

1. Local reproducibility, clean configuration and CI.
2. Backend health, structured logs, request IDs and database monitoring.
3. Secure cloud foundation: identity, private database, private object storage, secrets and backups.
4. API and worker deployment with health checks and controlled releases.
5. OpenTelemetry traces and service metrics across API, database and jobs.
6. Durable queue, idempotent processing, retries and failed-job operations.
7. Carefully scoped caching with freshness rules.
8. Autoscaling, cost optimisation and disaster-recovery targets based on pilot evidence.

## References

- [AWS Well-Architected operational excellence](https://docs.aws.amazon.com/wellarchitected/latest/framework/ops-design-principles.html)
- [AWS Well-Architected reliability](https://docs.aws.amazon.com/wellarchitected/latest/framework/reliability.html)
- [Google Cloud Well-Architected reliability](https://docs.cloud.google.com/architecture/framework/reliability)
- [AWS application telemetry guidance](https://docs.aws.amazon.com/wellarchitected/2024-06-27/framework/ops_observability_application_telemetry.html)

These references inform the engineering principles. They do not select a cloud vendor or replace a project-specific threat model.
