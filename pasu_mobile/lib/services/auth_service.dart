import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import '../models/app_error.dart';
import 'formatting_service.dart';
import 'supabase_service.dart';

/// Encapsulates Supabase Auth (GoTrue) calls and maps auth exceptions cleanly.
class AuthService {
  const AuthService(this._supabaseService);

  final SupabaseService _supabaseService;

  SupabaseClient get _client => _supabaseService.requireClient;

  bool get isReady => _supabaseService.isReady;

  User? get currentUser => _supabaseService.currentUser;

  Session? get currentSession => _supabaseService.currentSession;

  Stream<AuthState> get onAuthStateChange {
    final client = _supabaseService.clientOrNull;
    if (client == null) return const Stream.empty();
    return client.auth.onAuthStateChange;
  }

  Future<Session?> restoreValidSession() async {
    final client = _supabaseService.clientOrNull;
    if (client == null) return null;
    try {
      return await client.auth.getSession();
    } on AuthException catch (error) {
      throw AppError(
        _friendlyAuthMessage(error),
        code: error.statusCode,
        cause: error,
      );
    }
  }

  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      return await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } on AuthException catch (error) {
      throw AppError(
        _friendlyAuthMessage(error),
        code: error.statusCode,
        cause: error,
      );
    } catch (error) {
      throw AppError(
        'Unable to sign in right now. Please try again.',
        cause: error,
      );
    }
  }

  Future<AuthResponse> signInWithPhone({
    required String phone,
    required String password,
  }) async {
    final normalized = FormattingService.normalizeSriLankanPhone(phone);
    try {
      return await _client.auth.signInWithPassword(
        phone: normalized,
        password: password,
      );
    } on AuthException catch (error) {
      final msg = error.message;
      if (RegExp(
        r'phone|provider|disabled|invalid login',
        caseSensitive: false,
      ).hasMatch(msg)) {
        throw AppError(
          'Phone sign-in requires a verified phone account. '
          'Sign in with the email address you registered with.',
          code: error.statusCode,
          cause: error,
        );
      }
      throw AppError(
        _friendlyAuthMessage(error),
        code: error.statusCode,
        cause: error,
      );
    } catch (error) {
      throw AppError(
        'Unable to sign in right now. Please try again.',
        cause: error,
      );
    }
  }

  Future<AuthResponse> registerAccount({
    required String fullName,
    required String email,
    required String phone,
    required String district,
    required String city,
    required String password,
  }) async {
    final normalizedPhone = FormattingService.normalizeSriLankanPhone(phone);
    try {
      return await _client.auth.signUp(
        email: email.trim(),
        password: password,
        emailRedirectTo: AppConfig.authRedirectUri,
        data: {
          'full_name': fullName.trim(),
          'phone_number': normalizedPhone,
          'district': district.trim(),
          'city': city.trim(),
          'role': 'user',
        },
      );
    } on AuthException catch (error) {
      throw AppError(
        _friendlyAuthMessage(error),
        code: error.statusCode,
        cause: error,
      );
    } catch (error) {
      throw AppError(
        'Could not create your account. Please try again.',
        cause: error,
      );
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: AppConfig.authRedirectUri,
      );
    } on AuthException catch (error) {
      throw AppError(
        _friendlyAuthMessage(error),
        code: error.statusCode,
        cause: error,
      );
    } catch (error) {
      throw AppError(
        'Unable to send the password reset email right now.',
        cause: error,
      );
    }
  }

  Future<AuthResponse> verifyRecoveryOtp({
    required String email,
    required String token,
  }) async {
    try {
      return await _client.auth.verifyOTP(
        email: email.trim(),
        token: token.trim(),
        type: OtpType.recovery,
      );
    } on AuthException catch (error) {
      throw AppError(
        _friendlyAuthMessage(error),
        code: error.statusCode,
        cause: error,
      );
    } catch (error) {
      throw AppError(
        'Recovery code could not be verified. Check the code and try again.',
        cause: error,
      );
    }
  }

  Future<UserResponse> updatePassword(String newPassword) async {
    if (newPassword.length < 8) {
      throw const AppError('Use at least 8 characters for your new password.');
    }
    try {
      return await _client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
    } on AuthException catch (error) {
      throw AppError(
        _friendlyAuthMessage(error),
        code: error.statusCode,
        cause: error,
      );
    } catch (error) {
      throw AppError(
        'Could not update your password. Request a fresh recovery link and try again.',
        cause: error,
      );
    }
  }

  Future<UserResponse> updateUserMetadata(Map<String, dynamic> metadata) async {
    try {
      final existing = currentUser?.userMetadata ?? const <String, dynamic>{};
      return await _client.auth.updateUser(
        UserAttributes(data: {...existing, ...metadata}),
      );
    } on AuthException catch (error) {
      throw AppError(
        _friendlyAuthMessage(error),
        code: error.statusCode,
        cause: error,
      );
    } catch (error) {
      throw AppError('Could not sync account metadata.', cause: error);
    }
  }

  Future<void> signOut() async {
    final client = _supabaseService.clientOrNull;
    if (client == null) return;
    try {
      await client.auth.signOut();
    } on AuthException catch (error) {
      throw AppError(
        _friendlyAuthMessage(error),
        code: error.statusCode,
        cause: error,
      );
    }
  }

  String _friendlyAuthMessage(AuthException error) {
    final message = error.message.trim();
    if (message.isEmpty) {
      return 'Authentication failed. Please try again.';
    }
    if (message.toLowerCase().contains('invalid login credentials')) {
      return 'Incorrect email/phone or password.';
    }
    if (message.toLowerCase().contains('email not confirmed')) {
      return 'Confirm your email address using the link sent to your inbox before signing in.';
    }
    if (message.toLowerCase().contains('user already registered')) {
      return 'An account with this email already exists. Try signing in instead.';
    }
    return AppError.sanitizeUserFacingMessage(
      message,
      fallback: 'Authentication failed. Please try again.',
    );
  }
}
