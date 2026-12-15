import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_error.dart';
import '../models/seller_verification.dart';
import '../services/supabase_service.dart';

/// Repository for checking seller verification badge status and submitting
/// verification requests against `public.seller_verification_requests`.
class VerificationRepository {
  const VerificationRepository(this._supabaseService);

  final SupabaseService _supabaseService;

  static const String _columns =
      'id,user_id,status,documents,rejection_reason,reviewed_at,created_at';

  Future<SellerVerificationState> fetchMyVerificationState() async {
    final client = _supabaseService.clientOrNull;
    final user = _supabaseService.currentUser;
    if (client == null || user == null) {
      return const SellerVerificationState(isVerified: false);
    }

    try {
      final results = await Future.wait([
        client
            .from('profiles')
            .select('is_verified')
            .eq('id', user.id)
            .maybeSingle(),
        client
            .from('seller_verification_requests')
            .select(_columns)
            .eq('user_id', user.id)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle(),
      ]);

      final profileRow = results[0];
      final requestRow = results[1];

      return SellerVerificationState(
        isVerified: profileRow?['is_verified'] as bool? ?? false,
        latestRequest: requestRow == null
            ? null
            : SellerVerificationRequest.fromJson(requestRow),
      );
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
      );
    } catch (error) {
      throw AppError('Unable to load verification status.', cause: error);
    }
  }

  Future<String> requestVerification({String? note}) async {
    final client = _supabaseService.requireClient;
    final user = client.auth.currentUser;
    if (user == null) {
      throw const AppError(
        'Sign in to request seller verification.',
        code: 'auth_required',
      );
    }

    final trimmed = note?.trim();

    try {
      final row = await client
          .from('seller_verification_requests')
          .insert({
            'user_id': user.id,
            'status': 'pending',
            'documents': (trimmed != null && trimmed.isNotEmpty)
                ? {'note': trimmed}
                : const <dynamic>[],
          })
          .select('id')
          .single();

      return row['id'] as String;
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        throw const AppError(
          'You already have a verification request under review.',
          code: 'duplicate_pending_request',
        );
      }
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
        fallback: 'Unable to submit verification request.',
      );
    } catch (error) {
      throw AppError('Unable to submit verification request.', cause: error);
    }
  }
}
