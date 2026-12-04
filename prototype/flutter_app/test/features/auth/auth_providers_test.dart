import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tamilnadu_land_intelligence/features/auth/data/cognito_auth_service.dart';
import 'package:tamilnadu_land_intelligence/features/auth/presentation/auth_providers.dart';

class FakeCognitoAuthService extends CognitoAuthService {
  FakeCognitoAuthService({
    this.token,
    this.configured = true,
  });

  String? token;
  final bool configured;
  bool signInCalled = false;
  bool clearCalled = false;

  @override
  bool get isConfigured => configured;

  @override
  Future<String?> readAccessToken() async => token;

  @override
  Future<void> signIn() async {
    signInCalled = true;
    token = 'access-token';
  }

  @override
  Future<void> clearLocalSession() async {
    clearCalled = true;
    token = null;
  }
}

void main() {
  test('restores an existing secure session', () async {
    final service = FakeCognitoAuthService(token: 'access-token');
    final container = ProviderContainer(
      overrides: [cognitoAuthServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);

    await container.read(authSessionProvider.notifier).restoreSession();

    expect(container.read(authSessionProvider).isSignedIn, isTrue);
  });

  test('signs in and updates session state', () async {
    final service = FakeCognitoAuthService();
    final container = ProviderContainer(
      overrides: [cognitoAuthServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);

    await container.read(authSessionProvider.notifier).signIn();

    expect(service.signInCalled, isTrue);
    expect(container.read(authSessionProvider).isSignedIn, isTrue);
    expect(container.read(authSessionProvider).isBusy, isFalse);
  });

  test('signs out by clearing the local secure session', () async {
    final service = FakeCognitoAuthService(token: 'access-token');
    final container = ProviderContainer(
      overrides: [cognitoAuthServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);

    await container.read(authSessionProvider.notifier).restoreSession();
    await container.read(authSessionProvider.notifier).signOut();

    expect(service.clearCalled, isTrue);
    expect(container.read(authSessionProvider).isSignedIn, isFalse);
  });

  test('does not attempt session restore while Cognito is unconfigured', () async {
    final service = FakeCognitoAuthService(configured: false);
    final container = ProviderContainer(
      overrides: [cognitoAuthServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);

    await container.read(authSessionProvider.notifier).restoreSession();

    expect(container.read(authSessionProvider).isSignedIn, isFalse);
    expect(service.clearCalled, isFalse);
  });
}
