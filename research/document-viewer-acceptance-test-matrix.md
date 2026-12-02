# Document Viewer Acceptance Test Matrix

Status: Synthetic test plan
Scope: Android and iOS Flutter client
Data: All fixtures must be synthetic. Never commit real deeds, identity documents, signatures, owner details or parcel addresses.

## Test fixture inventory

Create a versioned fixture pack with:
1. Searchable PDF with embedded Tamil and English text.
2. Scanned Tamil PDF with no text layer.
3. Mixed Tamil and English multi-page PDF.
4. FMB-style survey sketch image with fine lines and small labels.
5. A-Register-like table with multiple columns and extent notation.
6. TSLR-style record with urban survey identifiers.
7. Image with EXIF orientation set to 90 degrees.
8. PDF with page-level rotation metadata.
9. PDF with mixed portrait and landscape pages.
10. Large multi-page PDF within configured limits.
11. Corrupt PDF header and truncated PDF body.
12. Image with invalid/truncated bytes.
13. Password-protected PDF.
14. PDF with embedded external links and attachments.
15. PDF with unusually large page dimensions or decompression-heavy image.
16. Unsupported file renamed with a .pdf extension.
17. Valid PDF with a misleading or missing extension.
18. Duplicate document with identical bytes but a different filename.
19. Two visually similar survey numbers where one character differs.
20. Tamil owner name with combining marks and visually similar glyphs.

## Functional acceptance tests

| ID | Scenario | Expected result |
|---|---|---|
| DV-001 | Import valid searchable PDF | File copied to app-private storage; viewer opens |
| DV-002 | Import scanned PDF | Pages render; OCR availability shown separately |
| DV-003 | Import supported image | Image opens with zoom and pan |
| DV-004 | Cancel native picker | No error, no empty artifact |
| DV-005 | Import multiple supported files | Each file receives its own artifact ID and integrity digest |
| DV-006 | Open multi-page PDF | Correct page count and 1-based page labels |
| DV-007 | Jump to a page | Requested page becomes visible |
| DV-008 | Scroll between pages | Current-page indicator follows visible page |
| DV-009 | Pinch zoom | Zoom anchors around gesture focal point |
| DV-010 | Pan while zoomed | Page moves without accidental page navigation |
| DV-011 | Fit width | Page width matches available viewport within tolerance |
| DV-012 | Fit page | Entire page is visible without cropping |
| DV-013 | Rotate viewer 90 degrees | View rotates; original digest remains unchanged |
| DV-014 | Rotate 180 and 270 degrees | Correct orientation and page geometry |
| DV-015 | Mixed page orientations | Each page uses its own intrinsic dimensions and rotation |
| DV-016 | Open Tamil OCR field | Viewer navigates to the correct source page |
| DV-017 | Highlight mapped field | Overlay matches the source field after fit, zoom and pan |
| DV-018 | Rotate page with highlight | Overlay remains aligned after each quarter-turn |
| DV-019 | Field has no bounding box | No highlight is drawn; UI explains source region unavailable |
| DV-020 | OCR field is unreviewed | OCR text and unreviewed status are explicit |
| DV-021 | User corrects OCR text | Original extraction remains unchanged; review event is appended |
| DV-022 | User confirms OCR value | Confirmed value is displayed separately from raw OCR |
| DV-023 | Open page thumbnail | Correct page opens |
| DV-024 | Close viewer during render | Render task is cancelled or safely discarded |
| DV-025 | Reopen after app restart | Original remains readable; last page restores only if valid |
| DV-026 | Delete document | Original and derivatives follow deletion policy |
| DV-027 | Duplicate identical file | Digest matches; duplicate handling is explicit and non-destructive |
| DV-028 | Same file name, different bytes | Different artifact IDs and digests |
| DV-029 | Unsupported file with .pdf suffix | Rejected by signature/parser validation |
| DV-030 | Valid PDF without .pdf suffix | Detected by signature and handled according to import policy |

## Failure and security tests

| ID | Scenario | Expected result |
|---|---|---|
| DV-031 | Corrupt PDF | Safe error state; no crash |
| DV-032 | Truncated image | Safe error state; no crash |
| DV-033 | Password-protected PDF | Explicit unsupported or transient password flow; never store password |
| DV-034 | Oversized file | Rejected before unbounded memory allocation |
| DV-035 | Excessive page count | Configurable limit and clear error |
| DV-036 | Huge image dimensions | Decode limits prevent memory exhaustion |
| DV-037 | Misleading MIME type | Signature detection takes precedence |
| DV-038 | External PDF link | No automatic navigation |
| DV-039 | Embedded PDF attachment | Not automatically opened or executed |
| DV-040 | App killed during import | Partial temporary file cleaned on next launch |
| DV-041 | Low storage during copy | Import fails safely; no partial artifact marked active |
| DV-042 | Temporary provider URI expires | Managed copy remains usable; otherwise explicit re-import prompt |
| DV-043 | User deletes while derivative generation runs | Derivative task stops and no orphaned artifact is recreated |
| DV-044 | Network unavailable | Local viewer remains functional for already downloaded files |
| DV-045 | Corrupted derivative | Original remains intact; derivative can be regenerated |
| DV-046 | Renderer returns no page image | Retry/error state; UI does not hang indefinitely |
| DV-047 | App backgrounds during render | Rendering pauses or safely resumes without duplicate work |
| DV-048 | Sensitive file content triggers exception | Logs contain only opaque IDs and non-sensitive error codes |
| DV-049 | Invalid overlay coordinates | Overlay suppressed and validation error recorded without raw document data |
| DV-050 | Document digest mismatch | Integrity state becomes mismatch; no silent acceptance |

## Cross-platform matrix

Run the same fixture suite on:
- Android minimum supported API level, current Android release, and one intermediate release.
- Android low-memory device and mainstream device.
- iOS minimum supported deployment target, current iOS release, and one previous major release where supported.
- iPhone compact display and large display.
- iPad layout if tablet support is enabled.

Record:
- Device model and OS version.
- Flutter and Dart versions.
- PDF engine and native dependency versions.
- Import duration, first-page render time and memory peak.
- Page navigation latency for representative file sizes.
- Rotation and overlay alignment results.
- Tamil glyph/shaping observations.
- Crash, out-of-memory and recovery results.

## Quality thresholds

Set performance thresholds only after measuring representative synthetic fixtures on the minimum supported devices. Do not invent universal render-time targets before baseline measurement.

Release-blocking failures:
- Any original-file byte mutation.
- Any field highlight pointing to the wrong page or wrong region.
- Any silent promotion of OCR text to a confirmed value.
- Any crash or unhandled exception on malformed input.
- Any document content or personal data in logs or analytics.
- Any platform build failure.
