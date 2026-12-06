import 'reviewed_document_field.dart';

const comparableDocumentFieldKeys = <String, String>{
  'owner_name': 'Owner name',
  'survey_number': 'Survey number',
  'subdivision_number': 'Subdivision number',
  'extent': 'Land extent',
  'document_date': 'Document date',
  'registration_number': 'Registration number',
  'village': 'Village',
  'taluk': 'Taluk',
  'district': 'District',
  'patta_number': 'Patta number',
  'tslr_number': 'TSLR number',
};

class DocumentFieldComparison {
  const DocumentFieldComparison({
    required this.fieldKey,
    required this.label,
    required this.sources,
  });

  final String fieldKey;
  final String label;
  final List<ReviewedDocumentField> sources;

  bool get hasUnreviewed => sources.any((field) => !field.isReviewed);

  bool get hasDifference {
    final values = sources
        .where((field) => field.isReviewed)
        .map(_comparisonValue)
        .where((value) => value.isNotEmpty)
        .toSet();
    return values.length > 1;
  }

  bool get hasMultipleSources => sources.length > 1;

  static List<DocumentFieldComparison> build(
    List<ReviewedDocumentField> fields,
  ) {
    final grouped = <String, List<ReviewedDocumentField>>{};
    for (final field in fields) {
      if (!comparableDocumentFieldKeys.containsKey(field.fieldKey)) continue;
      grouped.putIfAbsent(field.fieldKey, () => []).add(field);
    }
    final comparisons = grouped.entries.map((entry) {
      final sources = List<ReviewedDocumentField>.unmodifiable(entry.value);
      return DocumentFieldComparison(
        fieldKey: entry.key,
        label: comparableDocumentFieldKeys[entry.key]!,
        sources: sources,
      );
    }).toList();
    comparisons.sort((left, right) => left.label.compareTo(right.label));
    return List.unmodifiable(comparisons);
  }

  static String _comparisonValue(ReviewedDocumentField field) => field
      .reviewedValueText
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ')
      .toLowerCase();
}
