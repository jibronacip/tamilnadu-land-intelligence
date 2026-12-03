import 'document_artifact.dart';
import 'ocr_page_processor.dart';
import 'ocr_page_result.dart';
import 'rendered_page_derivative.dart';
import 'rendered_page_repository.dart';

typedef RenderPageForOcr = Future<RenderedPageDerivative> Function(
  DocumentArtifact artifact,
  int pageNumber,
);

class OcrBenchmarkCandidate {
  const OcrBenchmarkCandidate({
    required this.id,
    required this.engine,
  }) : assert(id != '');

  final String id;
  final OcrEngine engine;
}

class OcrBenchmarkEngineOutcome {
  const OcrBenchmarkEngineOutcome({
    required this.candidateId,
    required this.elapsedMilliseconds,
    this.result,
    this.failureCode,
  }) : assert((result == null) != (failureCode == null));

  final String candidateId;
  final int elapsedMilliseconds;
  final OcrPageResult? result;
  final String? failureCode;

  bool get succeeded => result != null;
}

class OcrBenchmarkRun {
  OcrBenchmarkRun({
    required this.artifactId,
    required this.pageNumber,
    required this.renderedPage,
    required List<OcrBenchmarkEngineOutcome> outcomes,
  }) : outcomes = List.unmodifiable(outcomes);

  final String artifactId;
  final int pageNumber;
  final RenderedPageDerivative renderedPage;
  final List<OcrBenchmarkEngineOutcome> outcomes;
}

/// Runs several OCR adapters against one immutable rendered-page derivative.
///
/// The same page bytes and source-coordinate contract are supplied to every
/// candidate. Engines run sequentially to bound peak native memory usage.
class OcrBenchmarkRunner {
  const OcrBenchmarkRunner({
    required this.renderedPageRepository,
    required this.candidates,
  });

  final RenderedPageRepository renderedPageRepository;
  final List<OcrBenchmarkCandidate> candidates;

  Future<OcrBenchmarkRun> run({
    required DocumentArtifact artifact,
    required int pageNumber,
    required RenderPageForOcr renderPage,
  }) async {
    if (pageNumber < 1 ||
        (artifact.mediaType != DocumentMediaType.pdf && pageNumber != 1)) {
      throw const OcrBenchmarkFailure('invalid_source_page');
    }
    if (candidates.isEmpty) {
      throw const OcrBenchmarkFailure('no_benchmark_candidates');
    }

    final derivative = await renderPage(artifact, pageNumber);
    if (derivative.artifactId != artifact.id ||
        derivative.pageNumber != pageNumber) {
      throw const OcrBenchmarkFailure('rendered_page_source_mismatch');
    }

    final unit = DocumentPageUnit.values.where(
      (value) => value.name == derivative.sourceUnit,
    );
    if (unit.isEmpty) {
      throw const OcrBenchmarkFailure('unknown_source_page_unit');
    }
    final sourceUnit = unit.single;
    final validPdfFrame =
        artifact.mediaType == DocumentMediaType.pdf &&
        sourceUnit == DocumentPageUnit.pdfPoint &&
        derivative.coordinateFrameVersion == 'pdf-unrotated-top-left-v1';
    final validImageFrame =
        artifact.mediaType != DocumentMediaType.pdf &&
        sourceUnit == DocumentPageUnit.imagePixel &&
        derivative.sourceRotationDegrees == 0 &&
        derivative.coordinateFrameVersion ==
            'image-exif-oriented-top-left-v1';
    if (!validPdfFrame && !validImageFrame) {
      throw const OcrBenchmarkFailure('unsupported_source_coordinate_frame');
    }

    final validDimensions = derivative.sourceWidth.isFinite &&
        derivative.sourceHeight.isFinite &&
        derivative.sourceWidth > 0 &&
        derivative.sourceHeight > 0;
    final validRotation = const [0, 90, 180, 270]
        .contains(derivative.sourceRotationDegrees);
    if (!validDimensions || !validRotation) {
      throw const OcrBenchmarkFailure('invalid_source_page_geometry');
    }

    final imagePath = await renderedPageRepository.getPath(derivative.id);
    final page = DocumentPage(
      artifactId: artifact.id,
      pageNumber: pageNumber,
      width: derivative.sourceWidth,
      height: derivative.sourceHeight,
      unit: sourceUnit,
      intrinsicRotationDegrees: derivative.sourceRotationDegrees,
    );
    final input = OcrPageInput(
      artifact: artifact,
      page: page,
      privateImagePath: imagePath,
    );

    final outcomes = <OcrBenchmarkEngineOutcome>[];
    for (final candidate in candidates) {
      final stopwatch = Stopwatch()..start();
      try {
        final result = await OcrPageProcessor(
          engine: candidate.engine,
        ).process(input);
        stopwatch.stop();
        outcomes.add(
          OcrBenchmarkEngineOutcome(
            candidateId: candidate.id,
            elapsedMilliseconds: stopwatch.elapsedMilliseconds,
            result: result,
          ),
        );
      } on OcrPageProcessingFailure {
        stopwatch.stop();
        outcomes.add(
          OcrBenchmarkEngineOutcome(
            candidateId: candidate.id,
            elapsedMilliseconds: stopwatch.elapsedMilliseconds,
            failureCode: 'invalid_engine_output',
          ),
        );
      } catch (_) {
        stopwatch.stop();
        outcomes.add(
          OcrBenchmarkEngineOutcome(
            candidateId: candidate.id,
            elapsedMilliseconds: stopwatch.elapsedMilliseconds,
            failureCode: 'engine_execution_failed',
          ),
        );
      }
    }

    return OcrBenchmarkRun(
      artifactId: artifact.id,
      pageNumber: pageNumber,
      renderedPage: derivative,
      outcomes: outcomes,
    );
  }
}

class OcrBenchmarkFailure implements Exception {
  const OcrBenchmarkFailure(this.code);

  final String code;

  @override
  String toString() => 'OcrBenchmarkFailure($code)';
}
