import 'rendered_page_derivative.dart';

abstract interface class RenderedPageRepository {
  Future<RenderedPageDerivative> save({
    required String artifactId,
    required int pageNumber,
    required int widthPixels,
    required int heightPixels,
    required double sourceWidth,
    required double sourceHeight,
    required String sourceUnit,
    required int sourceRotationDegrees,
    required String coordinateFrameVersion,
    required List<int> pngBytes,
  });

  Future<List<RenderedPageDerivative>> getForArtifact(String artifactId);

  Future<String> getPath(String derivativeId);

  Future<void> deleteForArtifact(String artifactId);
}

class RenderedPageStorageFailure implements Exception {
  const RenderedPageStorageFailure(this.code);

  final String code;

  @override
  String toString() => 'RenderedPageStorageFailure($code)';
}
