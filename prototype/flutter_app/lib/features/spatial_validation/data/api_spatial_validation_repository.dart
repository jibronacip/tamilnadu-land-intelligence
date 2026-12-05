import 'dart:convert';

import '../../../core/network/json_api.dart';
import '../domain/spatial_validation_report.dart';

abstract interface class SpatialValidationRepository {
  Future<List<SpatialValidationReportSummary>> getReports(String caseId);

  Future<SpatialValidationReportDetail> getReport({
    required String caseId,
    required String reportId,
  });

  Future<void> registerReport({
    required String caseId,
    required SpatialValidationReportImport report,
  });

  Future<void> submitReview({
    required String caseId,
    required String reportId,
    required String featureId,
    required String decision,
    required String reason,
  });
}

class ApiSpatialValidationRepository implements SpatialValidationRepository {
  const ApiSpatialValidationRepository(this._api);

  final JsonApi _api;

  static const decisions = {
    'confirmed_issue',
    'source_data_check',
    'not_actionable',
    'deferred',
  };

  @override
  Future<List<SpatialValidationReportSummary>> getReports(String caseId) async {
    _validateUuid(caseId, 'caseId');
    final envelope = _asMap(
      await _api.getJson('cases/$caseId/spatial-validation-reports'),
    );
    final rows = envelope['data'];
    if (rows is! List) {
      throw const FormatException('The spatial validation report list is invalid.');
    }
    return rows
        .map((row) => SpatialValidationReportSummary.fromJson(_asMap(row)))
        .toList(growable: false);
  }

  @override
  Future<SpatialValidationReportDetail> getReport({
    required String caseId,
    required String reportId,
  }) async {
    _validateUuid(caseId, 'caseId');
    _validateUuid(reportId, 'reportId');
    final envelope = _asMap(await _api.getJson(
      'cases/$caseId/spatial-validation-reports/$reportId',
    ));
    return SpatialValidationReportDetail.fromJson(_asMap(envelope['data']));
  }

  @override
  Future<void> registerReport({
    required String caseId,
    required SpatialValidationReportImport report,
  }) async {
    _validateUuid(caseId, 'caseId');
    if (utf8.encode(jsonEncode(report.payload)).length > 900 * 1024) {
      throw const FormatException('The encoded report exceeds the 900 KB registration limit.');
    }
    await _api.postJson(
      'cases/$caseId/spatial-validation-reports',
      body: report.payload,
    );
  }

  @override
  Future<void> submitReview({
    required String caseId,
    required String reportId,
    required String featureId,
    required String decision,
    required String reason,
  }) async {
    _validateUuid(caseId, 'caseId');
    _validateUuid(reportId, 'reportId');
    if (featureId.trim().isEmpty || featureId.length > 160) {
      throw ArgumentError.value(featureId, 'featureId');
    }
    if (!decisions.contains(decision)) {
      throw ArgumentError.value(decision, 'decision');
    }
    final cleanReason = reason.trim();
    if (cleanReason.isEmpty || cleanReason.length > 2000) {
      throw ArgumentError.value(reason, 'reason');
    }
    await _api.postJson(
      'cases/$caseId/spatial-validation-reports/$reportId/reviews',
      body: {
        'featureId': featureId,
        'decision': decision,
        'reason': cleanReason,
      },
    );
  }

  void _validateUuid(String value, String field) {
    if (!RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-8][0-9a-fA-F]{3}-[89aAbB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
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
