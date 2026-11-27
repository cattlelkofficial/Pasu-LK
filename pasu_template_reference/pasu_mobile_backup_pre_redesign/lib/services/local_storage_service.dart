import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Abstraction over encrypted key-value storage and lightweight local preferences.
class LocalStorageService {
  LocalStorageService({
    FlutterSecureStorage? secureStorage,
    this._preferences,
  }) : _secureStorage =
           secureStorage ??
           const FlutterSecureStorage(
             aOptions: AndroidOptions(),
           );

  final FlutterSecureStorage _secureStorage;
  SharedPreferences? _preferences;

  static const String _themeModeKey = 'pasu_theme_mode';
  static const String _lastDistrictKey = 'pasu_last_district';

  Future<void> initialize() async {
    _preferences ??= await SharedPreferences.getInstance();
  }

  Future<SharedPreferences> _requirePrefs() async {
    if (_preferences != null) return _preferences!;
    await initialize();
    return _preferences!;
  }

  /// Creates the [LocalStorage] adapter used by Supabase Auth to persist sessions
  /// in Android KeyStore-encrypted secure storage.
  LocalStorage createSupabaseLocalStorage({
    String persistSessionKey = supabasePersistSessionKey,
  }) {
    return SecureSupabaseLocalStorage(
      secureStorage: _secureStorage,
      persistSessionKey: persistSessionKey,
    );
  }

  Future<void> writeSecure(String key, String value) {
    return _secureStorage.write(key: key, value: value);
  }

  Future<String?> readSecure(String key) {
    return _secureStorage.read(key: key);
  }

  Future<void> deleteSecure(String key) {
    return _secureStorage.delete(key: key);
  }

  Future<String?> getSavedThemeMode() async {
    final prefs = await _requirePrefs();
    return prefs.getString(_themeModeKey);
  }

  Future<void> setSavedThemeMode(String mode) async {
    final prefs = await _requirePrefs();
    await prefs.setString(_themeModeKey, mode);
  }

  Future<String?> getPreferredDistrict() async {
    final prefs = await _requirePrefs();
    return prefs.getString(_lastDistrictKey);
  }

  Future<void> setPreferredDistrict(String? district) async {
    final prefs = await _requirePrefs();
    if (district == null || district.trim().isEmpty) {
      await prefs.remove(_lastDistrictKey);
    } else {
      await prefs.setString(_lastDistrictKey, district.trim());
    }
  }
}

/// Persists Supabase Auth session payloads using [FlutterSecureStorage].
class SecureSupabaseLocalStorage extends LocalStorage {
  const SecureSupabaseLocalStorage({
    required this.secureStorage,
    this.persistSessionKey = supabasePersistSessionKey,
  });

  final FlutterSecureStorage secureStorage;
  final String persistSessionKey;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() async {
    if (kIsWeb) return false;
    try {
      return await secureStorage.containsKey(key: persistSessionKey);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String?> accessToken() async {
    if (kIsWeb) return null;
    try {
      return await secureStorage.read(key: persistSessionKey);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> removePersistedSession() async {
    if (kIsWeb) return;
    try {
      await secureStorage.delete(key: persistSessionKey);
    } catch (_) {
      // Ignore storage cleanup errors on sign-out.
    }
  }

  @override
  Future<void> persistSession(String persistSessionString) async {
    if (kIsWeb) return;
    await secureStorage.write(
      key: persistSessionKey,
      value: persistSessionString,
    );
  }
}
