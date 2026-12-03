# Page Rendering Pipeline

Status: bounded PDF and raster-image rendering plus private derivative storage implemented; CI and device validation pending
Date: 3 December 2026

## Purpose

Create a bounded, reproducible page image for OCR and evidence review without modifying the uploaded original.

The source PDF remains immutable. A rendered page is a derivative with a parent artifact ID, source page number, source dimensions, rotation, output dimensions, coordinate-frame version, byte length and SHA-256 digest.

## Current implementation

Flutter files:
- `lib/features/documents/domain/page_render_plan.dart`
- `lib/features/documents/data/pdfrx_page_renderer.dart`
- `lib/features/documents/data/image_page_renderer.dart`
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

## Raster-image rendering

JPEG, PNG and WebP sources use Flutter's encoded image descriptor and codec:
1. Verify the original file exists, matches the recorded byte length and SHA-256, and stays within the 50 MB import limit.
2. Open the encoded file through `ImmutableBuffer.fromFilePath`, avoiding a second Dart-side full-file byte array.
3. Read EXIF-corrected intrinsic dimensions from `ImageDescriptor`.
4. Apply the same page-render pixel, dimension and raw-memory budgets.
5. Ask the codec to decode directly to the bounded target dimensions.
6. Encode the first frame as PNG and dispose the image, codec, descriptor and buffer handles.

Image coordinates use `image-exif-oriented-top-left-v1`. The Flutter engine reports EXIF-corrected dimensions and pixels, so OCR coordinates refer to the orientation-corrected image rather than the raw encoded pixel matrix. The original bytes and original digest remain unchanged.

Animated WebP is treated as a still document page and only its first frame is retained. Multi-page TIFF, HEIC/HEIF and animated-document timelines are not supported by this renderer. Image metadata beyond the coordinate frame is not yet extracted into a separate EXIF audit record.

## Derivative storage

Rendered pages are stored below app-private application-support storage:
`derivatives/<opaque-artifact-id>/<opaque-derivative-id>.png`

Each PNG has a JSON sidecar. The repository:
- accepts only known opaque artifact IDs,
- validates the PNG signature and coordinate-frame version, and records source/output dimensions,
- caps encoded output size,
- writes temporary files and atomically renames them,
- stores SHA-256 and byte length,
- checks the digest again before resolving a derivative path,
- supports listing and deleting all derivatives for an artifact.

App-private storage is not application-level encryption. Do not enable cloud sync until encryption, access control, key management, malware scanning, retention and deletion are designed and reviewed.

## Current limitations

- PDF pages and single-frame JPEG, PNG and WebP images have bounded renderers. Multi-page image formats and animation timelines are not supported.
- The PDF and raster renderers are wired as services/providers, not yet exposed as user-facing OCR actions.
- Derivative crash-recovery and orphan cleanup need a further hardening pass.
- No OCR engine is connected.
- No page highlight or field extraction UI is connected.
- No native Android/iOS build or device validation has passed for this slice yet.

## Acceptance gates

1. PDF page count, page dimensions and page rotation match independently inspected fixtures.
2. Output dimensions never exceed configured limits.
3. Rendered pages remain visually correct for rotation 0/90/180/270.
4. Invalid, corrupt, encrypted and oversized PDFs fail with safe typed errors.
5. JPEG, PNG and WebP fixtures with EXIF orientations 1 through 8 render with correct orientation and bounded dimensions.
6. Corrupt images, source digest mismatches and oversized files fail without changing original bytes.
7. Repeated rendering creates independent derivatives without changing original bytes or digest.
8. Derivative digest mismatch prevents opening the cached page.
9. Delete removes derivatives for the selected artifact only.
10. Android and iOS builds, tests and memory profiling pass before release.
