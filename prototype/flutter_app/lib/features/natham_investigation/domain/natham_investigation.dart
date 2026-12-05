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
  });

  final Map<String, Object?> input;
  final NathamTriageResult result;
  final List<NathamInvestigationRevision> history;

  factory NathamInvestigation.fromJson(Map<String, Object?> json) {
    final rawHistory = json['history'];
    if (rawHistory != null && rawHistory is! List) {
      throw const FormatException('The Natham investigation history is invalid.');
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
          .map((entry) => NathamInvestigationRevision.fromJson(
                _asMap(entry, 'history entry'),
              ))
          .toList(growable: false),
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
