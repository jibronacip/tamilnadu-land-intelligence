import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class CognitoAuthConfig {
  const CognitoAuthConfig({
    required this.issuer,
    required this.clientId,
    required this.redirectUri,
    required this.apiAudience,
  });

  static const fromEnvironment = CognitoAuthConfig(
    issuer: String.fromEnvironment('COGNITO_ISSUER'),
    clientId: String.fromEnvironment('COGNITO_CLIENT_ID'),
    redirectUri: String.fromEnvironment('COGNITO_REDIRECT_URI'),
    apiAudience: String.fromEnvironment('COGNITO_API_AUDIENCE'),
  );

  final String issuer;
  final String clientId;
  final String redirectUri;
  final String apiAudience;

  bool get isConfigured =>
      issuer.isNotEmpty &&
      clientId.isNotEmpty &&
      redirectUri.isNotEmpty &&
      apiAudience.isNotEmpty;
}

class CognitoAuthService {
  CognitoAuthService({
    this._config = CognitoAuthConfig.fromEnvironment,
    FlutterAppAuth? appAuth,
    FlutterSecureStorage? secureStorage,
  })  : _appAuth = appAuth ?? const FlutterAppAuth(),
        _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const _accessTokenKey = 'auth.access_token';
  static const _refreshTokenKey = 'auth.refresh_token';
  static const _expiryKey = 'auth.access_token_expiry';

  final CognitoAuthConfig _config;
  final FlutterAppAuth _appAuth;
  final FlutterSecureStorage _secureStorage;
  Future<String?>? _refreshInFlight;

  bool get isConfigured => _config.isConfigured;

  Future<void> signIn() async {
    _requireConfiguration();
    // Send resource only to /oauth2/authorize. Cognito resource binding is
    // defined on the authorization endpoint, not the authorization-code
    // exchange request. AppAuth's combined helper forwards additional
    // parameters to both endpoints, so keep the PKCE exchange explicit.
    final authorization = await _appAuth.authorize(
      AuthorizationRequest(
        _config.clientId,
        _config.redirectUri,
        issuer: _config.issuer,
        scopes: const ['openid'],
        additionalParameters: {'resource': _config.apiAudience},
      ),
    );
    final authorizationCode = authorization.authorizationCode;
    final codeVerifier = authorization.codeVerifier;
    if (authorizationCode == null ||
        authorizationCode.isEmpty ||
        codeVerifier == null ||
        codeVerifier.isEmpty) {
      throw StateError('The identity provider returned an incomplete authorization response.');
    }

    final response = await _appAuth.token(
      TokenRequest(
        _config.clientId,
        _config.redirectUri,
        issuer: _config.issuer,
        authorizationCode: authorizationCode,
        codeVerifier: codeVerifier,
        nonce: authorization.nonce,
        scopes: const ['openid'],
      ),
    );

    final accessToken = response.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      throw StateError('The identity provider returned no access token.');
    }

    await _secureStorage.write(key: _accessTokenKey, value: accessToken);
    await _writeOptional(_refreshTokenKey, response.refreshToken);
    await _writeOptional(
      _expiryKey,
      response.accessTokenExpirationDateTime?.toUtc().toIso8601String(),
    );
  }

  Future<String?> readAccessToken() async {
    final accessToken = await _secureStorage.read(key: _accessTokenKey);
    if (accessToken == null || accessToken.isEmpty) {
      return null;
    }
    final expiryValue = await _secureStorage.read(key: _expiryKey);
    final expiry = expiryValue == null ? null : DateTime.tryParse(expiryValue);
    // Fail closed if the expiry metadata is missing or malformed. A token
    // without a trustworthy expiry must be refreshed, never treated as live.
    if (expiry == null ||
        !DateTime.now().toUtc().isBefore(
          expiry.subtract(const Duration(seconds: 30)),
        )) {
      return refreshAccessToken();
    }
    return accessToken;
  }

  Future<String?> refreshAccessToken() {
    final pending = _refreshInFlight;
    if (pending != null) {
      return pending;
    }
    final refresh = _refreshAccessToken();
    _refreshInFlight = refresh;
    return refresh.whenComplete(() {
      _refreshInFlight = null;
    });
  }

  Future<String?> _refreshAccessToken() async {
    _requireConfiguration();
    final refreshToken =
        await _secureStorage.read(key: _refreshTokenKey);
    if (refreshToken == null || refreshToken.isEmpty) {
      return null;
    }

    final response = await _appAuth.token(
      TokenRequest(
        _config.clientId,
        _config.redirectUri,
        issuer: _config.issuer,
        refreshToken: refreshToken,
        scopes: const ['openid'],
      ),
    );

    final accessToken = response.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      throw StateError('The identity provider returned no refreshed access token.');
    }

    await _secureStorage.write(key: _accessTokenKey, value: accessToken);
    await _writeOptional(
      _refreshTokenKey,
      response.refreshToken ?? refreshToken,
    );
    await _writeOptional(
      _expiryKey,
      response.accessTokenExpirationDateTime?.toUtc().toIso8601String(),
    );
    return accessToken;
  }

  Future<void> clearLocalSession() async {
    await _secureStorage.delete(key: _accessTokenKey);
    await _secureStorage.delete(key: _refreshTokenKey);
    await _secureStorage.delete(key: _expiryKey);
  }

  void _requireConfiguration() {
    if (!_config.isConfigured) {
      throw StateError(
        'Cognito is not configured. Supply the public app client, issuer, '
        'redirect URI and API audience at build time.',
      );
    }
  }

  Future<void> _writeOptional(String key, String? value) async {
    if (value == null || value.isEmpty) {
      await _secureStorage.delete(key: key);
    } else {
      await _secureStorage.write(key: key, value: value);
    }
  }
}