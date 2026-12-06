import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tamilnadu_land_intelligence/features/auth/data/supabase_auth_service.dart';
import 'package:tamilnadu_land_intelligence/features/auth/presentation/auth_providers.dart';

class FakeSupabaseAuthService extends SupabaseAuthService {
  FakeSupabaseAuthService({this.token, this.configured = true});

  String? token;
  final bool configured;
  bool signInCalled = false;
  bool signOutCalled = false;
  bool signUpReturnsSession = true;
  bool passwordResetRequested = false;
  bool passwordUpdated = false;

  @override
  bool get isConfigured => configured;

  @override
  bool get hasSession => token != null;

  @override
  Stream<SupabaseAuthEvent> get authStateChanges =>
      const Stream<SupabaseAuthEvent>.empty();

  @override
  Future<String?> readAccessToken() async => token;

  @override
  Future<void> signIn({required String email, required String password}) async {
    signInCalled = true;
    token = 'access-token';
  }

  @override
  Future<bool> signUp({required String email, required String password}) async {
    token = signUpReturnsSession ? 'access-token' : null;
    return signUpReturnsSession;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    passwordResetRequested = true;
  }

  @override
  Future<void> updatePassword(String password) async {
    passwordUpdated = true;
  }

  @override
  Future<void> signOut() async {
    signOutCalled = true;
    token = null;
  }
}

void main() {
  test('restores an existing secure Supabase session', () async {
    final service = FakeSupabaseAuthService(token: 'access-token');
    final container = ProviderContainer(
      overrides: [supabaseAuthServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);

    await container.read(authSessionProvider.notifier).restoreSession();

    expect(container.read(authSessionProvider).isSignedIn, isTrue);
  });

  test('signs in and updates session state', () async {
    final service = FakeSupabaseAuthService();
    final container = ProviderContainer(
      overrides: [supabaseAuthServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);

    await container
        .read(authSessionProvider.notifier)
        .signIn(email: 'pilot@example.com', password: 'safe-password-123');

    expect(service.signInCalled, isTrue);
    expect(container.read(authSessionProvider).isSignedIn, isTrue);
    expect(container.read(authSessionProvider).isBusy, isFalse);
  });

  test(
    'sign-up without email confirmation does not create an active session',
    () async {
      final service = FakeSupabaseAuthService()..signUpReturnsSession = false;
      final container = ProviderContainer(
        overrides: [supabaseAuthServiceProvider.overrideWithValue(service)],
      );
      addTearDown(container.dispose);

      final signedIn = await container
          .read(authSessionProvider.notifier)
          .signUp(email: 'pilot@example.com', password: 'safe-password-123');

      expect(signedIn, isFalse);
      expect(container.read(authSessionProvider).isSignedIn, isFalse);
    },
  );

  test('requests a password reset email through Supabase', () async {
    final service = FakeSupabaseAuthService();
    final container = ProviderContainer(
      overrides: [supabaseAuthServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);

    await container
        .read(authSessionProvider.notifier)
        .sendPasswordResetEmail('pilot@example.com');

    expect(service.passwordResetRequested, isTrue);
  });

  test('updates a recovered password and clears recovery state', () async {
    final service = FakeSupabaseAuthService(token: 'access-token');
    final container = ProviderContainer(
      overrides: [supabaseAuthServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);

    await container
        .read(authSessionProvider.notifier)
        .updatePassword('new-safe-password-123');

    expect(service.passwordUpdated, isTrue);
    expect(container.read(authSessionProvider).isSignedIn, isTrue);
    expect(container.read(authSessionProvider).isPasswordRecovery, isFalse);
  });

  test('signs out through Supabase and clears session state', () async {
    final service = FakeSupabaseAuthService(token: 'access-token');
    final container = ProviderContainer(
      overrides: [supabaseAuthServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);

    await container.read(authSessionProvider.notifier).restoreSession();
    await container.read(authSessionProvider.notifier).signOut();

    expect(service.signOutCalled, isTrue);
    expect(container.read(authSessionProvider).isSignedIn, isFalse);
  });

  test(
    'does not attempt session restore while Supabase is unconfigured',
    () async {
      final service = FakeSupabaseAuthService(configured: false);
      final container = ProviderContainer(
        overrides: [supabaseAuthServiceProvider.overrideWithValue(service)],
      );
      addTearDown(container.dispose);

      await container.read(authSessionProvider.notifier).restoreSession();

      expect(container.read(authSessionProvider).isSignedIn, isFalse);
      expect(service.signOutCalled, isFalse);
    },
  );
}
