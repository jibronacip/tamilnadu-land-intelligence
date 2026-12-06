import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/document_extraction.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/document_field_comparison.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/reviewed_document_field.dart';

ReviewedDocumentField _field({
  String key = 'survey_number',
  String raw = 'S. No. 12',
  Object? value = 'S. No. 12',
  FieldReviewAction? action = FieldReviewAction.confirmed,
  String document = 'patta.pdf',
}) => ReviewedDocumentField(
  fieldExtractionId: '$document-$key',
  documentVersionId: document,
  documentName: document,
  pageNumber: 1,
  fieldKey: key,
  rawText: raw,
  reviewedValue: value,
  reviewAction: action,
  engineName: 'PaddleOCR',
  engineVersion: '3.7.0',
);

void main() {
  test('groups only explicitly classified fields and sorts their labels', () {
    final groups = DocumentFieldComparison.build([
      _field(key: 'owner_name', raw: 'Ravi'),
      _field(key: 'ocr_text', raw: 'unclassified'),
      _field(key: 'survey_number', raw: '12'),
    ]);
    expect(groups.map((item) => item.fieldKey), [
      'owner_name',
      'survey_number',
    ]);
    expect(groups.every((item) => item.sources.length == 1), isTrue);
  });

  test(
    'normalizes case and whitespace without changing displayed source values',
    () {
      final comparison = DocumentFieldComparison.build([
        _field(document: 'one.pdf', raw: 'S.No. 12', value: '  S.No.   12 '),
        _field(document: 'two.pdf', raw: 's.no. 12', value: 's.no. 12'),
      ]).single;
      expect(comparison.hasDifference, isFalse);
      expect(comparison.sources.first.rawText, 'S.No. 12');
      expect(comparison.sources.first.reviewedValueText, '  S.No.   12 ');
    },
  );

  test(
    'reports a difference between reviewed values from separate documents',
    () {
      final comparison = DocumentFieldComparison.build([
        _field(document: 'one.pdf', value: 'Survey 12'),
        _field(document: 'two.pdf', value: 'Survey 13'),
      ]).single;
      expect(comparison.hasMultipleSources, isTrue);
      expect(comparison.hasDifference, isTrue);
    },
  );

  test(
    'keeps unreviewed evidence visible without treating it as an accepted difference',
    () {
      final comparison = DocumentFieldComparison.build([
        _field(document: 'one.pdf', value: 'Survey 12'),
        _field(
          document: 'two.pdf',
          raw: 'Survey 13',
          value: null,
          action: null,
        ),
      ]).single;
      expect(comparison.hasUnreviewed, isTrue);
      expect(comparison.hasDifference, isFalse);
    },
  );
}
