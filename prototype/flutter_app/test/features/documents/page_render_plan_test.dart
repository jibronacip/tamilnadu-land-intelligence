import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/document_artifact.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/page_render_plan.dart';

DocumentArtifact _artifact({
  DocumentMediaType type = DocumentMediaType.pdf,
}) =>
    DocumentArtifact(
      id: 'a' * 32,
      caseId: 'synthetic-case',
      originalFileName: 'synthetic-source',
      mediaType: type,
      byteLength: 1024,
      sha256: 'b' * 64,
      relativeStoragePath: 'documents/${'a' * 32}/original',
      importedAt: DateTime.utc(2026, 12, 3),
      integrityState: DocumentIntegrityState.verified,
    );

DocumentPage _page({
  int pageNumber = 1,
  double width = 612,
  double height = 792,
  DocumentPageUnit unit = DocumentPageUnit.pdfPoint,
  int rotation = 0,
}) =>
    DocumentPage(
      artifactId: 'a' * 32,
      pageNumber: pageNumber,
      width: width,
      height: height,
      unit: unit,
      intrinsicRotationDegrees: rotation,
    );

void main() {
  const planner = PageRenderPlanner();

  test('plans a PDF page at target DPI within render limits', () {
    final plan = planner.plan(_artifact(), _page());

    expect(plan.pageNumber, 1);
    expect(plan.targetDpi, 200);
    expect(plan.outputWidth, 1700);
    expect(plan.outputHeight, 2200);
    expect(plan.estimatedRgbaBytes, lessThanOrEqualTo(32000000));
    expect(plan.sourceUnit, DocumentPageUnit.pdfPoint);
  });

  test('downscales large source images without changing aspect ratio', () {
    final plan = planner.plan(
      _artifact(type: DocumentMediaType.jpeg),
      _page(
        width: 12000,
        height: 9000,
        unit: DocumentPageUnit.imagePixel,
      ),
    );

    expect(plan.outputWidth, lessThanOrEqualTo(4096));
    expect(plan.outputHeight, lessThanOrEqualTo(4096));
    expect(plan.outputWidth * plan.outputHeight, lessThanOrEqualTo(8000000));
    expect(plan.estimatedRgbaBytes, lessThanOrEqualTo(32000000));
    expect(plan.targetDpi, isNull);
    expect(plan.outputWidth / plan.outputHeight, closeTo(4 / 3, 0.001));
  });

  test('keeps source rotation metadata separate from source dimensions', () {
    final plan = planner.plan(_artifact(), _page(rotation: 90));

    expect(plan.sourceRotationDegrees, 90);
    expect(plan.sourceWidth, 612);
    expect(plan.sourceHeight, 792);
  });

  test('preserves source dimensions for all quarter-turn rotations', () {
    for (final rotation in [0, 90, 180, 270]) {
      final plan = planner.plan(
        _artifact(),
        _page(rotation: rotation),
      );

      expect(plan.sourceRotationDegrees, rotation);
      expect(plan.sourceWidth, 612);
      expect(plan.sourceHeight, 792);
      expect(plan.outputWidth, 1700);
      expect(plan.outputHeight, 2200);
    }
  });

  test('rejects a page linked to another artifact', () {
    final page = DocumentPage(
      artifactId: 'c' * 32,
      pageNumber: 1,
      width: 612,
      height: 792,
      unit: DocumentPageUnit.pdfPoint,
    );

    expect(
      () => planner.plan(_artifact(), page),
      throwsA(
        isA<PageRenderPlanningFailure>().having(
          (failure) => failure.code,
          'code',
          'source_artifact_mismatch',
        ),
      ),
    );
  });

  test('rejects a media type and page unit mismatch', () {
    expect(
      () => planner.plan(
        _artifact(type: DocumentMediaType.png),
        _page(),
      ),
      throwsA(
        isA<PageRenderPlanningFailure>().having(
          (failure) => failure.code,
          'code',
          'source_media_unit_mismatch',
        ),
      ),
    );
  });

  test('rejects non-finite or non-positive source dimensions', () {
    expect(
      () => planner.plan(_artifact(), _page(width: double.infinity)),
      throwsA(
        isA<PageRenderPlanningFailure>().having(
          (failure) => failure.code,
          'code',
          'invalid_source_dimensions',
        ),
      ),
    );
    expect(
      () => planner.plan(_artifact(), _page(height: 0)),
      throwsA(isA<PageRenderPlanningFailure>()),
    );
    expect(
      () => planner.plan(
        _artifact(),
        _page(width: 1e308, height: 1e308),
      ),
      throwsA(
        isA<PageRenderPlanningFailure>().having(
          (failure) => failure.code,
          'code',
          'invalid_source_dimensions',
        ),
      ),
    );
  });
}
