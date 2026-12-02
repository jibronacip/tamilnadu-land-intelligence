import 'package:flutter/foundation.dart';

enum DocumentMediaType { pdf, jpeg, png, webp }

enum DocumentPageUnit { pdfPoint, imagePixel }

enum DocumentIntegrityState { pending, verified, mismatch, unreadable }

enum DocumentLifecycleState { active, pendingDelete, deleted }

enum DocumentDerivativeKind {
  pageRender,
  thumbnail,
  ocrText,
  deskewedImage,
  preview,
}

enum FieldReviewState {
  unreviewed,
  confirmed,
  corrected,
  rejected,
  needsProfessionalReview,
}

enum DocumentFieldKey {
  ownerName,
  surveyNumber,
  subdivisionNumber,
  extent,
  documentDate,
  registrationNumber,
  village,
  taluk,
  district,
  unknown,
}

/// Immutable metadata for the original file selected by the user.
///
/// [relativeStoragePath] is an app-private relative path, never a public URL.
class DocumentArtifact {
  const DocumentArtifact({
    required this.id,
    required this.caseId,
    required this.originalFileName,
    required this.mediaType,
    required this.byteLength,
    required this.sha256,
    required this.relativeStoragePath,
    required this.importedAt,
    this.integrityState = DocumentIntegrityState.pending,
    this.lifecycleState = DocumentLifecycleState.active,
  })  : assert(id != ''),
        assert(caseId != ''),
        assert(originalFileName != ''),
        assert(byteLength > 0),
        assert(sha256.length == 64),
        assert(relativeStoragePath != '');

  final String id;
  final String caseId;
  final String originalFileName;
  final DocumentMediaType mediaType;
  final int byteLength;
  final String sha256;
  final String relativeStoragePath;
  final DateTime importedAt;
  final DocumentIntegrityState integrityState;
  final DocumentLifecycleState lifecycleState;

  Map<String, Object?> toJson() => {
        'id': id,
        'caseId': caseId,
        'originalFileName': originalFileName,
        'mediaType': mediaType.name,
        'byteLength': byteLength,
        'sha256': sha256,
        'relativeStoragePath': relativeStoragePath,
        'importedAt': importedAt.toIso8601String(),
        'integrityState': integrityState.name,
        'lifecycleState': lifecycleState.name,
      };

  factory DocumentArtifact.fromJson(Map<String, dynamic> json) {
    return DocumentArtifact(
      id: json['id'] as String,
      caseId: json['caseId'] as String,
      originalFileName: json['originalFileName'] as String,
      mediaType: DocumentMediaType.values.byName(json['mediaType'] as String),
      byteLength: json['byteLength'] as int,
      sha256: json['sha256'] as String,
      relativeStoragePath: json['relativeStoragePath'] as String,
      importedAt: DateTime.parse(json['importedAt'] as String),
      integrityState: DocumentIntegrityState.values
          .byName(json['integrityState'] as String),
      lifecycleState: DocumentLifecycleState.values
          .byName(json['lifecycleState'] as String),
    );
  }
}

/// A generated representation. It never replaces the original artifact.
class DocumentDerivative {
  const DocumentDerivative({
    required this.id,
    required this.parentArtifactId,
    required this.kind,
    required this.contentSha256,
    required this.generator,
    required this.generatorVersion,
    required this.createdAt,
    this.pageNumber,
    this.coordinateFrameVersion,
  })  : assert(id != ''),
        assert(parentArtifactId != ''),
        assert(contentSha256.length == 64),
        assert(generator != ''),
        assert(generatorVersion != ''),
        assert(pageNumber == null || pageNumber > 0);

  final String id;
  final String parentArtifactId;
  final DocumentDerivativeKind kind;
  final String contentSha256;
  final String generator;
  final String generatorVersion;
  final DateTime createdAt;
  final int? pageNumber;
  final String? coordinateFrameVersion;
}

