import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'package:supabase_flutter/supabase_flutter.dart' as sb show AuthState;

import '../models/app_error.dart';
import '../models/auth_session_state.dart';
import '../models/farming_profile.dart';
import '../models/user_profile.dart';
import '../repositories/auth_repository.dart';
import 'connectivity_provider.dart';
import 'service_providers.dart';

final authProvider = NotifierProvider<AuthNotifier, AuthSessionState>(
  AuthNotifier.new,
);

/// Listenable bridge so GoRouter refreshes redirects on auth state transitions
/// without rebuilding the router instance.
final authRouterListenableProvider = Provider<ValueNotifier<int>>((ref) {
  final notifier = ValueNotifier<int>(0);
  ref.listen<AuthSessionState>(authProvider, (_, _) {
    notifier.value++;
  });
  ref.onDispose(notifier.dispose);
  return notifier;
});

/// Central Riverpod state controller for authentication, session recovery,
/// and synchronized user/farming profile mutations.
class AuthNotifier extends Notifier<AuthSessionState> {
  StreamSubscription<sb.AuthState>? _authSub;

  @override
  AuthSessionState build() {
    final repo = ref.watch(authRepositoryProvider);

    _authSub?.cancel();
    if (!repo.isReady) {
      return const AuthSessionState(status: AuthStatus.unauthenticated);
    }

    _authSub = repo.onAuthStateChange.listen(
      _handleAuthEvent,
      onError: (Object error, StackTrace _) {
        state = state.copyWith(
          errorMessage: AppError.userMessage(
            error,
            fallback: 'Session synchronization failed. Please try again.',
          ),
          isSyncingProfile: false,
        );
      },
    );
    ref.onDispose(() {
      _authSub?.cancel();
    });

    Future.microtask(_restoreInitialSession);
    return const AuthSessionState.initializing();
  }

  Future<void> _restoreInitialSession() async {
    final repo = ref.read(authRepositoryProvider);
    try {
      final restored = await repo.restoreSession();
      if (restored.user == null) {
        state = const AuthSessionState(status: AuthStatus.unauthenticated);
        return;
      }
      state = AuthSessionState(
        status: state.isPasswordRecovery
            ? AuthStatus.passwordRecovery
            : AuthStatus.authenticated,
        user: restored.user,
        profile: restored.profile,
      );
    } catch (error) {
      state = AuthSessionState(
        status: AuthStatus.unauthenticated,
        errorMessage: AppError.userMessage(
          error,
          fallback: 'Unable to restore your session right now.',
        ),
      );
    }
  }

  Future<void> _handleAuthEvent(sb.AuthState authState) async {
    final event = authState.event;
    final user = authState.session?.user;

    if (event == AuthChangeEvent.signedOut || user == null) {
      state = const AuthSessionState(status: AuthStatus.unauthenticated);
      return;
    }

    final nextStatus = event == AuthChangeEvent.passwordRecovery
        ? AuthStatus.passwordRecovery
        : (state.isPasswordRecovery && event == AuthChangeEvent.userUpdated)
        ? AuthStatus.authenticated
        : state.isPasswordRecovery
        ? AuthStatus.passwordRecovery
        : AuthStatus.authenticated;

    state = state.copyWith(
      status: nextStatus,
      user: user,
      isSyncingProfile: true,
      clearError: true,
    );

    try {
      final profile = await ref.read(authRepositoryProvider).syncProfile(user);
      state = state.copyWith(
        status: nextStatus,
        user: user,
        profile: profile,
        isSyncingProfile: false,
      );
    } catch (error) {
      state = state.copyWith(
        status: nextStatus,
        user: user,
        isSyncingProfile: false,
        errorMessage: AppError.userMessage(
          error,
          fallback: 'Unable to sync profile details right now.',
        ),
      );
    }
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final result = await ref
        .read(authRepositoryProvider)
        .signInWithEmail(email: email, password: password);
    state = AuthSessionState(
      status: AuthStatus.authenticated,
      user: result.user,
      profile: result.profile,
    );
    ref.invalidate(connectivityProvider);
  }

  Future<void> signInWithPhone({
    required String phone,
    required String password,
  }) async {
    final result = await ref
        .read(authRepositoryProvider)
        .signInWithPhone(phone: phone, password: password);
    state = AuthSessionState(
      status: AuthStatus.authenticated,
      user: result.user,
      profile: result.profile,
    );
    ref.invalidate(connectivityProvider);
  }

  Future<RegistrationResult> register({
    required String fullName,
    required String email,
    required String phone,
    required String district,
    required String city,
    required String password,
  }) async {
    final result = await ref
        .read(authRepositoryProvider)
        .register(
          fullName: fullName,
          email: email,
          phone: phone,
          district: district,
          city: city,
          password: password,
        );
    if (!result.requiresEmailConfirmation && result.user != null) {
      state = AuthSessionState(
        status: AuthStatus.authenticated,
        user: result.user,
        profile: result.profile,
      );
      ref.invalidate(connectivityProvider);
    }
    return result;
  }

  Future<void> sendPasswordResetEmail(String email) {
    return ref.read(authRepositoryProvider).sendPasswordResetEmail(email);
  }

  Future<void> verifyRecoveryOtp({
    required String email,
    required String token,
  }) async {
    final result = await ref
        .read(authRepositoryProvider)
        .verifyRecoveryOtp(email: email, token: token);
    state = AuthSessionState(
      status: AuthStatus.passwordRecovery,
      user: result.user,
      profile: result.profile,
    );
  }

  Future<void> updatePassword(String newPassword) async {
    await ref.read(authRepositoryProvider).updatePassword(newPassword);
    if (state.user != null) {
      state = state.copyWith(
        status: AuthStatus.authenticated,
        clearError: true,
      );
    }
  }

  Future<void> refreshProfile() async {
    final user = state.user;
    if (user == null) return;
    state = state.copyWith(isSyncingProfile: true, clearError: true);
    try {
      final profile = await ref.read(authRepositoryProvider).syncProfile(user);
      state = state.copyWith(profile: profile, isSyncingProfile: false);
    } catch (error) {
      state = state.copyWith(
        isSyncingProfile: false,
        errorMessage: AppError.userMessage(
          error,
          fallback: 'Unable to refresh your profile right now.',
        ),
      );
    }
  }

  Future<UserProfile> updatePersonalAndLocation({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String district,
    required String city,
    String? address,
  }) async {
    final current = state.profile;
    if (current == null) {
      throw StateError('Profile is not loaded yet.');
    }
    final updated = await ref
        .read(profileRepositoryProvider)
        .updatePersonalAndLocation(
          current: current,
          fullName: fullName,
          email: email,
          phoneNumber: phoneNumber,
          district: district,
          city: city,
          address: address,
        );
    state = state.copyWith(profile: updated, clearError: true);
    return updated;
  }

  Future<UserProfile> updateFarmingProfile(
    FarmingProfile farmingProfile,
  ) async {
    final current = state.profile;
    if (current == null) {
      throw StateError('Profile is not loaded yet.');
    }
    final updated = await ref
        .read(profileRepositoryProvider)
        .updateFarmingProfile(current: current, farmingProfile: farmingProfile);
    state = state.copyWith(profile: updated, clearError: true);
    return updated;
  }

  Future<void> signOut() async {
    await ref.read(messagingRepositoryProvider).updatePresence('offline');
    await ref.read(authRepositoryProvider).signOut();
    state = const AuthSessionState(status: AuthStatus.unauthenticated);
    ref.invalidate(connectivityProvider);
  }
}
