# Page Rendering Pipeline

Status: first PDF rendering and private derivative-storage slice implemented; CI and device validation pending
Date: 3 December 2026

## Purpose

Create a bounded, reproducible page image for OCR and evidence review without modifying the uploaded original.

The source PDF remains immutable. A rendered page is a derivative with a parent artifact ID, source page number, source dimensions, rotation, output dimensions, coordinate-frame version, byte length and SHA-256 digest.

## Current implementation

Flutter files:
- `lib/features/documents/domain/page_render_plan.dart`
- `lib/features/documents/data/pdfrx_page_renderer.dart`
- `lib/features/documents/domain/rendered_page_derivative.dart`
- `lib/features/documents/domain/rendered_page_repository.dart`
- `lib/features/documents/data/local_rendered_page_repository.dart`
- `lib/features/documents/presentation/page_render_providers.dart`

The PDF renderer:
1. Opens the original PDF through pdfrx.
2. Validates the requested 1-based page number.
3. Reads the page's intrinsic rotation and rotated dimensions.
4. Derives the unrotated source width/height.
5. Plans output dimensions using the shared pixel/memory limits.
6. Renders with an explicit zero-degree rotation override, so the derivative uses the canonical unrotated top-left coordinate frame.
7. Encodes PNG, checks output dimensions and encoded-size limit, and disposes the native PDF image and document handles.
8. Persists the derivative separately from the original.

The app initializes pdfrx before the widget tree because the low-level PDF document API is used outside a viewer widget.

## Resource limits

Default page render plan:
- PDF target: 200 DPI.
- Maximum output edge: 4096 pixels.
- Maximum output area: 8 million pixels.
- Maximum raw RGBA working buffer: 32 MB.
- Maximum encoded PNG derivative: 64 MB.

These are initial safety limits, not measured performance guarantees. Profile and tune them on low-memory Android and supported iOS devices.

## Coordinate frames and rotation

The OCR coordinate contract is `pdf-unrotated-top-left-v1`.

The PDF engine exposes page width and height after applying the page's intrinsic rotation. For 90° and 270° pages, the renderer swaps those dimensions to reconstruct the unrotated source page size. It then asks the renderer for an explicit zero-degree output.

Never infer source orientation from the output bitmap alone. Keep intrinsic rotation as separate metadata. Before any evidence overlay is shipped, add fixtures for all four rotations and verify the exact same landmarks in:
- original PDF page coordinates,
- rendered PNG coordinates,
- OCR polygon coordinates,
- viewer overlay coordinates.

If the renderer cannot prove the mapping, suppress the highlight.

## Derivative storage

Rendered pages are stored below app-private application-support storage:
`derivatives/<opaque-artifact-id>/<opaque-derivative-id>.png`

Each PNG has a JSON sidecar. The repository:
- accepts only known opaque artifact IDs,
- validates PNG signature, dimensions and coordinate-frame version,
- caps encoded output size,
- writes temporary files and atomically renames them,
- stores SHA-256 and byte length,
- checks the digest again before resolving a derivative path,
- supports listing and deleting all derivatives for an artifact.

App-private storage is not application-level encryption. Do not enable cloud sync until encryption, access control, key management, malware scanning, retention and deletion are designed and reviewed.

## Current limitations

- Only PDF pages are rendered by the new OCR pipeline. Imported JPEG, PNG and WebP source pages still need a bounded raster renderer.
- The PDF renderer is not yet exposed as a user-facing action. It is wired as a service/provider for the next OCR stage.
- Derivative crash-recovery and orphan cleanup need a further hardening pass.
- No OCR engine is connected.
- No page highlight or field extraction UI is connected.
- No native Android/iOS build or device validation has passed for this slice yet.

## Acceptance gates

1. PDF page count, page dimensions and page rotation match independently inspected fixtures.
2. Output dimensions never exceed configured limits.
3. Rendered pages remain visually correct for rotation 0/90/180/270.
4. Invalid, corrupt, encrypted and oversized PDFs fail with safe typed errors.
5. Repeated rendering creates independent derivatives without changing original bytes or digest.
6. Derivative digest mismatch prevents opening the cached page.
7. Delete removes derivatives for the selected artifact only.
8. Android and iOS builds, tests and memory profiling pass before release.
