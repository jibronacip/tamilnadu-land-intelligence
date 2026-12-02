import 'document_artifact.dart';

/// Versioned source coordinate contract for OCR regions and viewer overlays.
const ocrCoordinateFrameVersion = 'normalized-top-left-unrotated-v1';

class OcrEngineMetadata {
  const OcrEngineMetadata({
    required this.name,
    required this.version,
    required this.preprocessingVersion,
    required this.languages,
    this.modelVersion,
    this.modelSha256,
  })  : assert(name != ''),
        assert(version != ''),
        assert(preprocessingVersion != ''),
        assert(modelSha256 == null || modelSha256.length == 64);

  final String name;
  final String version;
  final String preprocessingVersion;
  final List<String> languages;
  final String? modelVersion;
  final String? modelSha256;
}

class NormalizedPagePoint {
  const NormalizedPagePoint({required this.x, required this.y});

  final double x;
  final double y;
}

/// A polygon in the unrotated source page's normalized top-left coordinate
/// frame. It retains skew and perspective instead of flattening to a rectangle.
class OcrRegionPolygon {
  OcrRegionPolygon(List<NormalizedPagePoint> points)
      : assert(points.length >= 4),
        points = List.unmodifiable(points) {
    if (points.length < 4) {
      throw ArgumentError.value(points.length, 'points', 'At least four points are required.');
    }
  }

  final List<NormalizedPagePoint> points;

  bool get isValidNormalizedPagePolygon =>
      points.length >= 4 &&
      points.every((point) =>
          point.x.isFinite &&
          point.y.isFinite &&
          point.x >= 0 &&
          point.x <= 1 &&
          point.y >= 0 &&
          point.y <= 1);

  NormalizedPageBounds get bounds {
    final minX = points.map((point) => point.x).reduce((a, b) => a < b ? a : b);
    final minY = points.map((point) => point.y).reduce((a, b) => a < b ? a : b);
    final maxX = points.map((point) => point.x).reduce((a, b) => a > b ? a : b);
    final maxY = points.map((point) => point.y).reduce((a, b) => a > b ? a : b);
    return NormalizedPageBounds(
      left: minX,
      top: minY,
      width: maxX - minX,
      height: maxY - minY,
    );
  }
}

/// OCR line or region output. Text is kept exactly as returned by the engine.
class OcrTextRegion {
  const OcrTextRegion({
    required this.id,
    required this.rawTextExact,
    required this.polygon,
    this.confidence,
    this.languageCode,
  })  : assert(id != ''),
        assert(confidence == null || (confidence >= 0 && confidence <= 1));

  final String id;
  final String rawTextExact;
  final OcrRegionPolygon polygon;
  final double? confidence;
  final String? languageCode;
}

/// Immutable page-level OCR derivative metadata and source-linked regions.
class OcrPageResult {
  OcrPageResult({
    required this.id,
    required this.artifactId,
    required this.pageNumber,
    required this.sourcePageWidth,
    required this.sourcePageHeight,
    required this.sourcePageUnit,
    required this.coordinateFrameVersion,
    required this.engine,
    required this.recognizedAt,
    required List<OcrTextRegion> regions,
  })  : assert(id != ''),
        assert(artifactId != ''),
        assert(pageNumber > 0),
        assert(sourcePageWidth > 0),
        assert(sourcePageHeight > 0),
        regions = List.unmodifiable(regions);

  final String id;
  final String artifactId;
  final int pageNumber;
  final double sourcePageWidth;
  final double sourcePageHeight;
  final DocumentPageUnit sourcePageUnit;
  final String coordinateFrameVersion;
  final OcrEngineMetadata engine;
  final DateTime recognizedAt;
  final List<OcrTextRegion> regions;

  String get rawTextExact => regions.map((region) => region.rawTextExact).join('\n');
}
