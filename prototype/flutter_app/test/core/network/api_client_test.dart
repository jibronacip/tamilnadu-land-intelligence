import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/core/network/api_client.dart';
import 'package:tamilnadu_land_intelligence/core/network/api_config.dart';

class FakeApiTransport implements ApiTransport {
  FakeApiTransport(this.responses);

  final List<Object> responses;
  final List<({Uri uri, String method, Map<String, String> headers, String? body})>
      requests = [];
  var _index = 0;
  var closed = false;

  @override
  Future<ApiTransportResponse> send({
    required Uri uri,
    required String method,
    required Map<String, String> headers,
    String? body,
  }) async {
    requests.add((
      uri: uri,
      method: method,
      headers: headers,
      body: body,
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
}) =>
    ApiTransportResponse(
      statusCode: status,
      headers: headers,
      body: body,
    );

void main() {
  const config = ApiConfig(
    baseUrl: 'https://api.example.test/api/v1',
  );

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
        {'id': 'case-1'}
      ]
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

    expect(result, {'data': {'revision': 2}});
    expect(transport.requests.single.method, 'PATCH');
    expect(transport.requests.single.body, '{"expectedVersion":1}');
    expect(
      transport.requests.single.headers[HttpHeaders.authorizationHeader],
      'Bearer access-token',
    );
  });

  test('does not retry a POST request', () async {
    final transport = FakeApiTransport([
      response(503),
    ]);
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
