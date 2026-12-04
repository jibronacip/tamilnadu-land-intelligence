import '../../../core/network/json_api.dart';
import '../domain/land_parcel.dart';

abstract interface class ParcelRepository {
  Future<List<LandParcel>> getParcels(String caseId);

  Future<LandParcel> createParcel({
    required String caseId,
    String localityType = 'unknown',
    String? district,
    String? taluk,
    String? revenueVillage,
    String? town,
    String? ward,
    String? block,
    String? description,
    List<Map<String, Object?>> identifiers = const [],
  });
}

class ApiParcelRepository implements ParcelRepository {
  const ApiParcelRepository(this._api);

  final JsonApi _api;

  @override
  Future<List<LandParcel>> getParcels(String caseId) async {
    _validateId(caseId);
    final envelope = _asMap(
      await _api.getJson('cases/$caseId/parcels'),
    );
    final rows = envelope['data'];
    if (rows is! List) {
      throw const FormatException('The API parcel list response is invalid.');
    }
    return rows.map((row) => LandParcel.fromJson(_asMap(row))).toList();
  }

  @override
  Future<LandParcel> createParcel({
    required String caseId,
    String localityType = 'unknown',
    String? district,
    String? taluk,
    String? revenueVillage,
    String? town,
    String? ward,
    String? block,
    String? description,
    List<Map<String, Object?>> identifiers = const [],
  }) async {
    _validateId(caseId);
    if (!const ['rural', 'urban', 'unknown'].contains(localityType)) {
      throw ArgumentError.value(localityType, 'localityType');
    }
    if (identifiers.length > 30) {
      throw ArgumentError.value(identifiers.length, 'identifiers');
    }
    final body = <String, Object?>{
      'localityType': localityType,
      'identifiers': identifiers,
    };
    final optional = <String, String?>{
      'district': district,
      'taluk': taluk,
      'revenueVillage': revenueVillage,
      'town': town,
      'ward': ward,
      'block': block,
      'description': description,
    };
    for (final entry in optional.entries) {
      if (entry.value != null) body[entry.key] = entry.value;
    }
    final envelope = _asMap(
      await _api.postJson('cases/$caseId/parcels', body: body),
    );
    return LandParcel.fromJson(_asMap(envelope['data']));
  }

  void _validateId(String value) {
    if (!RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-8][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
    ).hasMatch(value)) {
      throw ArgumentError.value(value, 'caseId', 'A valid case UUID is required.');
    }
  }

  Map<String, Object?> _asMap(Object? value) {
    if (value is Map<String, Object?>) return value;
    if (value is Map) return value.cast<String, Object?>();
    throw const FormatException('The API returned an invalid object.');
  }
}
