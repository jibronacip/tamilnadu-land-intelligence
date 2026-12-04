class LandCase {
  const LandCase({
    required this.id,
    required this.title,
    required this.status,
    required this.role,
    required this.createdAt,
    required this.updatedAt,
    this.goalCode,
    this.goalDescription,
    this.preferredLanguage,
  });

  final String id;
  final String title;
  final String status;
  final String role;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? goalCode;
  final String? goalDescription;
  final String? preferredLanguage;

  factory LandCase.fromJson(Map<String, Object?> json) {
    return LandCase(
      id: _requiredString(json, 'id'),
      title: _requiredString(json, 'title'),
      status: _requiredString(json, 'status'),
      role: _requiredString(json, 'role'),
      createdAt: _requiredDate(json, 'createdAt'),
      updatedAt: _requiredDate(json, 'updatedAt'),
      goalCode: json['goalCode'] as String?,
      goalDescription: json['goalDescription'] as String?,
      preferredLanguage: json['preferredLanguage'] as String?,
    );
  }

  static String _requiredString(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is! String || value.isEmpty) {
      throw FormatException('The API case response has no valid $key.');
    }
    return value;
  }

  static DateTime _requiredDate(Map<String, Object?> json, String key) {
    final value = json[key];
    final parsed = value is String ? DateTime.tryParse(value) : null;
    if (parsed == null) {
      throw FormatException('The API case response has no valid $key.');
    }
    return parsed;
  }
}
