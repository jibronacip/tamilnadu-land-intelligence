import 'dart:math' as math;

import 'document_artifact.dart';

/// Conservative defaults for on-device OCR page preparation.
class PageRenderLimits {
  const PageRenderLimits({
    this.targetPdfDpi = 200,
    this.maxDimensionPixels = 4096,
    this.maxPixels = 8000000,
    this.maxRawRgbaBytes = 32000000,
  })  : assert(targetPdfDpi > 0),
        assert(maxDimensionPixels > 0),
        assert(maxPixels > 0),
        assert(maxRawRgbaBytes >= 4);

  final int targetPdfDpi;
  final int maxDimensionPixels;
  final int maxPixels;
  final int maxRawRgbaBytes;
}

class PageRenderPlan {
  const PageRenderPlan({
    required this.artifactId,
    required this.pageNumber,
    required this.sourceWidth,
    required this.sourceHeight,
    required this.sourceUnit,
    required this.sourceRotationDegrees,
    required this.outputWidth,
    required this.outputHeight,
    required this.scale,
    required this.targetDpi,
  });

  final String artifactId;
  final int pageNumber;
  final double sourceWidth;
  final double sourceHeight;
  final DocumentPageUnit sourceUnit;
  final int sourceRotationDegrees;
  final int outputWidth;
  final int outputHeight;
  final double scale;
  final int? targetDpi;

  int get estimatedRgbaBytes => outputWidth * outputHeight * 4;
}

/// Computes bounded render dimensions without opening or decoding the file.
///
/// Coordinates and dimensions are defined against the unrotated source page.
/// A concrete renderer must preserve that coordinate frame or explicitly
/// transform its OCR polygons back to it before returning any OCR result.
class PageRenderPlanner {
  const PageRenderPlanner({
    this.limits = const PageRenderLimits(),
  });

  final PageRenderLimits limits;

  PageRenderPlan plan(DocumentArtifact artifact, DocumentPage page) {
    if (limits.targetPdfDpi <= 0 ||
        limits.maxDimensionPixels <= 0 ||
        limits.maxPixels <= 0 ||
        limits.maxRawRgbaBytes < 4) {
      throw const PageRenderPlanningFailure('invalid_render_limits');
    }
    if (artifact.id != page.artifactId) {
      throw const PageRenderPlanningFailure('source_artifact_mismatch');
    }
    if (page.pageNumber < 1 ||
        !page.width.isFinite ||
        !page.height.isFinite ||
        page.width <= 0 ||
        page.height <= 0) {
      throw const PageRenderPlanningFailure('invalid_source_dimensions');
    }
    if (![0, 90, 180, 270].contains(page.intrinsicRotationDegrees)) {
      throw const PageRenderPlanningFailure('invalid_source_rotation');
    }

    final isPdf = page.unit == DocumentPageUnit.pdfPoint;
    if (isPdf && artifact.mediaType != DocumentMediaType.pdf) {
      throw const PageRenderPlanningFailure('source_media_unit_mismatch');
    }
    if (!isPdf && artifact.mediaType == DocumentMediaType.pdf) {
      throw const PageRenderPlanningFailure('source_media_unit_mismatch');
    }

    final baseScale = isPdf ? limits.targetPdfDpi / 72.0 : 1.0;
    final baseWidth = page.width * baseScale;
    final baseHeight = page.height * baseScale;
    final basePixels = baseWidth * baseHeight;
    if (!baseWidth.isFinite ||
        !baseHeight.isFinite ||
        !basePixels.isFinite ||
        baseWidth <= 0 ||
        baseHeight <= 0) {
      throw const PageRenderPlanningFailure('invalid_source_dimensions');
    }
    final maxDimension = baseWidth > baseHeight ? baseWidth : baseHeight;
    final dimensionScale = limits.maxDimensionPixels / maxDimension;
    final pixelScale = limits.maxPixels / basePixels;
    final memoryPixelLimit = limits.maxRawRgbaBytes / 4.0;
    final memoryScale = memoryPixelLimit / basePixels;

    var finalScale = baseScale;
    if (dimensionScale < 1) finalScale *= dimensionScale;
    if (pixelScale < 1) {
      finalScale = finalScale < baseScale * math.sqrt(pixelScale)
          ? finalScale
          : baseScale * math.sqrt(pixelScale);
    }
    if (memoryScale < 1) {
      finalScale = finalScale < baseScale * math.sqrt(memoryScale)
          ? finalScale
          : baseScale * math.sqrt(memoryScale);
    }

    final outputWidth = (page.width * finalScale)
        .round()
        .clamp(1, limits.maxDimensionPixels)
        .toInt();
    final outputHeight = (page.height * finalScale)
        .round()
        .clamp(1, limits.maxDimensionPixels)
        .toInt();

    if (outputWidth * outputHeight > limits.maxPixels ||
        outputWidth * outputHeight * 4 > limits.maxRawRgbaBytes) {
      throw const PageRenderPlanningFailure('render_budget_exceeded');
    }

    return PageRenderPlan(
      artifactId: artifact.id,
      pageNumber: page.pageNumber,
      sourceWidth: page.width,
      sourceHeight: page.height,
      sourceUnit: page.unit,
      sourceRotationDegrees: page.intrinsicRotationDegrees,
      outputWidth: outputWidth,
      outputHeight: outputHeight,
      scale: finalScale,
      targetDpi: isPdf ? limits.targetPdfDpi : null,
    );
  }
}

class PageRenderPlanningFailure implements Exception {
  const PageRenderPlanningFailure(this.code);

  final String code;

  @override
  String toString() => 'PageRenderPlanningFailure($code)';
}
