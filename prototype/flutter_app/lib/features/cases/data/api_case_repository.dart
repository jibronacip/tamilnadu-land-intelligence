import '../../../core/network/json_api.dart';
import '../domain/land_case.dart';

abstract interface class CaseRepository {
  Future<List<LandCase>> getCases();

  Future<LandCase> createCase({
    required String title,
    String? goalCode,
    String? goalDescription,
    String? preferredLanguage,
  });

  Future<LandCase> getCase(String caseId);
}

class ApiCaseRepository implements CaseRepository {
  const ApiCaseRepository(this._api);

  final JsonApi _api;

  @override
  Future<List<LandCase>> getCases() async {
    final envelope = _asMap(await _api.getJson('cases'));
    final rows = envelope['data'];
    if (rows is! List) {
      throw const FormatException('The API case list response is invalid.');
    }
    return rows.map((row) => LandCase.fromJson(_asMap(row))).toList();
  }

  @override
  Future<LandCase> createCase({
    required String title,
    String? goalCode,
    String? goalDescription,
    String? preferredLanguage,
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty || cleanTitle.length > 160) {
      throw ArgumentError.value(title, 'title', 'Enter 1 to 160 characters.');
    }
    final body = <String, Object?>{'title': cleanTitle};
    if (goalCode != null) body['goalCode'] = goalCode;
    if (goalDescription != null) body['goalDescription'] = goalDescription;
    if (preferredLanguage != null) {
      if (!const ['en', 'ta'].contains(preferredLanguage)) {
        throw ArgumentError.value(preferredLanguage, 'preferredLanguage');
      }
      body['preferredLanguage'] = preferredLanguage;
    }
    final envelope = _asMap(
      await _api.postJson('cases', body: body),
    );
    return LandCase.fromJson(_asMap(envelope['data']));
  }

  @override
  Future<LandCase> getCase(String caseId) async {
    final envelope = _asMap(await _api.getJson('cases/$caseId'));
    return LandCase.fromJson(_asMap(envelope['data']));
  }

  Map<String, Object?> _asMap(Object? value) {
    if (value is Map<String, Object?>) return value;
    if (value is Map) return value.cast<String, Object?>();
    throw const FormatException('The API returned an invalid object.');
  }
}
