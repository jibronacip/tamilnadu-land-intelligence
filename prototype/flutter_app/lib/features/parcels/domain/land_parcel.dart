class ParcelIdentifier {
  const ParcelIdentifier({
    required this.id,
    required this.system,
    required this.rawValue,
    this.normalizedValue,
    this.validFrom,
    this.validTo,
  });

  final String id;
  final String system;
  final String rawValue;
  final String? normalizedValue;
  final DateTime? validFrom;
  final DateTime? validTo;

  factory ParcelIdentifier.fromJson(Map<String, Object?> json) {
    return ParcelIdentifier(
      id: _requiredString(json, 'id'),
      system: _requiredString(json, 'system'),
      rawValue: _requiredString(json, 'rawValue'),
      normalizedValue: json['normalizedValue'] as String?,
      validFrom: _optionalDate(json['validFrom']),
      validTo: _optionalDate(json['validTo']),
    );
  }

  static String _requiredString(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is! String || value.isEmpty) {
      throw FormatException('The API identifier response has no valid $key.');
    }
    return value;
  }

  static DateTime? _optionalDate(Object? value) {
    if (value == null) return null;
    if (value is! String) {
      throw const FormatException('The API identifier date is invalid.');
    }
    final parsed = DateTime.tryParse(value);
    if (parsed == null) {
      throw const FormatException('The API identifier date is invalid.');
    }
    return parsed;
  }
}

class LandParcel {
  const LandParcel({
    required this.id,
    required this.caseId,
    required this.localityType,
    required this.identifiers,
    required this.createdAt,
    this.district,
    this.taluk,
    this.revenueVillage,
    this.town,
    this.ward,
    this.block,
    this.description,
  });

  final String id;
  final String caseId;
  final String localityType;
  final List<ParcelIdentifier> identifiers;
  final DateTime createdAt;
  final String? district;
  final String? taluk;
  final String? revenueVillage;
  final String? town;
  final String? ward;
  final String? block;
  final String? description;

  factory LandParcel.fromJson(Map<String, Object?> json) {
    final rawIdentifiers = json['identifiers'];
    if (rawIdentifiers is! List) {
      throw const FormatException('The API parcel identifiers are invalid.');
    }
    final createdAtValue = json['createdAt'];
    final createdAt = createdAtValue is String
        ? DateTime.tryParse(createdAtValue)
        : null;
    if (createdAt == null) {
      throw const FormatException('The API parcel creation date is invalid.');
    }
    return LandParcel(
      id: _requiredString(json, 'id'),
      caseId: _requiredString(json, 'caseId'),
      localityType: _requiredString(json, 'localityType'),
      identifiers: rawIdentifiers
          .map((item) => ParcelIdentifier.fromJson(_asMap(item)))
          .toList(),
      createdAt: createdAt,
      district: json['district'] as String?,
      taluk: json['taluk'] as String?,
      revenueVillage: json['revenueVillage'] as String?,
      town: json['town'] as String?,
      ward: json['ward'] as String?,
      block: json['block'] as String?,
      description: json['description'] as String?,
    );
  }

  static String _requiredString(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is! String || value.isEmpty) {
      throw FormatException('The API parcel response has no valid $key.');
    }
    return value;
  }

  static Map<String, Object?> _asMap(Object? value) {
    if (value is Map<String, Object?>) return value;
    if (value is Map) return value.cast<String, Object?>();
    throw const FormatException('The API returned an invalid identifier.');
  }
}
