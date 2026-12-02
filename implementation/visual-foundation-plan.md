# Visual Foundation and Progressive Enhancement Plan

## Objective

Establish a modern UI foundation now and keep a low-friction route to advanced 2D, spatial and 3D features later.

## Phase 1: Visual foundation before screens

- Create design tokens for colour, typography, spacing, radii, elevation and motion.
- Define Tamil and English typography and fallback behaviour.
- Set up responsive breakpoints and adaptive navigation.
- Create shared components for case, parcel, evidence, documents, comparison and action plans.
- Add accessibility semantics, contrast checks, text scaling and reduced-motion handling.
- Define loading, empty, error, offline and unsupported-device states.
- Build a small design gallery / component catalogue inside the app.

Deliverable: a consistent modern interface system, not a collection of individually styled screens.

## Phase 2: High-quality 2D experience

- Document viewer with zoom, page navigation and highlighted extraction regions.
- Side-by-side document comparison.
- Interactive evidence graph.
- Map panel with sourced points and parcel identifiers.
- Subtle transitions and meaningful processing states.

Deliverable: polished end-to-end MVP with no 3D dependency.

## Phase 3: Spatial capability

- Add MapLibre through the MapSurface adapter.
- Support sourced vector layers and feature selection.
- Show map attribution, source date and accuracy.
- Test offline and low-network behaviour.
- Add 2.5D extrusion only when building geometry and height attributes have defensible provenance.

Deliverable: spatial review experience with clear limitations.

## Phase 4: 3D proof of concept

Build a separate prototype branch or sandbox, not a mandatory app dependency. Use synthetic parcel geometry and generic building models. Compare native renderer and web-based scene options. Evaluate device support, GLB asset pipeline, battery, memory, app size, accessibility and licensing.

Deliverable: evidence-based engine decision and a documented fallback plan.

## Phase 5: Controlled production adoption

Only integrate the chosen engine if it improves a validated user task. Keep it behind a feature flag and adapter. Ship a 2D fallback. Measure real device performance and crash rates.

## Funding and cost discipline

No paid 3D engine, mapping contract, hosted rendering service or asset subscription is required for the current product-definition phase.

Keep early work low-cost:
- Flutter's built-in rendering and shaders for selected effects.
- Open-source MapLibre with a separately selected tile provider and explicit usage/licence review.
- Synthetic or openly licensed assets for experiments.
- No production geospatial data purchase until a defined use case and coverage assessment exist.

Before any paid commitment, document:
- user problem solved;
- free/open alternative;
- licence and commercial-use terms;
- usage-based cost model;
- vendor lock-in and data-export path;
- privacy/data-processing impact;
- maintenance burden;
- measurable acceptance criteria.

Do not treat a free SDK as proof that map tiles, geocoding, satellite imagery, cadastral data or hosting are free.

## Definition of done

- Core MVP is modern and accessible without 3D.
- UI components do not depend directly on one map or 3D engine.
- A renderer can be replaced without rewriting domain workflows.
- 3D scenes are optional and lazy-loaded.
- All spatial visuals disclose source and accuracy.
- No visual feature implies legal title or exact boundary certainty.
- Mid-range Android performance is measured before release.
