# Citizen Investigation Workflow

```mermaid
flowchart TD
 A[Citizen describes situation] --> B[Identify property and question]
 B --> C[Ask focused clarifying questions]
 C --> D[Collect relevant documents]
 D --> E[OCR and extract fields]
 E --> F[Citizen reviews extracted facts]
 F --> G[Compare records and chronology]
 G --> H[Retrieve verified official sources]
 H --> I[Generate evidence-linked explanation]
 I --> J[Show gaps, risks and next steps]
 J --> K[Professional or authority escalation when needed]
```

## Intake
Ask only what changes the analysis: property location, urban/rural context, survey and subdivision numbers if known, transaction type, dates, parties, current record status, and the exact outcome the user seeks.

## Evidence handling
- Keep original upload immutable.
- Store OCR output separately from user-confirmed facts.
- Link each extracted field to its source page and location.
- Record corrections and who confirmed them.
- Compare records without silently normalising away meaningful differences.

## Response format
1. What you told us.
2. What the documents show.
3. What matches.
4. What differs or is missing.
5. What the difference might mean.
6. What cannot be concluded.
7. Documents or facts still needed.
8. Suggested next steps and the relevant authority to verify.
9. Official sources and date checked.
10. When to consult an advocate or surveyor.
