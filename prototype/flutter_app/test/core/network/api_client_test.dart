import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/core/network/api_client.dart';
import 'package:tamilnadu_land_intelligence/core/network/api_config.dart';

class FakeApiTransport implements ApiTransport, BinaryApiTransport {
  FakeApiTransport(this.responses);

  final List<Object> responses;
  final List<
    ({Uri uri, String method, Map<String, String> headers, String? body})
  >
  requests = [];
  final List<
    ({
      Uri uri,
      String method,
      Map<String, String> headers,
      List<int> bytes,
      int contentLength,
    })
  >
  streamRequests = [];
  var _index = 0;
  var closed = false;

  @override
  Future<ApiTransportResponse> send({
    required Uri uri,
    required String method,
    required Map<String, String> headers,
    String? body,
  }) async {
    requests.add((uri: uri, method: method, headers: headers, body: body));
    final result = responses[_index++];
    if (result is Exception) throw result;
    return result as ApiTransportResponse;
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
    streamRequests.add((
      uri: uri,
      method: method,
      headers: headers,
      bytes: bytes,
      contentLength: contentLength,
    ));
    final result = responses[_index++];
    if (result is Exception) throw result;
    return result as ApiTransportResponse;
  }

  @override
  void close() => closed = true;
}

ApiTransportResponse response(
  int status, {
  String body = '',
  Map<String, String> headers = const {},
}) => ApiTransportResponse(statusCode: status, headers: headers, body: body);

