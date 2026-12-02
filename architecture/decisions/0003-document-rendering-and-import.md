# ADR 0003: Document Rendering and Native File Import

- Status: Proposed, pending CI and device validation
- Date: 2026-12-02
- Decision owners: Product and engineering

## Context

The mobile application must inspect property records on Android and iOS. Users need to read small Tamil and English text, move across pages, zoom, rotate the view and navigate from extracted fields to source locations.

The original document must remain immutable. Extracted text and review corrections must retain independent provenance. The import flow must use native document providers without broad storage permissions.

## PDF renderer evaluation

### pdfrx 3.2.0

- MIT license.
- Android, iOS, desktop and web support.
- PDFium-based renderer and Flutter viewer widgets.
- Supports local file, memory, asset and URI document sources.
- Current package metadata requires Flutter 3.50 / Dart 3.14 or later and iOS 15 or later.
- Native asset and C toolchain requirements need CI validation.
- Version 3.2.0 is recent, so pin the exact version and add regression coverage before production use.

### Syncfusion Flutter PDF Viewer 35.2.15

- Broad Android and iOS feature set, including zoom, virtual scrolling, page navigation, text selection and annotations.
- Requires a Syncfusion Community or commercial license. Community eligibility and ongoing terms must be reviewed.
- Android optional PDFium implementation has a documented limitation for Android API 35 and above, making the optional engine unsuitable as an unexamined default for the target device matrix.

### pdfx 2.11.1

- MIT license and Android/iOS support.
- Renders PDF pages as images and exposes renderer/viewer APIs.
- Attractive lightweight alternative, but the selected version and current release cadence need validation against the required overlay, navigation and page lifecycle behavior.

## Decision

Adopt pdfrx 3.2.0 as the first PDF renderer candidate, subject to:
1. Android and iOS CI build success.
2. Explicit iOS 15 deployment target.
3. Native asset packaging validation.
4. Multi-page, Tamil text, corrupt-file, rotation and memory tests.
5. Overlay-coordinate proof-of-concept against real renderer page geometry.

If these gates fail, compare pdfrx 2.13.x and pdfx using the same fixture matrix before selecting an alternative. Do not switch engines based on a single build error.

## Native file import

Prefer Flutter's file_selector 1.1.0 over a broad storage-permission plugin:
- Published by flutter.dev.
- BSD-3-Clause license.
- Native document selection on Android and iOS.
- The picker is used only to obtain a user-selected file handle.
- Copy the selected bytes to app-managed private storage using a streaming write.
- Do not depend on the picker path or URI remaining valid after the picker session.
- Use platform-specific type groups that include the required extension or uniform type identifier filters.

The file import layer must remain behind an application-owned interface so the picker package can be replaced without changing domain or presentation code.

## Image viewing

Use Flutter's built-in Image and InteractiveViewer with a controlled rotation transform for the initial image viewer. Add a dedicated image-viewer package only if testing shows a concrete gap in gesture, accessibility or rotation behavior.

## Consequences

Positive:
- One PDF engine for both mobile platforms.
- MIT-licensed PDF viewer candidate.
- Native OS file picker without broad media/storage access.
- Viewer and import dependencies remain replaceable behind app-owned interfaces.

Trade-offs:
- pdfrx 3.2.0 has recent native packaging changes and requires iOS 15+.
- PDFium adds native binary size and platform build complexity.
- file_selector returns platform-backed files; the app must copy them into managed storage before asynchronous processing.
- Viewer and overlay integration needs explicit coordinate-system tests.

## Sources checked on 2026-12-02

- pdfrx 3.2.0 package and requirements: https://pub.dev/packages/pdfrx
- pdfrx 3.2.0 version metadata: https://pub.dev/packages/pdfrx/versions/3.2.0
- pdfrx changelog: https://pub.dev/packages/pdfrx/changelog
- Syncfusion PDF viewer package and licensing: https://pub.dev/packages/syncfusion_flutter_pdfviewer
- Syncfusion Android implementation limitation: https://pub.dev/packages/syncfusion_pdfviewer_android
- pdfx package: https://pub.dev/packages/pdfx
- Flutter file_selector package: https://pub.dev/packages/file_selector
- file_selector changelog: https://pub.dev/packages/file_selector/changelog
