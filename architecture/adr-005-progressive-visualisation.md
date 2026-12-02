# ADR-005: Progressive Visualisation Architecture

- Status: Proposed
- Date: 2026-12-02

## Context

The product needs a modern, premium interface and should be ready for advanced document interaction, spatial mapping, 2.5D and 3D experiences. The initial MVP must remain affordable, performant and accessible on mid-range Android devices.

## Decision

Adopt a renderer-independent visualisation boundary. Build the core UI in Flutter with design tokens and accessible components. Add map, shader, animation and dedicated 3D capabilities through replaceable adapters. Keep essential workflows independent of 3D.

## Options considered

1. Build the MVP with basic forms and tables, then redesign later.
2. Make a dedicated 3D engine central to the application immediately.
3. Establish a modern design system and renderer interfaces now, then add advanced visual layers only when validated.

Choose option 3.

## Consequences

Positive:
- Prevents a legacy-looking foundation.
- Avoids binding domain logic to a rendering vendor.
- Allows incremental investment in 2D, spatial and 3D capabilities.
- Keeps fallback and accessibility requirements explicit.

Costs:
- Requires interface contracts and design tokens before screen implementation.
- Adds some abstraction that must stay proportionate.
- Advanced 3D requires separate performance, licensing and platform evaluation.

## Guardrails

- No 3D dependency in the first MVP.
- No paid graphics or map contract without cost/benefit and privacy review.
- 2D fallback for every essential spatial workflow.
- No invented parcel geometry or building height.
- All spatial layers carry source, date, CRS and accuracy metadata.
- 3D visualisation is not legal evidence or a boundary/title determination.

## Revisit when

A validated citizen task needs spatial interaction beyond a document canvas and 2D map, and a prototype proves acceptable performance on target devices.
