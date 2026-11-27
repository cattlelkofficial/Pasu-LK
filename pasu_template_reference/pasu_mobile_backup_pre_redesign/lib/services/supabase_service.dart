import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';

/// Manages Supabase initialization and provides safe access to the client.
class SupabaseService {
  SupabaseService({
    required this.config,
    this._clientOverride,
  });

  final AppConfig config;
  final SupabaseClient? _clientOverride;

  bool _initialized = false;
  String? _initializationError;

  bool get isConfigured => config.isSupabaseConfigured;
  bool get isReady => _clientOverride != null || (_initialized && isConfigured);
  String? get initializationError => _initializationError;

  SupabaseClient? get clientOrNull {
    if (_clientOverride != null) return _clientOverride;
    if (!isReady) return null;
    return Supabase.instance.client;
  }

  SupabaseClient get requireClient {
    final client = clientOrNull;
    if (client == null) {
      throw StateError(
        _initializationError ??
            'Supabase is not configured. Provide SUPABASE_URL and SUPABASE_ANON_KEY.',
      );
    }
    return client;
  }

  Session? get currentSession => clientOrNull?.auth.currentSession;
  User? get currentUser => clientOrNull?.auth.currentUser;

  /// Initializes Supabase safely once when valid public credentials are provided.
  Future<void> initialize({
    LocalStorage? authLocalStorage,
  }) async {
    if (_clientOverride != null || _initialized) return;

    if (!isConfigured) {
      _initializationError =
          'Supabase credentials not supplied. Launch with --dart-define-from-file=../.env.local or --dart-define.';
      return;
    }

    try {
      await Supabase.initialize(
        url: config.supabaseUrl,
        publishableKey: config.supabaseAnonKey,
        debug: kDebugMode,
        authOptions: FlutterAuthClientOptions(
          authFlowType: AuthFlowType.pkce,
          autoRefreshToken: true,
          persistSession: true,
          localStorage: authLocalStorage,
        ),
      );
      _initialized = true;
      _initializationError = null;
    } catch (error) {
      _initializationError = error.toString();
    }
  }
}
