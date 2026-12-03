# ADR-006: Cloud-Ready Modular Architecture and Operational Standards

- Status: Accepted as guiding architecture direction
- Date: 2026-12-03
- Decision owners: Project maintainers

## Context

Tamil Nadu Land Intelligence must support a reliable citizen-facing mobile application, document processing workloads, evidence-linked AI features and a contributor-friendly open-source development experience. It must be practical to run locally and deploy securely to cloud infrastructure.

Operational patterns observed in mature enterprise applications are useful when adapted to this project's needs. Examples include end-to-end request correlation, service-level monitoring, controlled caching, asynchronous processing, retry handling, dependency health checks and safe deployment practices.

The project is early-stage. It does not yet have measured production traffic, a selected cloud vendor, a production identity provider, an object-storage provider or a queue platform. Prematurely adopting a distributed microservices platform would increase cost and operational complexity.

## Decision

Adopt a cloud-ready modular architecture with these constraints:

1. Start with a modular backend, not a fleet of independently deployed microservices.
2. Separate long-running OCR, rendering and bulk processing from synchronous API requests through background workers when those workflows are implemented.
3. Use PostgreSQL for durable relational state and private object storage for original files and derivatives.
4. Define provider-neutral interfaces for storage, queues, OCR, AI and maps where they preserve useful portability.
5. Use OpenTelemetry-compatible traces, metrics and structured logs with correlation across API and worker boundaries.
6. Design background jobs for idempotency, bounded retries, backoff, timeout, replay and failed-job inspection.
7. Introduce caching only with explicit ownership, TTL, invalidation, privacy and stale-data rules.
8. Secure every case and document operation with server-side authorization and private infrastructure.
9. Automate formatting, tests, security checks, deployment and infrastructure changes through reviewed pipelines.
10. Choose cloud services based on operational value, India-region suitability, security, data handling, cost and exit options.

## Consequences

### Positive

- Local contributors can develop without mandatory paid cloud accounts.
- API and worker capacity can scale independently.
- Failures become easier to trace across components.
- Processing can recover safely from transient dependency failures.
- Cloud services can be adopted incrementally.
- The architecture avoids early microservice and Kubernetes overhead.

### Trade-offs

- Adapters and observability conventions require initial design effort.
- A durable queue and operational tooling add complexity when introduced.
- Provider neutrality may limit use of some provider-specific features.
- SLOs and autoscaling thresholds must wait for realistic measurements.

## Not decided yet

- Cloud provider and region.
- Production identity provider.
- Object storage and encryption-key management service.
- Queue or event-broker technology.
- Container hosting or serverless deployment model.
- Infrastructure-as-code tool.
- Observability backend.
- Retention, backup and disaster-recovery objectives.

These decisions require a documented comparison and cost/security review. No production cloud resources are implied by this ADR.

## Guardrails

- Do not introduce Kubernetes, Kafka or multi-region active-active without a measured requirement.
- Do not put private citizen data in shared caches or telemetry.
- Do not allow optional AI/OCR or external government sources to become a single point of failure for basic case access.
- Do not describe a component as deployed, scalable or production-ready until it has been implemented and verified.
- Keep legal and property conclusions evidence-linked and human-reviewable.
