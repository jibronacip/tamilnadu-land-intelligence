import 'dart:convert';

import 'document_extraction.dart';

class ReviewedDocumentField {
  const ReviewedDocumentField({
    required this.fieldExtractionId,
    required this.documentVersionId,
    required this.documentName,
    required this.pageNumber,
    required this.fieldKey,
    required this.rawText,
    required this.reviewAction,
    required this.engineName,
    required this.engineVersion,
    this.reviewEventId,
    this.reviewedValue,
    this.reviewedAt,
  });

  final String fieldExtractionId;
  final String? reviewEventId;
  final String documentVersionId;
  final String documentName;
  final int pageNumber;
  final String fieldKey;
  final String rawText;
  final Object? reviewedValue;
  final FieldReviewAction? reviewAction;
  final DateTime? reviewedAt;
  final String engineName;
  final String engineVersion;

  bool get isReviewed =>
      reviewAction == FieldReviewAction.confirmed ||
      reviewAction == FieldReviewAction.corrected;

  String get reviewedValueText {
    if (!isReviewed) return rawText;
    final value = reviewedValue;
    if (value == null) return rawText;
    if (value is String) return value;
    return jsonEncode(value);
  }
}
