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
