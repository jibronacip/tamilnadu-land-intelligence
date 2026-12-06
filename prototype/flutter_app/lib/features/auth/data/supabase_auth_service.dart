import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseAuthConfig {
  const SupabaseAuthConfig({
    required this.url,
    required this.publishableKey,
    this.authRedirectUrl = defaultAuthRedirectUrl,
  });

  static const defaultAuthRedirectUrl =
      'com.jibronacip.tamilnadulandintelligence://auth-callback';

  static const fromEnvironment = SupabaseAuthConfig(
    url: String.fromEnvironment('SUPABASE_URL'),
    publishableKey: String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
    authRedirectUrl: String.fromEnvironment(
      'AUTH_REDIRECT_URL',
      defaultValue: defaultAuthRedirectUrl,
    ),
  );

  final String url;
  final String publishableKey;
  final String authRedirectUrl;

  bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;
}

class SecureSupabaseSessionStorage extends LocalStorage {
  SecureSupabaseSessionStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'supabase.auth.session';
  final FlutterSecureStorage _storage;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() async => (await accessToken()) != null;

  @override
  Future<String?> accessToken() => _storage.read(key: _key);

  @override
  Future<void> removePersistedSession() => _storage.delete(key: _key);

  @override
  Future<void> persistSession(String persistSessionString) =>
      _storage.write(key: _key, value: persistSessionString);
}

class SecureSupabasePkceStorage extends GotrueAsyncStorage {
  SecureSupabasePkceStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _prefix = 'supabase.auth.pkce.';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> getItem({required String key}) =>
      _storage.read(key: '$_prefix$key');

  @override
  Future<void> setItem({required String key, required String value}) =>
      _storage.write(key: '$_prefix$key', value: value);

  @override
  Future<void> removeItem({required String key}) =>
      _storage.delete(key: '$_prefix$key');
}

class SupabaseAuthEvent {
  const SupabaseAuthEvent({
    required this.isSignedIn,
    required this.isPasswordRecovery,
  });

  final bool isSignedIn;
  final bool isPasswordRecovery;
}

class SupabaseAuthService {
  SupabaseAuthService({this.config = SupabaseAuthConfig.fromEnvironment});

  final SupabaseAuthConfig config;

  bool get isConfigured => config.isConfigured;

  static Future<void> initializeIfConfigured() async {
    const config = SupabaseAuthConfig.fromEnvironment;
    if (!config.isConfigured) return;

    await Supabase.initialize(
      url: config.url,
      publishableKey: config.publishableKey,
      authOptions: FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
        localStorage: SecureSupabaseSessionStorage(),
        pkceAsyncStorage: SecureSupabasePkceStorage(),
      ),
      debug: false,
    );
  }

  Session? get currentSession =>
      isConfigured ? Supabase.instance.client.auth.currentSession : null;

  bool get hasSession => currentSession != null;

  String? get currentUserEmail =>
      isConfigured ? Supabase.instance.client.auth.currentUser?.email : null;

  Map<String, dynamic> get currentUserMetadata => isConfigured
      ? Map<String, dynamic>.from(
          Supabase.instance.client.auth.currentUser?.userMetadata ?? const {},
        )
      : <String, dynamic>{};

  Future<void> updateProfileMetadata(Map<String, dynamic> metadata) async {
    _requireConfiguration();
    await Supabase.instance.client.auth.updateUser(
      UserAttributes(data: metadata),
    );
  }

  Stream<SupabaseAuthEvent> get authStateChanges => isConfigured
      ? Supabase.instance.client.auth.onAuthStateChange.map(
          (event) => SupabaseAuthEvent(
            isSignedIn: event.session != null,
            isPasswordRecovery: event.event == AuthChangeEvent.passwordRecovery,
          ),
        )
      : const Stream<SupabaseAuthEvent>.empty();

  Future<String?> readAccessToken() async => currentSession?.accessToken;

  Future<void> signIn({required String email, required String password}) async {
    _requireConfiguration();
    await Supabase.instance.client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<bool> signUp({required String email, required String password}) async {
    _requireConfiguration();
    final response = await Supabase.instance.client.auth.signUp(
      email: email.trim(),
      password: password,
      emailRedirectTo: config.authRedirectUrl,
    );
    return response.session != null;
  }

  Future<void> sendPasswordResetEmail(String email) async {
    _requireConfiguration();
    await Supabase.instance.client.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: config.authRedirectUrl,
    );
  }

  Future<void> updatePassword(String password) async {
    _requireConfiguration();
    await Supabase.instance.client.auth.updateUser(
      UserAttributes(password: password),
    );
  }

  Future<void> signOut() async {
    if (!isConfigured) return;
    await Supabase.instance.client.auth.signOut();
  }

  void _requireConfiguration() {
    if (!isConfigured) {
      throw StateError(
        'Supabase Auth is not configured. The app remains in demo mode.',
      );
    }
  }
}
