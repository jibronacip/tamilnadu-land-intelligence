class NathamTriageResult {
  const NathamTriageResult({
    required this.schemaVersion,
    required this.status,
    required this.payload,
  });

  final String schemaVersion;
  final String status;
  final Map<String, Object?> payload;

  List<Map<String, Object?>> get findings =>
      _mapList(payload['findings'], 'findings');

  List<Map<String, Object?>> get evidenceRequests =>
      _mapList(payload['evidenceRequests'], 'evidenceRequests');

  List<Map<String, Object?>> get sourceFields =>
      _mapList(payload['sourceFields'] ?? const [], 'sourceFields');

  List<String> get nextSteps {
    final value = payload['nextSteps'];
    if (value is! List || value.any((item) => item is! String)) {
      throw const FormatException('The Natham triage next steps are invalid.');
    }
    return value.cast<String>();
  }

  factory NathamTriageResult.fromJson(Map<String, Object?> json) {
    return NathamTriageResult(
      schemaVersion: _requiredString(json, 'schemaVersion'),
      status: _requiredString(json, 'status'),
      payload: json,
    );
  }
}

class NathamInvestigationSummary {
  const NathamInvestigationSummary({
    required this.id,
    required this.title,
    required this.issue,
    required this.status,
    required this.revision,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String issue;
  final String status;
  final int revision;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory NathamInvestigationSummary.fromJson(Map<String, Object?> json) {
    return NathamInvestigationSummary(
      id: _requiredString(json, 'id'),
      title: _requiredString(json, 'title'),
      issue: _requiredString(json, 'issue'),
      status: _requiredString(json, 'status'),
      revision: _requiredInt(json, 'revision'),
      createdAt: _requiredDate(json, 'createdAt'),
      updatedAt: _requiredDate(json, 'updatedAt'),
    );
  }
}

class NathamInvestigationRevision {
  const NathamInvestigationRevision({
    required this.revision,
    required this.createdAt,
  });

  final int revision;
  final DateTime createdAt;

  factory NathamInvestigationRevision.fromJson(Map<String, Object?> json) {
    return NathamInvestigationRevision(
      revision: _requiredInt(json, 'revision'),
      createdAt: _requiredDate(json, 'createdAt'),
    );
  }
}

class NathamInvestigation extends NathamInvestigationSummary {
  const NathamInvestigation({
    required super.id,
    required super.title,
    required super.issue,
    required super.status,
    required super.revision,
    required super.createdAt,
    required super.updatedAt,
    required this.input,
    required this.result,
    this.history = const [],
    this.sourceFields = const [],
  });

  final Map<String, Object?> input;
  final NathamTriageResult result;
  final List<NathamInvestigationRevision> history;
  final List<NathamSourceField> sourceFields;

  factory NathamInvestigation.fromJson(Map<String, Object?> json) {
    final rawHistory = json['history'];
    final rawSourceFields = json['sourceFields'];
    if (rawHistory != null && rawHistory is! List) {
      throw const FormatException(
        'The Natham investigation history is invalid.',
      );
    }
    if (rawSourceFields != null && rawSourceFields is! List) {
      throw const FormatException('The Natham source field list is invalid.');
    }
    return NathamInvestigation(
      id: _requiredString(json, 'id'),
      title: _requiredString(json, 'title'),
      issue: _requiredString(json, 'issue'),
      status: _requiredString(json, 'status'),
      revision: _requiredInt(json, 'revision'),
      createdAt: _requiredDate(json, 'createdAt'),
      updatedAt: _requiredDate(json, 'updatedAt'),
      input: _asMap(json['input'], 'input'),
      result: NathamTriageResult.fromJson(_asMap(json['result'], 'result')),
      history: (rawHistory as List? ?? const [])
          .map(
            (entry) => NathamInvestigationRevision.fromJson(
              _asMap(entry, 'history entry'),
            ),
          )
          .toList(growable: false),
      sourceFields: (rawSourceFields as List? ?? const [])
          .map(
            (entry) =>
                NathamSourceField.fromJson(_asMap(entry, 'source field')),
          )
          .toList(growable: false),
    );
  }
}

class NathamSourceField {
  const NathamSourceField({
    required this.fieldExtractionId,
    required this.reviewEventId,
    required this.documentId,
    required this.documentVersionId,
    required this.documentName,
    required this.pageNumber,
    required this.fieldKey,
    required this.rawText,
    required this.reviewAction,
    required this.reviewedValue,
    required this.reviewedAt,
    required this.engineName,
    required this.engineVersion,
    this.parsedValue,
    this.normalizedValue,
    this.confidence,
  });

  final String fieldExtractionId;
  final String reviewEventId;
  final String documentId;
  final String documentVersionId;
  final String documentName;
  final int pageNumber;
  final String fieldKey;
  final String rawText;
  final Object? parsedValue;
  final Object? normalizedValue;
  final double? confidence;
  final String reviewAction;
  final Object? reviewedValue;
  final DateTime reviewedAt;
  final String engineName;
  final String engineVersion;

  factory NathamSourceField.fromJson(Map<String, Object?> json) {
    return NathamSourceField(
      fieldExtractionId: _requiredString(json, 'fieldExtractionId'),
      reviewEventId: _requiredString(json, 'reviewEventId'),
      documentId: _requiredString(json, 'documentId'),
      documentVersionId: _requiredString(json, 'documentVersionId'),
      documentName: _requiredString(json, 'documentName'),
      pageNumber: _requiredInt(json, 'pageNumber'),
      fieldKey: _requiredString(json, 'fieldKey'),
      rawText: _requiredString(json, 'rawText'),
      parsedValue: json['parsedValue'],
      normalizedValue: json['normalizedValue'],
      confidence: _optionalDouble(json['confidence']),
      reviewAction: _requiredString(json, 'reviewAction'),
      reviewedValue: json['reviewedValue'],
      reviewedAt: _requiredDate(json, 'reviewedAt'),
      engineName: _requiredString(json, 'engineName'),
      engineVersion: _requiredString(json, 'engineVersion'),
    );
  }
}

String _requiredString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('The Natham API response has no valid $key.');
  }
  return value;
}

int _requiredInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is int && value > 0) return value;
  throw FormatException('The Natham API response has no valid $key.');
}

double? _optionalDouble(Object? value) {
  if (value == null) return null;
  final parsed = switch (value) {
    num number => number.toDouble(),
    String text => double.tryParse(text),
    _ => null,
  };
  if (parsed == null || !parsed.isFinite) {
    throw const FormatException('The Natham API confidence value is invalid.');
  }
  return parsed;
}

DateTime _requiredDate(Map<String, Object?> json, String key) {
  final value = json[key];
  final parsed = value is String ? DateTime.tryParse(value) : null;
  if (parsed == null) {
    throw FormatException('The Natham API date $key is invalid.');
  }
  return parsed;
}

Map<String, Object?> _asMap(Object? value, String label) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) return value.cast<String, Object?>();
  throw FormatException('The Natham API $label is invalid.');
}

List<Map<String, Object?>> _mapList(Object? value, String label) {
  if (value is! List) {
    throw FormatException('The Natham API $label are invalid.');
  }
  return value
      .map((entry) => _asMap(entry, '$label entry'))
      .toList(growable: false);
}
