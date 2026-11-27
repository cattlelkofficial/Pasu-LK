/// Runtime application configuration loaded from Dart environment defines.
///
/// Pass values at build/run time via `--dart-define` or
/// `--dart-define-from-file` (for example `--dart-define-from-file=../.env.local`
/// or `--dart-define-from-file=.env`). Credentials are never hardcoded here.
class AppConfig {
  const AppConfig({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.appName,
  });

  /// Loads configuration from `--dart-define` / `--dart-define-from-file`.
  factory AppConfig.fromEnvironment() {
    const directUrl = String.fromEnvironment('SUPABASE_URL');
    const viteUrl = String.fromEnvironment('VITE_SUPABASE_URL');

    const directKey = String.fromEnvironment('SUPABASE_ANON_KEY');
    const publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    const viteKey = String.fromEnvironment('VITE_SUPABASE_ANON_KEY');

    final resolvedUrl = directUrl.isNotEmpty ? directUrl : viteUrl;
    final resolvedKey = directKey.isNotEmpty
        ? directKey
        : (publishableKey.isNotEmpty ? publishableKey : viteKey);

    return AppConfig(
      supabaseUrl: resolvedUrl.trim(),
      supabaseAnonKey: resolvedKey.trim(),
      appName: 'Pasu',
    );
  }

  final String supabaseUrl;
  final String supabaseAnonKey;
  final String appName;

  static const String cattleImagesBucket = 'cattle-images';
  static const String messageAttachmentsBucket = 'message-attachments';
  static const String authRedirectUri = 'pasu://auth-callback';

  bool get isSupabaseConfigured =>
      _isValidHttpsUrl(supabaseUrl) &&
      supabaseAnonKey.isNotEmpty &&
      !supabaseAnonKey.contains('your-publishable-anon-key');

  String get maskedHost {
    final uri = Uri.tryParse(supabaseUrl);
    if (uri == null || uri.host.isEmpty) return 'Not configured';
    return uri.host;
  }

  static bool _isValidHttpsUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null) return false;
    return uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        !uri.host.contains('your-project.supabase.co');
  }
}