/// Page metadata. The stored dimensions describe the unrotated source page.
class DocumentPage {
  const DocumentPage({
    required this.artifactId,
    required this.pageNumber,
    required this.width,
    required this.height,
    required this.unit,
    this.intrinsicRotationDegrees = 0,
  })  : assert(artifactId != ''),
        assert(pageNumber > 0),
        assert(width > 0),
        assert(height > 0),
        assert(intrinsicRotationDegrees == 0 ||
            intrinsicRotationDegrees == 90 ||
            intrinsicRotationDegrees == 180 ||
            intrinsicRotationDegrees == 270);

  final String artifactId;
  final int pageNumber;
  final double width;
  final double height;
  final DocumentPageUnit unit;
  final int intrinsicRotationDegrees;
}

/// Source-page geometry in the unrotated, top-left-origin coordinate frame.
class NormalizedPageBounds {
  const NormalizedPageBounds({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  })  : assert(left >= 0 && left <= 1),
        assert(top >= 0 && top <= 1),
        assert(width > 0 && width <= 1),
        assert(height > 0 && height <= 1),
        assert(left + width <= 1.000001),
        assert(top + height <= 1.000001);

  final double left;
  final double top;
  final double width;
  final double height;

  /// Returns this rectangle transformed clockwise in normalized page space.
  ///
  /// Stored source coordinates remain unrotated. Use this only for rendering.
  NormalizedPageBounds rotatedClockwise(int degrees) {
    final normalized = ((degrees % 360) + 360) % 360;
    switch (normalized) {
      case 0:
        return this;
      case 90:
        return NormalizedPageBounds(
          left: 1 - top - height,
          top: left,
          width: height,
          height: width,
        );
      case 180:
        return NormalizedPageBounds(
          left: 1 - left - width,
          top: 1 - top - height,
          width: width,
          height: height,
        );
      case 270:
        return NormalizedPageBounds(
          left: top,
          top: 1 - left - width,
          width: height,
          height: width,
        );
      default:
        throw ArgumentError.value(degrees, 'degrees', 'Must be a multiple of 90.');
    }
  }
}

/// OCR/model output linked to the exact source page and region.
///
/// Raw text is never replaced by a corrected or confirmed value.
class ExtractedField {
  const ExtractedField({
    required this.id,
    required this.artifactId,
    required this.pageNumber,
    required this.fieldKey,
    required this.rawTextExact,
    required this.ocrEngine,
    required this.ocrEngineVersion,
    required this.extractedAt,
    required this.reviewState,
    this.parsedValue,
    this.normalizedSearchValue,
    this.languageCode,
    this.characterConfidence,
    this.fieldConfidence,
    this.bounds,
    this.sourceDerivativeId,
  })  : assert(id != ''),
        assert(artifactId != ''),
        assert(pageNumber > 0),
        assert(ocrEngine != ''),
        assert(ocrEngineVersion != ''),
        assert(characterConfidence == null ||
            (characterConfidence >= 0 && characterConfidence <= 1)),
        assert(fieldConfidence == null ||
            (fieldConfidence >= 0 && fieldConfidence <= 1));

  final String id;
  final String artifactId;
  final int pageNumber;
  final DocumentFieldKey fieldKey;
  final String rawTextExact;
  final String? parsedValue;
  final String? normalizedSearchValue;
  final String? languageCode;
  final String ocrEngine;
  final String ocrEngineVersion;
  final DateTime extractedAt;
  final double? characterConfidence;
  final double? fieldConfidence;
  final NormalizedPageBounds? bounds;
  final String? sourceDerivativeId;
  final FieldReviewState reviewState;
}

/// Append-only human review event for an extracted field.
class FieldReviewEvent {
  const FieldReviewEvent({
    required this.id,
    required this.fieldId,
    required this.previousState,
    required this.newState,
    required this.originalExtractedText,
    required this.reviewerId,
    required this.reviewedAt,
    this.userEnteredValue,
    this.reason,
  })  : assert(id != ''),
        assert(fieldId != ''),
        assert(reviewerId != '');

  final String id;
  final String fieldId;
  final FieldReviewState previousState;
  final FieldReviewState newState;
  final String originalExtractedText;
  final String? userEnteredValue;
  final String reviewerId;
  final DateTime reviewedAt;
  final String? reason;
}
