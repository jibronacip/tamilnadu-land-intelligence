import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/cognito_auth_service.dart';

final cognitoAuthServiceProvider = Provider<CognitoAuthService>(
  (ref) => CognitoAuthService(),
);

final authSessionProvider =
    NotifierProvider<AuthSessionController, AuthSessionState>(
  AuthSessionController.new,
);

class AuthSessionState {
  const AuthSessionState({
    this.isSignedIn = false,
    this.isBusy = false,
  });

  final bool isSignedIn;
  final bool isBusy;

  AuthSessionState copyWith({
    bool? isSignedIn,
    bool? isBusy,
  }) {
    return AuthSessionState(
      isSignedIn: isSignedIn ?? this.isSignedIn,
      isBusy: isBusy ?? this.isBusy,
    );
  }
}

class AuthSessionController extends Notifier<AuthSessionState> {
  @override
  AuthSessionState build() => const AuthSessionState();

  Future<void> restoreSession() async {
    final service = ref.read(cognitoAuthServiceProvider);
    if (!service.isConfigured) return;
    try {
      final token = await service.readAccessToken();
      state = state.copyWith(isSignedIn: token != null, isBusy: false);
    } catch (_) {
      await service.clearLocalSession();
      state = const AuthSessionState();
    }
  }

  Future<void> signIn() async {
    final service = ref.read(cognitoAuthServiceProvider);
    if (!service.isConfigured) {
      throw StateError('Sign-in is not configured. The app remains in demo mode.');
    }
    state = state.copyWith(isBusy: true);
    try {
      await service.signIn();
      state = const AuthSessionState(isSignedIn: true);
    } catch (_) {
      state = state.copyWith(isBusy: false);
      rethrow;
    }
  }

  Future<void> signOut() async {
    await ref.read(cognitoAuthServiceProvider).clearLocalSession();
    state = const AuthSessionState();
  }
}
