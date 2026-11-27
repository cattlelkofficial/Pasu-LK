import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_error.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import 'profile_repository.dart';

class RegistrationResult {
  const RegistrationResult({
    required this.email,
    required this.requiresEmailConfirmation,
    this.user,
    this.profile,
  });

  final String email;
  final bool requiresEmailConfirmation;
  final User? user;
  final UserProfile? profile;
}

/// Coordinates authentication operations and synchronized `public.profiles` loading.
class AuthRepository {
  const AuthRepository(this._authService, this._profileRepository);

  final AuthService _authService;
  final ProfileRepository _profileRepository;

  Stream<AuthState> get onAuthStateChange => _authService.onAuthStateChange;

  bool get isReady => _authService.isReady;

  Future<({User? user, UserProfile? profile})> restoreSession() async {
    if (!_authService.isReady) {
      return (user: null, profile: null);
    }

    final session = await _authService.restoreValidSession();
    final user = session?.user;
    if (user == null) {
      return (user: null, profile: null);
    }

    final profile = await _profileRepository.fetchCurrentProfile(
      authUser: user,
    );
    return (user: user, profile: profile);
  }

  Future<UserProfile?> syncProfile(User user) {
    return _profileRepository.fetchCurrentProfile(authUser: user);
  }

  Future<({User user, UserProfile? profile})> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final response = await _authService.signInWithEmail(
      email: email,
      password: password,
    );
    final user = response.user;
    if (response.session == null || user == null) {
      throw const AppError(
        'Your session could not be established. Please try again.',
      );
    }
    final profile = await _profileRepository.fetchCurrentProfile(
      authUser: user,
    );
    return (user: user, profile: profile);
  }

  Future<({User user, UserProfile? profile})> signInWithPhone({
    required String phone,
    required String password,
  }) async {
    final response = await _authService.signInWithPhone(
      phone: phone,
      password: password,
    );
    final user = response.user;
    if (response.session == null || user == null) {
      throw const AppError(
        'Your session could not be established. Please try again.',
      );
    }
    final profile = await _profileRepository.fetchCurrentProfile(
      authUser: user,
    );
    return (user: user, profile: profile);
  }

  Future<RegistrationResult> register({
    required String fullName,
    required String email,
    required String phone,
    required String district,
    required String city,
    required String password,
  }) async {
    final response = await _authService.registerAccount(
      fullName: fullName,
      email: email,
      phone: phone,
      district: district,
      city: city,
      password: password,
    );

    final user = response.user;
    final hasSession = response.session != null && user != null;
    final profile = hasSession
        ? await _profileRepository.fetchCurrentProfile(authUser: user)
        : null;

    return RegistrationResult(
      email: email.trim(),
      requiresEmailConfirmation: !hasSession,
      user: user,
      profile: profile,
    );
  }

  Future<void> sendPasswordResetEmail(String email) {
    return _authService.sendPasswordResetEmail(email);
  }

  Future<({User user, UserProfile? profile})> verifyRecoveryOtp({
    required String email,
    required String token,
  }) async {
    final response = await _authService.verifyRecoveryOtp(
      email: email,
      token: token,
    );
    final user = response.user;
    if (response.session == null || user == null) {
      throw const AppError(
        'Could not establish a recovery session. Request a new code.',
      );
    }
    final profile = await _profileRepository.fetchCurrentProfile(
      authUser: user,
    );
    return (user: user, profile: profile);
  }

  Future<void> updatePassword(String newPassword) async {
    await _authService.updatePassword(newPassword);
  }

  Future<void> signOut() {
    return _authService.signOut();
  }
}
