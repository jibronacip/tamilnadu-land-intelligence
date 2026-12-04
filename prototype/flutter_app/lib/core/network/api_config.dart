class ApiConfigurationException implements Exception {
  const ApiConfigurationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ApiConfig {
  const ApiConfig({
    required this.baseUrl,
    this.timeout = const Duration(seconds: 15),
    this.allowInsecureHttp = false,
  });

  static const fromEnvironment = ApiConfig(
    baseUrl: String.fromEnvironment('API_BASE_URL'),
    allowInsecureHttp: bool.fromEnvironment('API_ALLOW_INSECURE_HTTP'),
  );

  final String baseUrl;
  final Duration timeout;
  final bool allowInsecureHttp;

  bool get isConfigured => baseUrl.trim().isNotEmpty;

  Uri get baseUri {
    if (!isConfigured) {
      throw const ApiConfigurationException(
        'API_BASE_URL is not configured. The app remains in demo mode.',
      );
    }

    final uri = Uri.tryParse(baseUrl.trim());
    if (uri == null ||
        !uri.isAbsolute ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        !const ['http', 'https'].contains(uri.scheme)) {
      throw const ApiConfigurationException(
        'API_BASE_URL must be an absolute HTTP(S) URL without credentials, query or fragment.',
      );
    }
    if (uri.scheme != 'https' && !allowInsecureHttp) {
      throw const ApiConfigurationException(
        'API_BASE_URL must use HTTPS. Enable API_ALLOW_INSECURE_HTTP only for local development.',
      );
    }
    if (timeout <= Duration.zero) {
      throw const ApiConfigurationException(
        'The API request timeout must be greater than zero.',
      );
    }
    return uri.replace(path: uri.path.replaceFirst(RegExp(r'/+$'), ''));
  }
}
