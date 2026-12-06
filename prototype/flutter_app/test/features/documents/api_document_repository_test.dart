import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/core/network/api_client.dart';
import 'package:tamilnadu_land_intelligence/core/network/api_config.dart';
import 'package:tamilnadu_land_intelligence/features/documents/data/api_document_repository.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/document_import_repository.dart';

class _Transport implements ApiTransport, BinaryApiTransport {
  _Transport(this.responses);

  final List<ApiTransportResponse> responses;
  final requests =
      <({Uri uri, String method, Map<String, String> headers, String? body})>[];
  final streamed =
      <
        ({
          Uri uri,
          String method,
          Map<String, String> headers,
          List<int> bytes,
          int contentLength,
        })
      >[];

  @override
  Future<ApiTransportResponse> send({
    required Uri uri,
    required String method,
    required Map<String, String> headers,
    String? body,
  }) async {
    requests.add((uri: uri, method: method, headers: headers, body: body));
    return responses.removeAt(0);
  }

  @override
  Future<ApiTransportResponse> sendStream({
    required Uri uri,
    required String method,
    required Map<String, String> headers,
    required Stream<List<int>> body,
    required int contentLength,
  }) async {
    final bytes = <int>[];
    await for (final chunk in body) {
      bytes.addAll(chunk);
    }
    streamed.add((
      uri: uri,
      method: method,
      headers: headers,
      bytes: bytes,
      contentLength: contentLength,
    ));
    return responses.removeAt(0);
  }

  @override
  void close() {}
}

class _Source implements DocumentImportSource {
  _Source(this.name, this.bytes, {this._reportedLength});
  @override
  final String name;
  final List<int> bytes;
  final int? _reportedLength;
  @override
  Future<int> length() async => _reportedLength ?? bytes.length;
  @override
  Stream<List<int>> openRead() async* {
    yield bytes;
  }
}

ApiTransportResponse _response(int status, Object body) => ApiTransportResponse(
  statusCode: status,
  headers: const {'content-type': 'application/json'},
  body: jsonEncode(body),
);

ApiClient _client(_Transport transport) => ApiClient(
  config: const ApiConfig(baseUrl: 'https://api.example.test/api/v1'),
  readAccessToken: () async => 'test-access-token',
  transport: transport,
  wait: (_) async {},
);

Map<String, Object?> _documentJson() => {
  'id': 'document-1',
  'documentVersionId': 'version-1',
  'versionNumber': 1,
  'originalFilename': 'patta.pdf',
  'mediaType': 'application/pdf',
  'byteSize': 128,
  'sha256': 'a' * 64,
  'malwareScanStatus': 'clean',
  'lifecycleStatus': 'available',
  'ocrProcessingStatus': 'succeeded',
  'uploadedAt': '2026-12-06T10:00:00Z',
};

void main() {
  test(
    'parses case documents and derives availability from scan and lifecycle state',
    () async {
      final transport = _Transport([
        _response(200, {
          'data': [_documentJson()],
        }),
      ]);
      final documents = await ApiDocumentRepository(
        _client(transport),
      ).getDocuments('case/one');
      expect(documents, hasLength(1));
      expect(documents.single.isAvailable, isTrue);
      expect(documents.single.ocrProcessingStatus, 'succeeded');
      expect(
        transport.requests.single.uri.path,
        '/api/v1/cases/case%2Fone/documents',
      );
    },
  );

  test('rejects a malformed document-list envelope', () async {
    final repository = ApiDocumentRepository(
      _client(
        _Transport([
          _response(200, {'data': {}}),
        ]),
      ),
    );
    await expectLater(repository.getDocuments('case-1'), throwsFormatException);
  });

  test('reserves and streams a PDF with its exact byte length', () async {
    final transport = _Transport([
      _response(201, {
        'data': {'uploadId': 'upload-1', 'status': 'reserved'},
      }),
      _response(201, {
        'data': {
          'documentId': 'document-1',
          'documentVersionId': 'version-1',
          'status': 'quarantined',
          'malwareScanStatus': 'pending',
        },
      }),
    ]);
    final result = await ApiDocumentRepository(_client(transport))
        .uploadDocument(
          caseId: 'case-1',
          source: _Source('patta.pdf', [37, 80, 68, 70]),
        );
    expect(result.documentVersionId, 'version-1');
    expect(result.malwareScanStatus, 'pending');
    expect(transport.requests, hasLength(1));
    expect(transport.requests.single.method, 'POST');
    expect(transport.requests.single.headers['Idempotency-Key']?.length, 32);
    expect(transport.streamed.single.method, 'PUT');
    expect(transport.streamed.single.bytes, [37, 80, 68, 70]);
    expect(transport.streamed.single.contentLength, 4);
  });

  test(
    'returns an already received idempotent reservation without uploading twice',
    () async {
      final transport = _Transport([
        _response(200, {
          'data': {
            'uploadId': 'upload-1',
            'status': 'received',
            'documentId': 'document-1',
            'documentVersionId': 'version-1',
          },
        }),
      ]);
      final result = await ApiDocumentRepository(_client(transport))
          .uploadDocument(
            caseId: 'case-1',
            source: _Source('patta.pdf', [1, 2, 3]),
          );
      expect(result.documentId, 'document-1');
      expect(result.status, 'quarantined');
      expect(transport.streamed, isEmpty);
    },
  );

  test('rejects unsupported file types before making an API request', () async {
    final transport = _Transport([]);
    final repository = ApiDocumentRepository(_client(transport));
    await expectLater(
      repository.uploadDocument(
        caseId: 'case-1',
        source: _Source('record.docx', [1]),
      ),
      throwsA(
        isA<DocumentImportFailure>().having(
          (e) => e.code,
          'code',
          'unsupported_or_invalid_file',
        ),
      ),
    );
    expect(transport.requests, isEmpty);
  });

  test('rejects empty files before reserving an upload', () async {
    final transport = _Transport([]);
    await expectLater(
      ApiDocumentRepository(
        _client(transport),
      ).uploadDocument(caseId: 'case-1', source: _Source('record.pdf', [])),
      throwsA(
        isA<DocumentImportFailure>().having(
          (e) => e.code,
          'code',
          'empty_file',
        ),
      ),
    );
    expect(transport.requests, isEmpty);
  });

  test('rejects files above the 50 MiB upload limit', () async {
    final transport = _Transport([]);
    await expectLater(
      ApiDocumentRepository(_client(transport)).uploadDocument(
        caseId: 'case-1',
        source: _Source('record.pdf', [
          1,
        ], reportedLength: maxDocumentUploadBytes + 1),
      ),
      throwsA(
        isA<DocumentImportFailure>().having(
          (e) => e.code,
          'code',
          'file_too_large',
        ),
      ),
    );
    expect(transport.requests, isEmpty);
  });

  test('rejects an empty case identifier', () async {
    final repository = ApiDocumentRepository(_client(_Transport([])));
    await expectLater(repository.getDocuments('  '), throwsArgumentError);
  });
}
