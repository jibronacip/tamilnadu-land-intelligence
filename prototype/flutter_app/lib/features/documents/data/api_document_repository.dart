import 'dart:math';

import '../../../core/network/api_client.dart';
import '../domain/document_import_repository.dart';

const maxDocumentUploadBytes = 50 * 1024 * 1024;

class CaseDocument {
  const CaseDocument({
    required this.id,
    required this.documentVersionId,
    required this.versionNumber,
    required this.originalFilename,
    required this.mediaType,
    required this.byteSize,
    required this.sha256,
    required this.malwareScanStatus,
    required this.lifecycleStatus,
    this.ocrProcessingStatus = 'pending',
    required this.uploadedAt,
  });

  final String id;
  final String documentVersionId;
  final int versionNumber;
  final String originalFilename;
  final String mediaType;
  final int byteSize;
  final String sha256;
  final String malwareScanStatus;
  final String lifecycleStatus;
  final String ocrProcessingStatus;
  final DateTime uploadedAt;

  bool get isAvailable =>
      malwareScanStatus == 'clean' && lifecycleStatus == 'available';

  factory CaseDocument.fromJson(Map<String, Object?> json) {
    return CaseDocument(
      id: _requiredString(json, 'id'),
      documentVersionId: _requiredString(json, 'documentVersionId'),
      versionNumber: _requiredInt(json, 'versionNumber'),
      originalFilename: _requiredString(json, 'originalFilename'),
      mediaType: _requiredString(json, 'mediaType'),
      byteSize: _requiredInt(json, 'byteSize'),
      sha256: _requiredString(json, 'sha256'),
      malwareScanStatus: _requiredString(json, 'malwareScanStatus'),
      lifecycleStatus: _requiredString(json, 'lifecycleStatus'),
      ocrProcessingStatus: json['ocrProcessingStatus'] is String
          ? json['ocrProcessingStatus']! as String
          : 'pending',
      uploadedAt: _requiredDate(json, 'uploadedAt'),
    );
  }
}

class DocumentUploadResult {
  const DocumentUploadResult({
    required this.documentId,
    required this.documentVersionId,
    required this.status,
    required this.malwareScanStatus,
  });

  final String documentId;
  final String documentVersionId;
  final String status;
  final String malwareScanStatus;

  factory DocumentUploadResult.fromJson(Map<String, Object?> json) {
    return DocumentUploadResult(
      documentId: _requiredString(json, 'documentId'),
      documentVersionId: _requiredString(json, 'documentVersionId'),
      status: _requiredString(json, 'status'),
      malwareScanStatus: _requiredString(json, 'malwareScanStatus'),
    );
  }
}

abstract interface class DocumentRepository {
  Future<List<CaseDocument>> getDocuments(String caseId);

  Future<DocumentUploadResult> uploadDocument({
    required String caseId,
    required DocumentImportSource source,
  });
}

class ApiDocumentRepository implements DocumentRepository {
  const ApiDocumentRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<CaseDocument>> getDocuments(String caseId) async {
    _validateCaseId(caseId);
    final envelope = _asMap(
      await _api.getJson('cases/${Uri.encodeComponent(caseId)}/documents'),
    );
    final rows = envelope['data'];
    if (rows is! List) {
      throw const FormatException('The document list response is invalid.');
    }
    return rows
        .map((row) => CaseDocument.fromJson(_asMap(row)))
        .toList(growable: false);
  }

  @override
  Future<DocumentUploadResult> uploadDocument({
    required String caseId,
    required DocumentImportSource source,
  }) async {
    _validateCaseId(caseId);
    final filename = source.name.trim();
    final mediaType = _mediaTypeFor(filename);
    if (filename.isEmpty || mediaType == null) {
      throw const DocumentImportFailure('unsupported_or_invalid_file');
    }
    final byteSize = await source.length();
    if (byteSize <= 0) {
      throw const DocumentImportFailure('empty_file');
    }
    if (byteSize > maxDocumentUploadBytes) {
      throw const DocumentImportFailure('file_too_large');
    }

    final idempotencyKey = _newIdempotencyKey();
    final path = 'cases/${Uri.encodeComponent(caseId)}/documents';
    final reservationEnvelope = _asMap(
      await _api.postJsonIdempotent(
        path,
        body: {
          'originalFilename': filename,
          'declaredMediaType': mediaType,
          'expectedByteSize': byteSize,
        },
        idempotencyKey: idempotencyKey,
      ),
    );
    final reservation = _asMap(reservationEnvelope['data']);
    final uploadId = _requiredString(reservation, 'uploadId');
    final status = _requiredString(reservation, 'status');
    if (status == 'received') {
      final documentId = _requiredString(reservation, 'documentId');
      final versionId = _requiredString(reservation, 'documentVersionId');
      return DocumentUploadResult(
        documentId: documentId,
        documentVersionId: versionId,
        status: 'quarantined',
        malwareScanStatus: 'pending',
      );
    }
    if (status != 'reserved') {
      throw const FormatException('The upload reservation is unavailable.');
    }

    final responseEnvelope = _asMap(
      await _api.putStream(
        '$path/${Uri.encodeComponent(uploadId)}/content',
        body: source.openRead(),
        contentLength: byteSize,
        contentType: 'application/octet-stream',
      ),
    );
    return DocumentUploadResult.fromJson(_asMap(responseEnvelope['data']));
  }

  static String? _mediaTypeFor(String filename) {
    final extension = filename.contains('.')
        ? filename.substring(filename.lastIndexOf('.') + 1).toLowerCase()
        : '';
    return switch (extension) {
      'pdf' => 'application/pdf',
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      _ => null,
    };
  }

  static String _newIdempotencyKey() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    return bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
  }

  static void _validateCaseId(String caseId) {
    if (caseId.trim().isEmpty) {
      throw ArgumentError.value(caseId, 'caseId');
    }
  }
}

Map<String, Object?> _asMap(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) return value.cast<String, Object?>();
  throw const FormatException('The API returned an invalid document object.');
}

String _requiredString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String || value.isEmpty) {
    throw FormatException('The document response has no valid $key.');
  }
  return value;
}

int _requiredInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is int) return value;
  if (value is String) {
    final parsed = int.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw FormatException('The document response has no valid $key.');
}

DateTime _requiredDate(Map<String, Object?> json, String key) {
  final value = json[key];
  final parsed = value is String ? DateTime.tryParse(value) : null;
  if (parsed == null) {
    throw FormatException('The document response has no valid $key.');
  }
  return parsed;
}