void main() {
  const config = ApiConfig(baseUrl: 'https://api.example.test/api/v1');

  test('requires an absolute HTTPS API URL by default', () {
    expect(
      () => const ApiConfig(baseUrl: 'http://api.example.test').baseUri,
      throwsA(isA<ApiConfigurationException>()),
    );
    expect(
      () => const ApiConfig(baseUrl: '/api/v1').baseUri,
      throwsA(isA<ApiConfigurationException>()),
    );
  });

  test('sends bearer token and decodes a successful JSON response', () async {
    final transport = FakeApiTransport([
      response(200, body: '{"data":[{"id":"case-1"}]}'),
    ]);
    final client = ApiClient(
      config: config,
      readAccessToken: () async => 'access-token',
      transport: transport,
      wait: (_) async {},
    );

    final result = await client.getJson('cases');

    expect(result, {
      'data': [
        {'id': 'case-1'},
      ],
    });
    expect(transport.requests.single.method, 'GET');
    expect(
      transport.requests.single.uri.toString(),
      'https://api.example.test/api/v1/cases',
    );
    expect(
      transport.requests.single.headers[HttpHeaders.authorizationHeader],
      'Bearer access-token',
    );
  });

  test('public GET does not require or send an access token', () async {
    final transport = FakeApiTransport([response(200, body: '{"data":[]}')]);
    var tokenReads = 0;
    final client = ApiClient(
      config: config,
      readAccessToken: () async {
        tokenReads++;
        return null;
      },
      transport: transport,
      wait: (_) async {},
    );

    await client.getPublicJson('sources');

    expect(tokenReads, 0);
    expect(transport.requests.single.headers, {
      HttpHeaders.acceptHeader: 'application/json',
    });
  });

  test('fails closed when no access token is available', () async {
    final transport = FakeApiTransport([]);
    final client = ApiClient(
      config: config,
      readAccessToken: () async => null,
      transport: transport,
    );

    await expectLater(
      client.getJson('cases'),
      throwsA(isA<ApiAuthenticationException>()),
    );
    expect(transport.requests, isEmpty);
  });

  test('maps backend error envelopes to typed API exceptions', () async {
    final transport = FakeApiTransport([
      response(
        403,
        body: '{"error":{"code":"FORBIDDEN","message":"Read only"}}',
        headers: const {'x-request-id': 'request-123'},
      ),
    ]);
    final client = ApiClient(
      config: config,
      readAccessToken: () async => 'access-token',
      transport: transport,
    );

    await expectLater(
      client.getJson('cases'),
      throwsA(
        isA<ApiException>()
            .having((error) => error.statusCode, 'statusCode', 403)
            .having((error) => error.code, 'code', 'FORBIDDEN')
            .having((error) => error.requestId, 'requestId', 'request-123'),
      ),
    );
  });

  test('retries a transient GET once', () async {
    final transport = FakeApiTransport([
      response(503),
      response(200, body: '{"data":[]}'),
    ]);
    final client = ApiClient(
      config: config,
      readAccessToken: () async => 'access-token',
      transport: transport,
      wait: (_) async {},
    );

    await client.getJson('cases');

    expect(transport.requests, hasLength(2));
  });

  test('sends a PATCH request with its JSON body and bearer token', () async {
    final transport = FakeApiTransport([
      response(200, body: '{"data":{"revision":2}}'),
    ]);
    final client = ApiClient(
      config: config,
      readAccessToken: () async => 'access-token',
      transport: transport,
    );

    final result = await client.patchJson(
      'cases/case-1/natham-investigation/investigation-1',
      body: {'expectedVersion': 1},
    );

    expect(result, {
      'data': {'revision': 2},
    });
    expect(transport.requests.single.method, 'PATCH');
    expect(transport.requests.single.body, '{"expectedVersion":1}');
    expect(
      transport.requests.single.headers[HttpHeaders.authorizationHeader],
      'Bearer access-token',
    );
  });

  test('sends idempotency headers on a JSON POST', () async {
    final transport = FakeApiTransport([
      response(201, body: '{"data":{"uploadId":"upload-1"}}'),
    ]);
    final client = ApiClient(
      config: config,
      readAccessToken: () async => 'access-token',
      transport: transport,
    );

    final result = await client.postJsonIdempotent(
      'cases/case-1/documents',
      body: {'originalFilename': 'patta.pdf'},
      idempotencyKey: '0123456789abcdef',
    );

    expect(result, {
      'data': {'uploadId': 'upload-1'},
    });
    expect(
      transport.requests.single.headers['Idempotency-Key'],
      '0123456789abcdef',
    );
  });

  test('retries an idempotent reservation with the same key', () async {
    final transport = FakeApiTransport([
      response(503),
      response(201, body: '{"data":{"uploadId":"upload-1"}}'),
    ]);
    final client = ApiClient(
      config: config,
      readAccessToken: () async => 'access-token',
      transport: transport,
      wait: (_) async {},
    );

    await client.postJsonIdempotent(
      'cases/case-1/documents',
      body: {'originalFilename': 'patta.pdf'},
      idempotencyKey: '0123456789abcdef',
    );

    expect(transport.requests, hasLength(2));
    expect(
      transport.requests[0].headers['Idempotency-Key'],
      transport.requests[1].headers['Idempotency-Key'],
    );
  });

  test(
    'streams binary upload bytes with bearer auth and content length',
    () async {
      final transport = FakeApiTransport([
        response(202, body: '{"data":{"status":"quarantined"}}'),
      ]);
      final client = ApiClient(
        config: config,
        readAccessToken: () async => 'access-token',
        transport: transport,
      );

      final result = await client.putStream(
        'cases/case-1/documents/upload-1/content',
        body: Stream<List<int>>.fromIterable([
          [37, 80, 68, 70],
          [45, 49, 46, 55],
        ]),
        contentLength: 8,
        contentType: 'application/octet-stream',
      );

      expect(result, {
        'data': {'status': 'quarantined'},
      });
      expect(transport.streamRequests.single.method, 'PUT');
      expect(transport.streamRequests.single.bytes, [
        37,
        80,
        68,
        70,
        45,
        49,
        46,
        55,
      ]);
      expect(transport.streamRequests.single.contentLength, 8);
      expect(
        transport.streamRequests.single.headers[HttpHeaders
            .authorizationHeader],
        'Bearer access-token',
      );
      expect(
        transport.streamRequests.single.headers[HttpHeaders.contentTypeHeader],
        'application/octet-stream',
      );
    },
  );

  test('does not start a binary upload without an access token', () async {
    final transport = FakeApiTransport([]);
    final client = ApiClient(
      config: config,
      readAccessToken: () async => null,
      transport: transport,
    );

    await expectLater(
      client.putStream(
        'cases/case-1/documents/upload-1/content',
        body: Stream<List<int>>.value([1]),
        contentLength: 1,
        contentType: 'application/octet-stream',
      ),
      throwsA(isA<ApiAuthenticationException>()),
    );
    expect(transport.streamRequests, isEmpty);
  });

  test('does not retry a POST request', () async {
    final transport = FakeApiTransport([response(503)]);
    final client = ApiClient(
      config: config,
      readAccessToken: () async => 'access-token',
      transport: transport,
      wait: (_) async {},
    );

    await expectLater(
      client.postJson('cases', body: {'title': 'Test case'}),
      throwsA(isA<ApiException>()),
    );
    expect(transport.requests, hasLength(1));
  });
}
