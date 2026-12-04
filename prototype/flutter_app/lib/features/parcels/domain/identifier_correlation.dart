class IdentifierCorrelationReviewEvent {
  const IdentifierCorrelationReviewEvent({
    required this.id,
    required this.newStatus,
    required this.reason,
    required this.createdAt,
    this.previousStatus,
    this.reviewerUserId,
  });

  final String id;
  final String? previousStatus;
  final String newStatus;
  final String reason;
  final String? reviewerUserId;
  final DateTime createdAt;

  factory IdentifierCorrelationReviewEvent.fromJson(Map<String, Object?> json) {
    return IdentifierCorrelationReviewEvent(
      id: _requiredString(json, 'id'),
      previousStatus: json['previousStatus'] as String?,
      newStatus: _requiredString(json, 'newStatus'),
      reason: _requiredString(json, 'reason'),
      reviewerUserId: json['reviewerUserId'] as String?,
      createdAt: _requiredDate(json, 'createdAt'),
    );
  }
}

class IdentifierCorrelation {
  const IdentifierCorrelation({
    required this.id,
    required this.caseId,
    required this.fromIdentifierId,
    required this.toIdentifierId,
    required this.relation,
    required this.evidenceSummary,
    required this.status,
    required this.createdAt,
    this.evidenceReference,
    this.sourceDocumentVersionId,
    this.fromSystem,
    this.fromRawValue,
    this.toSystem,
    this.toRawValue,
    this.reviewedBy,
    this.reviewedAt,
    this.reviewEvents = const [],
  });

  final String id;
  final String caseId;
  final String fromIdentifierId;
  final String toIdentifierId;
  final String relation;
  final String evidenceSummary;
  final String status;
  final DateTime createdAt;
  final String? evidenceReference;
  final String? sourceDocumentVersionId;
  final String? fromSystem;
  final String? fromRawValue;
  final String? toSystem;
  final String? toRawValue;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final List<IdentifierCorrelationReviewEvent> reviewEvents;

  factory IdentifierCorrelation.fromJson(Map<String, Object?> json) {
    final rawEvents = json['reviewEvents'];
    if (rawEvents != null && rawEvents is! List) {
      throw const FormatException('The API correlation review history is invalid.');
    }
    return IdentifierCorrelation(
      id: _requiredString(json, 'id'),
      caseId: _requiredString(json, 'caseId'),
      fromIdentifierId: _requiredString(json, 'fromIdentifierId'),
      toIdentifierId: _requiredString(json, 'toIdentifierId'),
      relation: _requiredString(json, 'relation'),
      evidenceSummary: _requiredString(json, 'evidenceSummary'),
      status: _requiredString(json, 'status'),
      createdAt: _requiredDate(json, 'createdAt'),
      evidenceReference: json['evidenceReference'] as String?,
      sourceDocumentVersionId: json['sourceDocumentVersionId'] as String?,
      fromSystem: json['fromSystem'] as String?,
      fromRawValue: json['fromRawValue'] as String?,
      toSystem: json['toSystem'] as String?,
      toRawValue: json['toRawValue'] as String?,
      reviewedBy: json['reviewedBy'] as String?,
      reviewedAt: _optionalDate(json['reviewedAt']),
      reviewEvents: (rawEvents as List? ?? const [])
          .map((event) => IdentifierCorrelationReviewEvent.fromJson(_asMap(event)))
          .toList(),
    );
  }
}

String _requiredString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('The API correlation response has no valid $key.');
  }
  return value;
}

DateTime _requiredDate(Map<String, Object?> json, String key) {
  final value = json[key];
  final parsed = value is String ? DateTime.tryParse(value) : null;
  if (parsed == null) {
    throw FormatException('The API correlation date $key is invalid.');
  }
  return parsed;
}

DateTime? _optionalDate(Object? value) {
  if (value == null) return null;
  final parsed = value is String ? DateTime.tryParse(value) : null;
  if (parsed == null) {
    throw const FormatException('The API correlation review date is invalid.');
  }
  return parsed;
}

Map<String, Object?> _asMap(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) return value.cast<String, Object?>();
  throw const FormatException('The API returned an invalid correlation event.');
}
