import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/features/natham_investigation/domain/natham_investigation.dart';

void main() {
  test('parses the immutable OCR field and review-event provenance', () {
    final source = NathamSourceField.fromJson({
      'fieldExtractionId': 'e2f6b0d4-8c3a-4f7b-9d1e-6a2c5b8f3d7e',
      'reviewEventId': 'f3a7c1e5-9d4b-4a8c-8e2f-7b3d6c9a1e5f',
      'documentId': 'a1b2c3d4-e5f6-4789-8abc-def012345678',
      'documentVersionId': 'b2c3d4e5-f6a7-4890-9bcd-ef0123456789',
      'documentName': 'natham-a-register.pdf',
      'pageNumber': 2,
      'fieldKey': 'survey_number',
      'rawText': '142/3A',
      'parsedValue': {'value': '142/3A'},
      'normalizedValue': {'value': '142/3A'},
      'confidence': '0.9700',
      'reviewAction': 'confirmed',
      'reviewedValue': {'value': '142/3A'},
      'reviewedAt': '2026-12-06T04:00:00.000Z',
      'engineName': 'synthetic-test',
      'engineVersion': '1.0',
    });

    expect(source.fieldExtractionId, 'e2f6b0d4-8c3a-4f7b-9d1e-6a2c5b8f3d7e');
    expect(source.reviewEventId, 'f3a7c1e5-9d4b-4a8c-8e2f-7b3d6c9a1e5f');
    expect(source.pageNumber, 2);
    expect(source.confidence, 0.97);
    expect(source.reviewAction, 'confirmed');
    expect(source.reviewedValue, {'value': '142/3A'});
    expect(source.reviewedAt.isUtc, isTrue);
  });

  test('rejects an incomplete source reference', () {
    expect(
      () => NathamSourceField.fromJson({'fieldExtractionId': 'field-1'}),
      throwsFormatException,
    );
  });
}
