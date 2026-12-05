import 'dart:convert';

import '../../../core/network/json_api.dart';
import '../domain/natham_investigation.dart';

abstract interface class NathamInvestigationRepository {
  Future<NathamTriageResult> preview({
    required String caseId,
    required Map<String, Object?> input,
  });

  Future<List<NathamInvestigationSummary>> getInvestigations(String caseId);

  Future<NathamInvestigation> getInvestigation({
    required String caseId,
    required String investigationId,
  });

  Future<NathamInvestigation> createInvestigation({
    required String caseId,
    required Map<String, Object?> input,
    String? title,
  });

  Future<NathamInvestigation> updateInvestigation({
    required String caseId,
    required String investigationId,
    required int expectedVersion,
    required Map<String, Object?> input,
    String? title,
  });
}

class ApiNathamInvestigationRepository
    implements NathamInvestigationRepository {
  const ApiNathamInvestigationRepository(this._api);

  final JsonApi _api;

  static final _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-8][0-9a-fA-F]{3}-[89aAbB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
  );

  String _casePath(String caseId) {
    _validateUuid(caseId, 'caseId');
    return 'cases/$caseId/natham-investigation';
  }

  @override
  Future<NathamTriageResult> preview({
    required String caseId,
    required Map<String, Object?> input,
  }) async {
    _validateInput(input);
    final envelope = _asMap(await _api.postJson(
      '${_casePath(caseId)}/triage',
      body: input,
    ));
    return NathamTriageResult.fromJson(_asMap(envelope['data']));
  }

  @override
  Future<List<NathamInvestigationSummary>> getInvestigations(
    String caseId,
  ) async {
    final envelope = _asMap(await _api.getJson(_casePath(caseId)));
    final rows = envelope['data'];
    if (rows is! List) {
      throw const FormatException('The Natham investigation list is invalid.');
    }
    return rows
        .map((row) => NathamInvestigationSummary.fromJson(_asMap(row)))
        .toList(growable: false);
  }

  @override
  Future<NathamInvestigation> getInvestigation({
    required String caseId,
    required String investigationId,
  }) async {
    _validateUuid(investigationId, 'investigationId');
    final envelope = _asMap(
      await _api.getJson('${_casePath(caseId)}/$investigationId'),
    );
    return NathamInvestigation.fromJson(_asMap(envelope['data']));
  }

  @override
  Future<NathamInvestigation> createInvestigation({
    required String caseId,
    required Map<String, Object?> input,
    String? title,
  }) async {
    _validateInput(input);
    final body = <String, Object?>{'input': input};
    final cleanTitle = _optionalTitle(title);
    if (cleanTitle != null) body['title'] = cleanTitle;
    final envelope = _asMap(
      await _api.postJson(_casePath(caseId), body: body),
    );
    return NathamInvestigation.fromJson(_asMap(envelope['data']));
  }

  @override
  Future<NathamInvestigation> updateInvestigation({
    required String caseId,
    required String investigationId,
    required int expectedVersion,
    required Map<String, Object?> input,
    String? title,
  }) async {
    _validateUuid(investigationId, 'investigationId');
    if (expectedVersion < 1) {
      throw ArgumentError.value(expectedVersion, 'expectedVersion');
    }
    _validateInput(input);
    final body = <String, Object?>{
      'expectedVersion': expectedVersion,
      'input': input,
    };
    final cleanTitle = _optionalTitle(title);
    if (cleanTitle != null) body['title'] = cleanTitle;
    final envelope = _asMap(await _api.patchJson(
      '${_casePath(caseId)}/$investigationId',
      body: body,
    ));
    return NathamInvestigation.fromJson(_asMap(envelope['data']));
  }

  String? _optionalTitle(String? title) {
    if (title == null) return null;
    final clean = title.trim();
    if (clean.isEmpty || clean.length > 160) {
      throw ArgumentError.value(title, 'title', 'Enter 1 to 160 characters.');
    }
    return clean;
  }

  void _validateInput(Map<String, Object?> input) {
    try {
      final encoded = jsonEncode(input);
      if (utf8.encode(encoded).length > 900 * 1024) {
        throw const FormatException(
          'The Natham investigation input exceeds the 900 KB limit.',
        );
      }
    } on JsonUnsupportedObjectError {
      throw const FormatException('The Natham investigation input is not valid JSON.');
    }
  }

  void _validateUuid(String value, String field) {
    if (!_uuidPattern.hasMatch(value)) {
      throw ArgumentError.value(value, field, 'A valid UUID is required.');
    }
  }

  Map<String, Object?> _asMap(Object? value) {
    if (value is Map<String, Object?>) return value;
    if (value is Map) return value.cast<String, Object?>();
    throw const FormatException('The Natham API returned an invalid object.');
  }
}
