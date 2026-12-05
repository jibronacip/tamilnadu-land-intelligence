import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'api_config.dart';
import 'json_api.dart';

abstract interface class ApiTransport {
  Future<ApiTransportResponse> send({
    required Uri uri,
    required String method,
    required Map<String, String> headers,
    String? body,
  });

  void close();
}

class ApiTransportResponse {
  const ApiTransportResponse({
    required this.statusCode,
    required this.headers,
    required this.body,
  });

  final int statusCode;
  final Map<String, String> headers;
  final String body;
}

class IoApiTransport implements ApiTransport {
  IoApiTransport() : _client = HttpClient();

  final HttpClient _client;

  @override
  Future<ApiTransportResponse> send({
    required Uri uri,
    required String method,
    required Map<String, String> headers,
    String? body,
  }) async {
    final request = await _client.openUrl(method, uri);
    headers.forEach((name, value) => request.headers.set(name, value));
    if (body != null) request.write(body);
    final response = await request.close();
    final responseBody = await response.transform(utf8.decoder).join();
    final responseHeaders = <String, String>{};
    response.headers.forEach((name, values) {
      responseHeaders[name.toLowerCase()] = values.join(',');
    });
    return ApiTransportResponse(
      statusCode: response.statusCode,
      headers: responseHeaders,
      body: responseBody,
    );
  }

  @override
  void close() => _client.close(force: true);
}

class ApiException implements Exception {
  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.requestId,
    this.details,
  });

  final int statusCode;
  final String code;
  final String message;
  final String? requestId;
  final Object? details;

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}

class ApiAuthenticationException implements Exception {
  const ApiAuthenticationException();

  @override
  String toString() => 'A valid sign-in session is required for this request.';
}

class ApiNetworkException implements Exception {
  const ApiNetworkException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ApiClient implements JsonApi {
  ApiClient({
    this._config = ApiConfig.fromEnvironment,
    required this._readAccessToken,
    ApiTransport? transport,
    Future<void> Function(Duration)? wait,
  })  : _transport = transport ?? IoApiTransport(),
        _wait = wait ?? Future<void>.delayed;

  final ApiConfig _config;
  final Future<String?> Function() _readAccessToken;
  final ApiTransport _transport;
  final Future<void> Function(Duration) _wait;

  @override
  Future<Object?> getJson(String path) => _request(
        method: 'GET',
        path: path,
        retryTransientGet: true,
      );

  @override
  Future<Object?> postJson(String path, {required Object body}) => _request(
        method: 'POST',
        path: path,
        body: body,
      );

  @override
  Future<Object?> patchJson(String path, {required Object body}) => _request(
        method: 'PATCH',
        path: path,
        body: body,
      );

  @override
  Future<Object?> deleteJson(String path) => _request(
        method: 'DELETE',
        path: path,
      );

  Future<Object?> _request({
    required String method,
    required String path,
    Object? body,
    bool retryTransientGet = false,
  }) async {
    final baseUri = _config.baseUri;
    final relativePath = path.replaceFirst(RegExp(r'^/+'), '');
    if (relativePath.isEmpty || relativePath.contains('..')) {
      throw const ApiConfigurationException('The API path is invalid.');
    }
    final uri = baseUri.replace(
      path: '${baseUri.path}/$relativePath',
    );
    final accessToken = await _readAccessToken();
    if (accessToken == null || accessToken.isEmpty) {
      throw const ApiAuthenticationException();
    }

    final headers = <String, String>{
      HttpHeaders.acceptHeader: 'application/json',
      HttpHeaders.authorizationHeader: 'Bearer $accessToken',
    };
    String? encodedBody;
    if (body != null) {
      headers[HttpHeaders.contentTypeHeader] = 'application/json';
      encodedBody = jsonEncode(body);
    }

    final attempts = retryTransientGet ? 2 : 1;
    for (var attempt = 0; attempt < attempts; attempt++) {
      try {
        final response = await _transport
            .send(
              uri: uri,
              method: method,
              headers: headers,
              body: encodedBody,
            )
            .timeout(_config.timeout);

        if (retryTransientGet &&
            attempt == 0 &&
            const [502, 503, 504].contains(response.statusCode)) {
          await _wait(const Duration(milliseconds: 200));
          continue;
        }
        return _decodeResponse(response);
      } on TimeoutException {
        if (retryTransientGet && attempt == 0) {
          await _wait(const Duration(milliseconds: 200));
          continue;
        }
        throw const ApiNetworkException('The API request timed out.');
      } on SocketException {
        if (retryTransientGet && attempt == 0) {
          await _wait(const Duration(milliseconds: 200));
          continue;
        }
        throw const ApiNetworkException('The API could not be reached.');
      } on HttpException {
        if (retryTransientGet && attempt == 0) {
          await _wait(const Duration(milliseconds: 200));
          continue;
        }
        throw const ApiNetworkException('The API connection failed.');
      }
    }
    throw const ApiNetworkException('The API request failed after retry.');
  }

  Object? _decodeResponse(ApiTransportResponse response) {
    Object? decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          throw const ApiNetworkException(
            'The API returned an invalid response.',
          );
        }
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final envelope = decoded is Map<String, dynamic>
          ? decoded['error']
          : null;
      final error = envelope is Map<String, dynamic> ? envelope : const {};
      throw ApiException(
        statusCode: response.statusCode,
        code: error['code'] is String ? error['code'] as String : 'HTTP_ERROR',
        message: error['message'] is String
            ? error['message'] as String
            : 'The API request failed.',
        requestId: response.headers['x-request-id'],
        details: error['details'],
      );
    }
    return decoded;
  }

  void close() => _transport.close();
}
