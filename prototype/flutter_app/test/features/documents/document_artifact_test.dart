import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/document_artifact.dart';

void main() {
  group('NormalizedPageBounds', () {
    test('accepts a valid source-page rectangle', () {
      const bounds = NormalizedPageBounds(
        left: 0.1,
        top: 0.2,
        width: 0.3,
        height: 0.4,
      );

      expect(bounds.left, 0.1);
      expect(bounds.top, 0.2);
      expect(bounds.width, 0.3);
      expect(bounds.height, 0.4);
    });

    test('rejects a rectangle outside the source page', () {
      expect(
        () => NormalizedPageBounds(
          left: 0.8,
          top: 0.2,
          width: 0.3,
          height: 0.4,
        ),
        throwsAssertionError,
      );
    });
  });

  test('field extraction preserves raw OCR separately from review value', () {
    final extractedAt = DateTime.utc(2026, 12, 2);
    final field = ExtractedField(
      id: 'field-synthetic-001',
      artifactId: 'artifact-synthetic-001',
      pageNumber: 2,
      fieldKey: DocumentFieldKey.surveyNumber,
      rawTextExact: '112/3A',
      parsedValue: '112/3A',
      normalizedSearchValue: '112/3A',
      ocrEngine: 'synthetic-ocr',
      ocrEngineVersion: '1.0',
      extractedAt: DateTime.utc(2026, 12, 2),
      reviewState: FieldReviewState.corrected,
      bounds: NormalizedPageBounds(
        left: 0.1,
        top: 0.2,
        width: 0.2,
        height: 0.05,
      ),
    );

    final review = FieldReviewEvent(
      id: 'review-synthetic-001',
      fieldId: 'field-synthetic-001',
      previousState: FieldReviewState.unreviewed,
      newState: FieldReviewState.corrected,
      originalExtractedText: '112/3A',
      userEnteredValue: '112/3B',
      reviewerId: 'synthetic-user',
      reviewedAt: DateTime.utc(2026, 12, 2),
    );

    expect(field.rawTextExact, '112/3A');
    expect(review.originalExtractedText, field.rawTextExact);
    expect(review.userEnteredValue, '112/3B');
    expect(field.pageNumber, 2);
    expect(field.extractedAt, extractedAt);
  });

  group('source-page coordinate transforms', () {
    const source = NormalizedPageBounds(
      left: 0.1,
      top: 0.2,
      width: 0.3,
      height: 0.4,
    );

    test('keeps the source rectangle unchanged at zero degrees', () {
      expect(source.rotatedClockwise(0), same(source));
    });

    test('maps the rectangle clockwise at 90 degrees', () {
      final rotated = source.rotatedClockwise(90);

      expect(rotated.left, closeTo(0.4, 0.000001));
      expect(rotated.top, closeTo(0.1, 0.000001));
      expect(rotated.width, closeTo(0.4, 0.000001));
      expect(rotated.height, closeTo(0.3, 0.000001));
    });

    test('maps the rectangle at 180 and 270 degrees', () {
      final halfTurn = source.rotatedClockwise(180);
      final threeQuarterTurn = source.rotatedClockwise(270);

      expect(halfTurn.left, closeTo(0.6, 0.000001));
      expect(halfTurn.top, closeTo(0.4, 0.000001));
      expect(threeQuarterTurn.left, closeTo(0.2, 0.000001));
      expect(threeQuarterTurn.top, closeTo(0.6, 0.000001));
      expect(threeQuarterTurn.width, closeTo(0.4, 0.000001));
      expect(threeQuarterTurn.height, closeTo(0.3, 0.000001));
    });

    test('rejects unsupported rotation angles', () {
      expect(() => source.rotatedClockwise(45), throwsArgumentError);
    });
  });

  test('document page uses 1-based numbering and quarter-turn rotation', () {
    const page = DocumentPage(
      artifactId: 'artifact-synthetic-001',
      pageNumber: 1,
      width: 595,
      height: 842,
      unit: DocumentPageUnit.pdfPoint,
      intrinsicRotationDegrees: 90,
    );

    expect(page.pageNumber, 1);
    expect(page.intrinsicRotationDegrees, 90);
  });

  test('document derivative requires a source artifact and positive page', () {
    expect(
      () => DocumentDerivative(
        id: 'derivative-synthetic-001',
        parentArtifactId: 'artifact-synthetic-001',
        kind: DocumentDerivativeKind.pageRender,
        contentSha256: 'a' * 64,
        generator: 'synthetic-renderer',
        generatorVersion: '1.0',
        createdAt: DateTime.utc(2026, 12, 2),
        pageNumber: 0,
      ),
      throwsAssertionError,
    );
  });
}
