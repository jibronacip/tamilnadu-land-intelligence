# Rendering and Spatial Architecture

Status: proposed architecture. Evaluate packages and device support before locking dependencies.

## Objective

Keep the Flutter application visually modern and ready for richer graphics, spatial interaction and optional 3D without coupling core case workflows to one rendering engine.

## Architecture boundary

The product has four layers:

1. Product UI: Flutter widgets, navigation, accessibility, state and design tokens.
2. Visualisation contracts: typed interfaces for maps, document canvases, charts, spatial overlays and 3D scenes.
3. Rendering adapters: Flutter Canvas/custom painters, MapLibre, shader effects, animation runtime and optional 3D engine.
4. Domain/evidence services: parcel identity, source geometry, document provenance, comparison findings and permissions.

The UI must consume domain data through stable application models. Rendering libraries must not own legal rules, parcel identity resolution or evidence state.

## Proposed Flutter rendering stack

### Core UI
Flutter Material 3 foundations with a custom design system. Use standard widgets for forms, navigation, semantics and accessible controls. Customise the visual language rather than replacing basic controls with graphics.

### GPU effects
Flutter fragment shaders are suitable for selected visual effects, transitions and image processing. Keep shaders decorative or presentational. Never use a shader to generate or alter legal evidence imagery.

Flutter documentation explains shader assets and runtime FragmentProgram loading. Impeller is the default renderer on supported modern Android and iOS configurations, with platform/device fallback behaviour. Test actual target devices rather than assuming uniform GPU support.

### Motion and interaction
Evaluate Rive for stateful interactive animation and onboarding. Keep animation state separate from business state. Use standard Flutter animations for simple transitions. Avoid making a proprietary animation file mandatory for critical navigation.

### Maps and spatial data
Evaluate MapLibre Flutter for vector maps, custom styles, feature interaction, offline tile options and fill-extrusion layers. It supports 2D map layers and 3D extrusion-style visualisation, but this does not mean authoritative 3D terrain or cadastral geometry is available for a given parcel.

Use an adapter interface so the map provider can be replaced without changing parcel/evidence domain logic.

### Dedicated 3D
Do not commit the MVP to a specific 3D engine yet. Run a proof-of-concept comparing:
- native Flutter plugin integration with a maintained Filament-based renderer;
- a controlled WebGL/Three.js scene embedded only where needed;
- a future Rive spatial/3D capability if it fits the interaction.

Assess Android/iOS parity, GLB/glTF support, camera/input controls, memory, battery, thermal load, app size, accessibility, licensing, maintainership and fallback behaviour. Community packages are candidates, not production approvals.

## Rendering contracts

Define app-owned interfaces such as:
- MapSurface: camera, layers, feature selection, source attribution and offline state.
- DocumentCanvas: page navigation, zoom, pan, field-region highlights and accessible field list.
- SpatialScene: load versioned scene asset, set camera, select feature, expose source metadata, pause/resume and dispose.
- VisualisationState: loading, ready, degraded, unsupported, offline and failed.

Domain objects passed into these interfaces must contain IDs and provenance references. Do not pass legal conclusions as renderer-specific style flags.

## Spatial evidence model

Keep these separate:
- User-drawn approximate area.
- Official survey geometry.
- Digitised map geometry.
- Georeferenced scan.
- Satellite basemap.
- Building footprint dataset.
- Illustrative 3D model.
- Licensed surveyor's field measurement.

Each spatial artefact records source, retrieval/creation date, coordinate reference system, resolution/scale, accuracy statement, transformation history, author and verification state.

Never render a user sketch as an official boundary. Never align an old scanned FMB to a basemap and label it surveyed without a documented method and accuracy.

## Asset pipeline

- Store GLB/glTF and textures outside source code where practical, with manifest and checksum.
- Version every asset and record licence/attribution.
- Compress meshes and textures after visual validation.
- Load scenes lazily.
- Provide low-resolution/mobile asset variants.
- Cache with size limits and explicit invalidation.
- Never store user deed scans or identity images as scene assets.
- Keep scene asset URLs short-lived when private.

## Performance budgets to establish in prototype

Set measured budgets after baseline devices are chosen. Track:
- cold start and time to first useful screen;
- map/scene load time;
- frame time and dropped frames;
- peak memory;
- battery and thermal impact;
- app download size;
- network bytes per scene;
- crash rate by device/GPU;
- fallback activation rate.

Initial target: all essential flows remain smooth on mid-range Android devices, and the app remains fully usable when 3D is unavailable.

## Security and privacy

- Treat 3D assets, map tiles and external styles as third-party resources with licence and privacy review.
- Do not expose exact private parcel coordinates in analytics or public asset URLs.
- Avoid sending personal parcel details to public tile/style providers unless disclosed and approved.
- Validate user-provided geometry and scene files before parsing.
- Keep renderers sandboxed from document storage credentials.
- Do not embed secrets in mobile map style URLs or app bundles.

## Decision gates

Do not adopt a dedicated 3D engine until:
1. A real user task needs 3D beyond what a 2D map or document canvas provides.
2. A working Android proof-of-concept passes mid-range device performance tests.
3. iOS and accessibility strategy is known.
4. Licence, maintenance and security review pass.
5. 2D fallback is complete.
6. Cost and ongoing asset production effort are understood.

## Current recommendation

Start with Flutter design tokens and a modular document/map experience. Add MapLibre behind an adapter when parcel map interaction is ready. Prototype 3D separately. Do not put 3D engine dependencies into the MVP app until the proof-of-concept justifies them.
