import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/document_artifact.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/ocr_benchmark_runner.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/ocr_page_processor.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/ocr_page_result.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/rendered_page_derivative.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/rendered_page_repository.dart';

class _FakeRepository implements RenderedPageRepository {
  _FakeRepository(this.derivative);

  final RenderedPageDerivative derivative;
  int pathLookups = 0;

  @override
  Future<String> getPath(String derivativeId) async {
    pathLookups++;
    if (derivativeId != derivative.id) {
      throw const RenderedPageStorageFailure('derivative_not_found');
    }
    return '/private/synthetic/page.png';
  }

  @override
  Future<List<RenderedPageDerivative>> getForArtifact(String artifactId) async =>
      [derivative];

  @override
  Future<void> deleteForArtifact(String artifactId) async {}

  @override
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
  }) async =>
      derivative;
}

class _FakeEngine implements OcrEngine {
  _FakeEngine({this.fail = false});

  final bool fail;
  String? receivedPath;
  DocumentPage? receivedPage;

  @override
  Future<OcrPageResult> recognize(OcrPageInput input) async {
    receivedPath = input.privateImagePath;
    receivedPage = input.page;
    if (fail) throw StateError('synthetic failure');
    return OcrPageResult(
      id: 'ocr-result',
      artifactId: input.artifact.id,
      pageNumber: input.page.pageNumber,
      sourcePageWidth: input.page.width,
      sourcePageHeight: input.page.height,
      sourcePageUnit: input.page.unit,
      coordinateFrameVersion: ocrCoordinateFrameVersion,
      engine: const OcrEngineMetadata(
        name: 'synthetic-engine',
        version: '1.0',
        preprocessingVersion: 'none-v1',
        languages: ['ta', 'en'],
      ),
      recognizedAt: DateTime.utc(2026, 12, 3),
      regions: [
        OcrTextRegion(
          id: 'region-1',
          rawTextExact: 'சர்வே எண் 112/3A',
          polygon: OcrRegionPolygon(const [
            NormalizedPagePoint(x: 0.1, y: 0.2),
            NormalizedPagePoint(x: 0.4, y: 0.2),
            NormalizedPagePoint(x: 0.4, y: 0.3),
            NormalizedPagePoint(x: 0.1, y: 0.3),
          ]),
          confidence: 0.9,
          languageCode: 'ta',
        ),
      ],
    );
  }
}

void main() {
  final artifact = DocumentArtifact(
    id: 'a' * 32,
    caseId: 'synthetic-case',
    originalFileName: 'synthetic-register.pdf',
    mediaType: DocumentMediaType.pdf,
    byteLength: 128,
    sha256: 'b' * 64,
    relativeStoragePath: 'documents/${'a' * 32}/original.pdf',
    importedAt: DateTime.utc(2026, 12, 3),
    integrityState: DocumentIntegrityState.verified,
  );

  final derivative = RenderedPageDerivative(
    id: 'c' * 32,
    artifactId: artifact.id,
    pageNumber: 2,
    widthPixels: 1200,
    heightPixels: 1600,
    sourceWidth: 612,
    sourceHeight: 792,
    sourceUnit: DocumentPageUnit.pdfPoint.name,
    sourceRotationDegrees: 90,
    coordinateFrameVersion: 'pdf-unrotated-top-left-v1',
    sha256: 'd' * 64,
    byteLength: 100,
    relativeStoragePath: 'derivatives/${artifact.id}/${'c' * 32}.png',
    createdAt: DateTime.utc(2026, 12, 3),
  );

  test('runs all OCR candidates on one identical rendered page', () async {
    final repository = _FakeRepository(derivative);
    final first = _FakeEngine();
    final second = _FakeEngine();
    var renderCalls = 0;
    final runner = OcrBenchmarkRunner(
      renderedPageRepository: repository,
      candidates: [
        OcrBenchmarkCandidate(id: 'tesseract-ta', engine: first),
        OcrBenchmarkCandidate(id: 'paddle-ta', engine: second),
      ],
    );

    final run = await runner.run(
      artifact: artifact,
      pageNumber: 2,
      renderPage: (source, pageNumber) async {
        renderCalls++;
        expect(source.id, artifact.id);
        expect(pageNumber, 2);
        return derivative;
      },
    );

    expect(renderCalls, 1);
    expect(repository.pathLookups, 1);
    expect(first.receivedPath, '/private/synthetic/page.png');
    expect(second.receivedPath, first.receivedPath);
    expect(first.receivedPage?.width, 612);
    expect(first.receivedPage?.height, 792);
    expect(first.receivedPage?.intrinsicRotationDegrees, 90);
    expect(run.outcomes, hasLength(2));
    expect(run.outcomes.every((outcome) => outcome.succeeded), isTrue);
    expect(run.outcomes.map((outcome) => outcome.candidateId),
        ['tesseract-ta', 'paddle-ta']);
    expect(run.outcomes.first.result?.rawTextExact, 'சர்வே எண் 112/3A');
  });

  test('records one candidate failure and continues to the next engine', () async {
    final failed = _FakeEngine(fail: true);
    final succeeding = _FakeEngine();
    final runner = OcrBenchmarkRunner(
      renderedPageRepository: _FakeRepository(derivative),
      candidates: [
        OcrBenchmarkCandidate(id: 'broken-engine', engine: failed),
        OcrBenchmarkCandidate(id: 'working-engine', engine: succeeding),
      ],
    );

    final run = await runner.run(
      artifact: artifact,
      pageNumber: 2,
      renderPage: (_, __) async => derivative,
    );

    expect(run.outcomes[0].failureCode, 'engine_execution_failed');
    expect(run.outcomes[1].succeeded, isTrue);
  });

  test('rejects a derivative with mismatched source provenance', () async {
    final runner = OcrBenchmarkRunner(
      renderedPageRepository: _FakeRepository(derivative),
      candidates: [OcrBenchmarkCandidate(id: 'candidate', engine: _FakeEngine())],
    );

    await expectLater(
      runner.run(
        artifact: artifact,
        pageNumber: 2,
        renderPage: (_, __) async => RenderedPageDerivative(
          id: derivative.id,
          artifactId: 'e' * 32,
          pageNumber: 2,
          widthPixels: derivative.widthPixels,
          heightPixels: derivative.heightPixels,
          sourceWidth: derivative.sourceWidth,
          sourceHeight: derivative.sourceHeight,
          sourceUnit: derivative.sourceUnit,
          sourceRotationDegrees: derivative.sourceRotationDegrees,
          coordinateFrameVersion: derivative.coordinateFrameVersion,
          sha256: derivative.sha256,
          byteLength: derivative.byteLength,
          relativeStoragePath: derivative.relativeStoragePath,
          createdAt: derivative.createdAt,
        ),
      ),
      throwsA(
        isA<OcrBenchmarkFailure>().having(
          (failure) => failure.code,
          'code',
          'rendered_page_source_mismatch',
        ),
      ),
    );
  });
}
