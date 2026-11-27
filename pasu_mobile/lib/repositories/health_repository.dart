import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/supabase_health_status.dart';
import '../services/supabase_service.dart';

/// Verifies live connectivity against the shared Pasu Supabase backend.
class HealthRepository {
  const HealthRepository(this._supabaseService);

  final SupabaseService _supabaseService;

  Future<SupabaseHealthStatus> checkConnectivity() async {
    final config = _supabaseService.config;
    final checkedAt = DateTime.now();

    if (!_supabaseService.isConfigured) {
      return SupabaseHealthStatus(
        isConfigured: false,
        host: config.maskedHost,
        isReachable: false,
        hasActiveSession: false,
        checkedAt: checkedAt,
        errorMessage: _supabaseService.initializationError,
      );
    }

    final client = _supabaseService.clientOrNull;
    if (client == null) {
      return SupabaseHealthStatus(
        isConfigured: true,
        host: config.maskedHost,
        isReachable: false,
        hasActiveSession: false,
        checkedAt: checkedAt,
        errorMessage:
            _supabaseService.initializationError ??
            'Supabase client failed to initialize.',
      );
    }

    try {
      final results = await Future.wait<Object?>([
        client
            .from('cow_listings')
            .select('id')
            .eq('listing_status', 'approved')
            .count(CountOption.exact),
        client.rpc<Object?>(
          'platform_setting',
          params: {'setting_key': 'support_email'},
        ),
        client.rpc<Object?>(
          'platform_setting',
          params: {'setting_key': 'listing_requires_approval'},
        ),
        client.rpc<Object?>(
          'platform_setting',
          params: {'setting_key': 'max_listing_images'},
        ),
      ]);

      final listingResponse = results[0]! as PostgrestResponse<PostgrestList>;
      final supportEmailRaw = results[1];
      final requiresApprovalRaw = results[2];
      final maxImagesRaw = results[3];

      return SupabaseHealthStatus(
        isConfigured: true,
        host: config.maskedHost,
        isReachable: true,
        hasActiveSession: client.auth.currentSession != null,
        checkedAt: checkedAt,
        approvedListingCount: listingResponse.count,
        supportEmail: supportEmailRaw?.toString(),
        listingRequiresApproval: requiresApprovalRaw is bool
            ? requiresApprovalRaw
            : null,
        maxListingImages: (maxImagesRaw as num?)?.toInt(),
      );
    } on PostgrestException catch (error) {
      return SupabaseHealthStatus(
        isConfigured: true,
        host: config.maskedHost,
        isReachable: false,
        hasActiveSession: client.auth.currentSession != null,
        checkedAt: checkedAt,
        errorMessage: error.message,
      );
    } catch (error) {
      return SupabaseHealthStatus(
        isConfigured: true,
        host: config.maskedHost,
        isReachable: false,
        hasActiveSession: client.auth.currentSession != null,
        checkedAt: checkedAt,
        errorMessage: error.toString(),
      );
    }
  }
}
