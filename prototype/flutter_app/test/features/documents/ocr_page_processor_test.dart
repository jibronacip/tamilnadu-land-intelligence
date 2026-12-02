import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/document_artifact.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/ocr_page_processor.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/ocr_page_result.dart';

class _FakeOcrEngine implements OcrEngine {
  _FakeOcrEngine(this.result);

  final OcrPageResult result;

  @override
  Future<OcrPageResult> recognize(OcrPageInput input) async => result;
}

DocumentArtifact _artifact() => DocumentArtifact(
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

DocumentPage _page() => const DocumentPage(
      artifactId: 'a' * 32,
      pageNumber: 2,
      width: 595,
      height: 842,
      unit: DocumentPageUnit.pdfPoint,
    );

OcrRegionPolygon _polygon() => OcrRegionPolygon(const [
      NormalizedPagePoint(x: 0.1, y: 0.2),
      NormalizedPagePoint(x: 0.4, y: 0.2),
      NormalizedPagePoint(x: 0.4, y: 0.25),
      NormalizedPagePoint(x: 0.1, y: 0.25),
    ]);

OcrPageResult _result({
  String artifactId = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
  int pageNumber = 2,
  double width = 595,
  String coordinateFrame = ocrCoordinateFrameVersion,
  List<OcrTextRegion>? regions,
}) =>
    OcrPageResult(
      id: 'ocr-synthetic-page-002',
      artifactId: artifactId,
      pageNumber: pageNumber,
      sourcePageWidth: width,
      sourcePageHeight: 842,
      sourcePageUnit: DocumentPageUnit.pdfPoint,
      coordinateFrameVersion: coordinateFrame,
      engine: const OcrEngineMetadata(
        name: 'synthetic-engine',
        version: '1.0',
        preprocessingVersion: 'none-v1',
        languages: ['ta', 'en'],
      ),
      recognizedAt: DateTime.utc(2026, 12, 3),
      regions: regions ??
          [
            OcrTextRegion(
              id: 'region-001',
              rawTextExact: 'சர்வே எண் 112/3A',
              polygon: _polygon(),
              confidence: 0.82,
              languageCode: 'ta',
            ),
          ],
    );

void main() {
  final input = OcrPageInput(
    artifact: _artifact(),
    page: _page(),
    privateImagePath: '/private/synthetic/page-2.png',
  );

  test('preserves Tamil OCR text and exact page provenance', () async {
    final result = await OcrPageProcessor(
      engine: _FakeOcrEngine(_result()),
    ).process(input);

    expect(result.artifactId, input.artifact.id);
    expect(result.pageNumber, 2);
    expect(result.rawTextExact, 'சர்வே எண் 112/3A');
    expect(result.regions.single.languageCode, 'ta');
    expect(result.regions.single.confidence, 0.82);
    expect(result.regions.single.polygon.bounds.left, 0.1);
  });

  test('rejects an OCR result linked to a different source page', () async {
    final processor = OcrPageProcessor(
      engine: _FakeOcrEngine(_result(pageNumber: 1)),
    );

    await expectLater(
      processor.process(input),
      throwsA(
        isA<OcrPageProcessingFailure>().having(
          (failure) => failure.code,
          'code',
          'source_reference_mismatch',
        ),
      ),
    );
  });

  test('rejects mismatched source dimensions', () async {
    final processor = OcrPageProcessor(
      engine: _FakeOcrEngine(_result(width: 1000)),
    );

    await expectLater(
      processor.process(input),
      throwsA(
        isA<OcrPageProcessingFailure>().having(
          (failure) => failure.code,
          'code',
          'source_dimensions_mismatch',
        ),
      ),
    );
  });

  test('rejects an unknown coordinate frame', () async {
    final processor = OcrPageProcessor(
      engine: _FakeOcrEngine(_result(coordinateFrame: 'pixels-v0')),
    );

    await expectLater(
      processor.process(input),
      throwsA(
        isA<OcrPageProcessingFailure>().having(
          (failure) => failure.code,
          'code',
          'unsupported_coordinate_frame',
        ),
      ),
    );
  });

  test('rejects duplicate region identifiers', () async {
    final repeated = OcrTextRegion(
      id: 'same-id',
      rawTextExact: '112/3A',
      polygon: _polygon(),
    );
    final processor = OcrPageProcessor(
      engine: _FakeOcrEngine(
        _result(regions: [repeated, repeated]),
      ),
    );

    await expectLater(
      processor.process(input),
      throwsA(
        isA<OcrPageProcessingFailure>().having(
          (failure) => failure.code,
          'code',
          'duplicate_region_id',
        ),
      ),
    );
  });

  test('rejects non-finite OCR confidence', () async {
    final invalidConfidence = OcrTextRegion(
      id: 'invalid-confidence',
      rawTextExact: '112/3A',
      polygon: _polygon(),
      confidence: double.nan,
    );
    final processor = OcrPageProcessor(
      engine: _FakeOcrEngine(_result(regions: [invalidConfidence])),
    );

    await expectLater(
      processor.process(input),
      throwsA(
        isA<OcrPageProcessingFailure>().having(
          (failure) => failure.code,
          'code',
          'invalid_region_confidence',
        ),
      ),
    );
  });

  test('rejects OCR polygons outside normalized source page', () async {
    final outside = OcrTextRegion(
      id: 'outside',
      rawTextExact: '112/3A',
      polygon: OcrRegionPolygon(const [
        NormalizedPagePoint(x: 0.8, y: 0.2),
        NormalizedPagePoint(x: 1.1, y: 0.2),
        NormalizedPagePoint(x: 1.1, y: 0.3),
        NormalizedPagePoint(x: 0.8, y: 0.3),
      ]),
    );
    final processor = OcrPageProcessor(
      engine: _FakeOcrEngine(_result(regions: [outside])),
    );

    await expectLater(
      processor.process(input),
      throwsA(
        isA<OcrPageProcessingFailure>().having(
          (failure) => failure.code,
          'code',
          'region_outside_page',
        ),
      ),
    );
  });
}
