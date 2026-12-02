import 'document_artifact.dart';
import 'ocr_page_result.dart';

/// A rendered page is a temporary app-private input to an OCR engine.
/// Implementations must not log or upload [privateImagePath].
class OcrPageInput {
  const OcrPageInput({
    required this.artifact,
    required this.page,
    required this.privateImagePath,
  });

  final DocumentArtifact artifact;
  final DocumentPage page;
  final String privateImagePath;
}

/// Engine adapters normalize all polygons into the unrotated source page
/// coordinate frame before returning. Native pixel coordinates must not leak
/// through this interface.
abstract interface class OcrEngine {
  Future<OcrPageResult> recognize(OcrPageInput input);
}

class OcrPageProcessingFailure implements Exception {
  const OcrPageProcessingFailure(this.code);

  final String code;

  @override
  String toString() => 'OcrPageProcessingFailure($code)';
}

class OcrPageProcessor {
  const OcrPageProcessor({required this.engine});

  final OcrEngine engine;

  Future<OcrPageResult> process(OcrPageInput input) async {
    if (input.privateImagePath.isEmpty) {
      throw const OcrPageProcessingFailure('missing_page_image');
    }
    final result = await engine.recognize(input);
    _validateResult(result, input);
    return result;
  }

  void _validateResult(OcrPageResult result, OcrPageInput input) {
    if (result.artifactId != input.artifact.id ||
        result.pageNumber != input.page.pageNumber) {
      throw const OcrPageProcessingFailure('source_reference_mismatch');
    }
    if (result.sourcePageWidth != input.page.width ||
        result.sourcePageHeight != input.page.height ||
        result.sourcePageUnit != input.page.unit) {
      throw const OcrPageProcessingFailure('source_dimensions_mismatch');
    }
    if (result.coordinateFrameVersion != ocrCoordinateFrameVersion) {
      throw const OcrPageProcessingFailure('unsupported_coordinate_frame');
    }

    final ids = <String>{};
    for (final region in result.regions) {
      if (!ids.add(region.id)) {
        throw const OcrPageProcessingFailure('duplicate_region_id');
      }
      if (region.rawTextExact.isEmpty) {
        throw const OcrPageProcessingFailure('empty_ocr_region');
      }
      final confidence = region.confidence;
      if (confidence != null &&
          (!confidence.isFinite || confidence < 0 || confidence > 1)) {
        throw const OcrPageProcessingFailure('invalid_region_confidence');
      }
      if (!region.polygon.isValidNormalizedPagePolygon) {
        throw const OcrPageProcessingFailure('region_outside_page');
      }
      try {
        final bounds = region.polygon.bounds;
        if (bounds.width <= 0 || bounds.height <= 0) {
          throw const OcrPageProcessingFailure('degenerate_region');
        }
      } on AssertionError {
        throw const OcrPageProcessingFailure('region_outside_page');
      } on ArgumentError {
        throw const OcrPageProcessingFailure('invalid_region_geometry');
      }
    }
  }
}
