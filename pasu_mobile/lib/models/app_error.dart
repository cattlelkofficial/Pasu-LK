import 'dart:async';
import 'dart:convert';

/// Typed domain exception for surfacing clean user-facing errors.
class AppError implements Exception {
  const AppError(this.message, {this.code, this.cause});

  final String message;
  final String? code;
  final Object? cause;

  @override
  String toString() => message;

  static const List<String> _connectivityIndicators = [
    'socketexception',
    'failed host lookup',
    'handshakeexception',
    'clientexception',
    'connection refused',
    'connection closed',
    'network is unreachable',
    'timed out',
    'timeoutexception',
  ];

  static const List<String> _internalTechnicalIndicators = [
    'supabase',
    '.supabase.co',
    'rbjzbvzgpolmdmdpjgki',
    'postgrest',
    'postgres',
    'pgrst',
    'gotrue',
    'sql',
    'migration',
    'row-level security',
    'violates ',
    'relation "',
    'column "',
    'schema "',
    'constraint "',
    'dart-define',
    'supabase_url',
    'supabase_anon_key',
    'stateerror',
    'rangeerror',
    'nosuchmethoderror',
    'null check operator',
    'cannot coerce the result to a single json object',
  ];

  /// Sanitizes backend, exception, or crash strings into safe Pasu copy without
  /// exposing vendor names, project hosts, SQL internals, or stack details.
  static String sanitizeUserFacingMessage(
    String rawMessage, {
    String fallback = 'Something went wrong. Please try again.',
  }) {
    final trimmed = rawMessage.trim();
    if (trimmed.isEmpty) return fallback;
    final lower = trimmed.toLowerCase();

    for (final marker in _connectivityIndicators) {
      if (lower.contains(marker)) {
        return 'Unable to connect to Pasu right now. Check your internet connection and try again.';
      }
    }
    for (final marker in _internalTechnicalIndicators) {
      if (lower.contains(marker)) {
        return fallback;
      }
    }
    if (RegExp(r"\btype\s+'[^']+'\s+is not a subtype").hasMatch(lower)) {
      return fallback;
    }
    return trimmed;
  }

  /// Creates a safe [AppError] from a backend exception payload.
  factory AppError.fromBackendMessage(
    String rawMessage, {
    String? code,
    Object? cause,
    String fallback =
        'Unable to complete this request right now. Please try again.',
  }) {
    return AppError(
      normalizePostgrestMessage(rawMessage, fallback: fallback),
      code: code,
      cause: cause,
    );
  }

  /// Extracts a human-readable message when a backend JSON payload is embedded.
  static String normalizePostgrestMessage(
    String rawMessage, {
    String fallback = 'Request could not be completed. Please try again.',
  }) {
    final trimmed = rawMessage.trim();
    if (trimmed.isEmpty) return fallback;
    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic>) {
          final inner = decoded['message']?.toString().trim();
          if (inner != null && inner.isNotEmpty) {
            return sanitizeUserFacingMessage(inner, fallback: fallback);
          }
        }
      } catch (_) {
        // Fall through to sanitized raw text below.
      }
    }
    return sanitizeUserFacingMessage(trimmed, fallback: fallback);
  }

  /// Converts arbitrary exceptions into concise, user-safe display copy without
  /// leaking backend vendors, hostnames, stack traces, or socket diagnostics.
  static String userMessage(
    Object error, {
    String fallback = 'Something went wrong. Please try again.',
  }) {
    if (error is AppError) {
      return sanitizeUserFacingMessage(error.message, fallback: fallback);
    }
    if (error is TimeoutException) {
      return 'Request timed out. Check your internet connection and try again.';
    }
    return sanitizeUserFacingMessage(error.toString(), fallback: fallback);
  }
}

/// Raised when listing details were saved, but uploading attached photos failed.
///
/// Carries [listingId] so the UI can retry via update rather than inserting a duplicate row.
class ListingPhotoUploadError extends AppError {
  const ListingPhotoUploadError(
    super.message, {
    required this.listingId,
    super.cause,
  }) : super(code: 'image_upload_failed');

  final String listingId;
}
