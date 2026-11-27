import 'package:supabase_flutter/supabase_flutter.dart';

import 'user_profile.dart';

enum AuthStatus {
  initializing,
  unauthenticated,
  authenticated,
  passwordRecovery,
}

/// Immutable Riverpod auth & profile session state.
class AuthSessionState {
  const AuthSessionState({
    required this.status,
    this.user,
    this.profile,
    this.isSyncingProfile = false,
    this.errorMessage,
  });

  const AuthSessionState.initializing()
    : status = AuthStatus.initializing,
      user = null,
      profile = null,
      isSyncingProfile = false,
      errorMessage = null;

  final AuthStatus status;
  final User? user;
  final UserProfile? profile;
  final bool isSyncingProfile;
  final String? errorMessage;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated ||
      status == AuthStatus.passwordRecovery;

  bool get isPasswordRecovery => status == AuthStatus.passwordRecovery;

  AuthSessionState copyWith({
    AuthStatus? status,
    User? user,
    UserProfile? profile,
    bool clearUser = false,
    bool clearProfile = false,
    bool? isSyncingProfile,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthSessionState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      profile: clearProfile ? null : (profile ?? this.profile),
      isSyncingProfile: isSyncingProfile ?? this.isSyncingProfile,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
