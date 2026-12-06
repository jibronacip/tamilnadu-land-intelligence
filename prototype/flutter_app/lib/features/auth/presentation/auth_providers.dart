import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/supabase_auth_service.dart';

final supabaseAuthServiceProvider = Provider<SupabaseAuthService>(
  (ref) => SupabaseAuthService(),
);

final authSessionProvider =
    NotifierProvider<AuthSessionController, AuthSessionState>(
      AuthSessionController.new,
    );

class AuthSessionState {
  const AuthSessionState({
    this.isSignedIn = false,
    this.isBusy = false,
    this.isPasswordRecovery = false,
  });

  final bool isSignedIn;
  final bool isBusy;
  final bool isPasswordRecovery;

  AuthSessionState copyWith({
    bool? isSignedIn,
    bool? isBusy,
    bool? isPasswordRecovery,
  }) {
    return AuthSessionState(
      isSignedIn: isSignedIn ?? this.isSignedIn,
      isBusy: isBusy ?? this.isBusy,
      isPasswordRecovery: isPasswordRecovery ?? this.isPasswordRecovery,
    );
  }
}

class AuthSessionController extends Notifier<AuthSessionState> {
  @override
  AuthSessionState build() {
    final service = ref.watch(supabaseAuthServiceProvider);
    final subscription = service.authStateChanges.listen((event) {
      state = state.copyWith(
        isSignedIn: event.isSignedIn,
        isBusy: false,
        isPasswordRecovery: event.isPasswordRecovery,
      );
    });
    ref.onDispose(subscription.cancel);
    return const AuthSessionState();
  }

  Future<void> restoreSession() async {
    final service = ref.read(supabaseAuthServiceProvider);
    if (!service.isConfigured) return;
    state = state.copyWith(
      isSignedIn: service.hasSession,
      isBusy: false,
      isPasswordRecovery: false,
    );
  }

  Future<void> signIn({required String email, required String password}) async {
    final service = ref.read(supabaseAuthServiceProvider);
    if (!service.isConfigured) {
      throw StateError(
        'Sign-in is not configured. The app remains in demo mode.',
      );
    }
    state = state.copyWith(isBusy: true);
    try {
      await service.signIn(email: email, password: password);
      state = const AuthSessionState(isSignedIn: true);
    } catch (_) {
      state = state.copyWith(isBusy: false);
      rethrow;
    }
  }

  Future<bool> signUp({required String email, required String password}) async {
    final service = ref.read(supabaseAuthServiceProvider);
    if (!service.isConfigured) {
      throw StateError(
        'Sign-up is not configured. The app remains in demo mode.',
      );
    }
    state = state.copyWith(isBusy: true);
    try {
      final signedIn = await service.signUp(email: email, password: password);
      state = AuthSessionState(isSignedIn: signedIn);
      return signedIn;
    } catch (_) {
      state = state.copyWith(isBusy: false);
      rethrow;
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await ref.read(supabaseAuthServiceProvider).sendPasswordResetEmail(email);
  }

  Future<void> updatePassword(String password) async {
    state = state.copyWith(isBusy: true);
    try {
      await ref.read(supabaseAuthServiceProvider).updatePassword(password);
      state = const AuthSessionState(isSignedIn: true);
    } catch (_) {
      state = state.copyWith(isBusy: false);
      rethrow;
    }
  }

  Future<void> signOut() async {
    await ref.read(supabaseAuthServiceProvider).signOut();
    state = const AuthSessionState();
  }
}
