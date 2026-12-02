import 'dart:convert';

class RenderedPageDerivative {
  const RenderedPageDerivative({
    required this.id,
    required this.artifactId,
    required this.pageNumber,
    required this.widthPixels,
    required this.heightPixels,
    required this.sourceWidth,
    required this.sourceHeight,
    required this.sourceUnit,
    required this.sourceRotationDegrees,
    required this.coordinateFrameVersion,
    required this.sha256,
    required this.byteLength,
    required this.relativeStoragePath,
    required this.createdAt,
  })  : assert(id != ''),
        assert(artifactId != ''),
        assert(pageNumber > 0),
        assert(widthPixels > 0),
        assert(heightPixels > 0),
        assert(sourceWidth > 0),
        assert(sourceHeight > 0),
        assert(sha256.length == 64),
        assert(byteLength > 0);

  final String id;
  final String artifactId;
  final int pageNumber;
  final int widthPixels;
  final int heightPixels;
  final double sourceWidth;
  final double sourceHeight;
  final String sourceUnit;
  final int sourceRotationDegrees;
  final String coordinateFrameVersion;
  final String sha256;
  final int byteLength;
  final String relativeStoragePath;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
        'id': id,
        'artifactId': artifactId,
        'pageNumber': pageNumber,
        'widthPixels': widthPixels,
        'heightPixels': heightPixels,
        'sourceWidth': sourceWidth,
        'sourceHeight': sourceHeight,
        'sourceUnit': sourceUnit,
        'sourceRotationDegrees': sourceRotationDegrees,
        'coordinateFrameVersion': coordinateFrameVersion,
        'sha256': sha256,
        'byteLength': byteLength,
        'relativeStoragePath': relativeStoragePath,
        'createdAt': createdAt.toIso8601String(),
      };

  factory RenderedPageDerivative.fromJson(Map<String, dynamic> json) =>
      RenderedPageDerivative(
        id: json['id'] as String,
        artifactId: json['artifactId'] as String,
        pageNumber: json['pageNumber'] as int,
        widthPixels: json['widthPixels'] as int,
        heightPixels: json['heightPixels'] as int,
        sourceWidth: (json['sourceWidth'] as num).toDouble(),
        sourceHeight: (json['sourceHeight'] as num).toDouble(),
        sourceUnit: json['sourceUnit'] as String,
        sourceRotationDegrees: json['sourceRotationDegrees'] as int,
        coordinateFrameVersion: json['coordinateFrameVersion'] as String,
        sha256: json['sha256'] as String,
        byteLength: json['byteLength'] as int,
        relativeStoragePath: json['relativeStoragePath'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  String encode() => jsonEncode(toJson());
}
