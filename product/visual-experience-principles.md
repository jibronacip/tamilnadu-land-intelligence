# Visual Experience Principles

Status: product direction, not a commitment to ship advanced rendering in the first MVP.

## Product direction

The application should feel current, polished, responsive and trustworthy. It should not resemble a legacy government form portal. The visual language should support confidence through clarity, not decoration.

Build a strong 2D experience first, with a deliberate path to spatial, 2.5D and 3D capabilities.

## Visual principles

- Modern, calm, high-quality interface with clear typography and deliberate spacing.
- Strong information hierarchy for documents, evidence, discrepancies and actions.
- Rich but restrained motion. Motion should explain state changes or spatial relationships.
- Useful micro-interactions for upload, scanning, field confirmation and comparison.
- Tamil and English typography must both feel first-class.
- Light and dark themes should be supported by design tokens.
- Responsive layouts for phones, tablets and desktop review.
- Accessible contrast, text scaling, screen-reader semantics and reduced-motion support.
- Avoid excessive glass effects, gradients, parallax and 3D decoration that harms readability.
- Never use colour alone to indicate legal or evidence status.

## Where advanced visuals add real value

1. Document workspace: page thumbnails, field highlights, side-by-side comparison and animated focus transitions.
2. Parcel explorer: map with sourced parcel geometry, survey references and nearby context.
3. Spatial record comparison: layered map views for FMB, town survey map and approved geospatial sources, with clear source and accuracy labels.
4. 2.5D/3D context: optional extruded building footprints or terrain where reliable data exists.
5. Property model: future interactive 3D scene for orientation and spatial understanding, never as proof of title, boundaries or ownership.
6. Evidence graph: animated relationship view for deed, EC, patta events, survey references and court records. Every edge must open its source.
7. Guided workflows: purposeful animation for progress, document processing and action-plan completion.

## Progressive capability levels

- Level 0: polished Flutter UI, design tokens, vector icons, responsive layouts and accessible motion.
- Level 1: high-quality document canvas, transitions, interactive charts and 2D maps.
- Level 2: spatial layers, parcel overlays and MapLibre vector rendering.
- Level 3: optional 2.5D buildings/extrusions and map camera tilt where geometry and attribution are reliable.
- Level 4: dedicated 3D scene module for GLB assets, interactive inspection and future parcel context.

Do not skip levels because a 3D demo looks impressive.

## Design system foundation

Create reusable tokens for:
- colour roles, including surface, text, border, action, warning and evidence states;
- typography families and sizes, including Tamil fallback fonts;
- spacing, layout grid, corner radius, elevation and border;
- motion duration, easing and reduced-motion alternatives;
- icon size, stroke and semantic meaning;
- breakpoints and adaptive navigation.

Create reusable components:
- CaseHeader, ParcelIdentityCard, EvidenceStatus, DocumentCard, DocumentViewer, ExtractionField, SourceCitation, ComparisonRow, IssueCard, ActionItem, MapPanel, EmptyState, ProcessingState and PrivacyNotice.

## 3D interaction rules

- 3D is optional and progressive enhancement. All essential tasks must work without it.
- Provide a 2D fallback for unsupported or low-performance devices.
- Do not require a dedicated GPU feature or network asset to view essential evidence.
- Keep scene assets small, versioned, compressed and lazy-loaded.
- Pause rendering when off-screen or backgrounded.
- Respect system reduced-motion settings.
- Provide controls for rotate, pan, zoom, reset and return to 2D.
- Do not infer parcel boundaries from satellite imagery or visual overlays.
- Never fabricate building heights, terrain, boundaries or neighbouring structures.
- Display source, date, coordinate reference system, accuracy and limitations for spatial layers.
- Make it clear when a visual is illustrative rather than surveyed or authoritative.

## Product acceptance

A modern interface is successful when users complete tasks faster, understand evidence states and trust the source links. Visual novelty alone is not a success metric.
