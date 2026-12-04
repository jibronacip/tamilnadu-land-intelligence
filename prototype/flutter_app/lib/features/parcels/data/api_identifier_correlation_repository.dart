import '../../../core/network/json_api.dart';
import '../domain/identifier_correlation.dart';

abstract interface class IdentifierCorrelationRepository {
  Future<List<IdentifierCorrelation>> getCorrelations(String caseId);

  Future<IdentifierCorrelation> proposeCorrelation({
    required String caseId,
    required String fromIdentifierId,
    required String toIdentifierId,
    required String relation,
    required String evidenceSummary,
    String? evidenceReference,
    String? sourceDocumentVersionId,
  });

  Future<void> reviewCorrelation({
    required String caseId,
    required String correlationId,
    required String status,
    required String reason,
  });
}

class ApiIdentifierCorrelationRepository
    implements IdentifierCorrelationRepository {
  const ApiIdentifierCorrelationRepository(this._api);

  final JsonApi _api;

  static const relations = {
    'same_as', 'split_into', 'merged_into', 'renumbered_to', 'partial', 'uncertain'
  };
  static const reviewStatuses = {'accepted', 'rejected', 'needs_more_evidence'};

  @override
  Future<List<IdentifierCorrelation>> getCorrelations(String caseId) async {
    _validateUuid(caseId, 'caseId');
    final envelope = _asMap(await _api.getJson('cases/$caseId/identifier-correlations'));
    final rows = envelope['data'];
    if (rows is! List) {
      throw const FormatException('The API correlation list response is invalid.');
    }
    return rows
        .map((row) => IdentifierCorrelation.fromJson(_asMap(row)))
        .toList();
  }

  @override
  Future<IdentifierCorrelation> proposeCorrelation({
    required String caseId,
    required String fromIdentifierId,
    required String toIdentifierId,
    required String relation,
    required String evidenceSummary,
    String? evidenceReference,
    String? sourceDocumentVersionId,
  }) async {
    _validateUuid(caseId, 'caseId');
    _validateUuid(fromIdentifierId, 'fromIdentifierId');
    _validateUuid(toIdentifierId, 'toIdentifierId');
    if (fromIdentifierId == toIdentifierId) {
      throw ArgumentError('A correlation must connect different identifiers.');
    }
    if (!relations.contains(relation)) {
      throw ArgumentError.value(relation, 'relation');
    }
    final summary = evidenceSummary.trim();
    if (summary.isEmpty || summary.length > 2000) {
      throw ArgumentError.value(evidenceSummary, 'evidenceSummary');
    }
    if (evidenceReference != null &&
        (evidenceReference.trim().isEmpty || evidenceReference.length > 500)) {
      throw ArgumentError.value(evidenceReference, 'evidenceReference');
    }
    if (sourceDocumentVersionId != null) {
      _validateUuid(sourceDocumentVersionId, 'sourceDocumentVersionId');
    }
    final body = <String, Object?>{
      'fromIdentifierId': fromIdentifierId,
      'toIdentifierId': toIdentifierId,
      'relation': relation,
      'evidenceSummary': summary,
    };
    if (evidenceReference != null) {
      body['evidenceReference'] = evidenceReference.trim();
    }
    if (sourceDocumentVersionId != null) {
      body['sourceDocumentVersionId'] = sourceDocumentVersionId;
    }
    final envelope = _asMap(await _api.postJson(
      'cases/$caseId/identifier-correlations',
      body: body,
    ));
    return IdentifierCorrelation.fromJson(_asMap(envelope['data']));
  }

  @override
  Future<void> reviewCorrelation({
    required String caseId,
    required String correlationId,
    required String status,
    required String reason,
  }) async {
    _validateUuid(caseId, 'caseId');
    _validateUuid(correlationId, 'correlationId');
    if (!reviewStatuses.contains(status)) {
      throw ArgumentError.value(status, 'status');
    }
    final cleanReason = reason.trim();
    if (cleanReason.isEmpty || cleanReason.length > 2000) {
      throw ArgumentError.value(reason, 'reason');
    }
    await _api.postJson(
      'cases/$caseId/identifier-correlations/$correlationId/reviews',
      body: {'status': status, 'reason': cleanReason},
    );
  }

  void _validateUuid(String value, String field) {
    if (!RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-8][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
    ).hasMatch(value)) {
      throw ArgumentError.value(value, field, 'A valid UUID is required.');
    }
  }

  Map<String, Object?> _asMap(Object? value) {
    if (value is Map<String, Object?>) return value;
    if (value is Map) return value.cast<String, Object?>();
    throw const FormatException('The API returned an invalid object.');
  }
}
