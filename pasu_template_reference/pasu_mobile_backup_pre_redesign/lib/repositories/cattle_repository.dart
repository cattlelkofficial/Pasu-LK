import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_error.dart';
import '../models/cattle_listing.dart';
import '../services/supabase_service.dart';

/// Repository for reading cattle listings from `public.cow_listings`.
class CattleRepository {
  const CattleRepository(this._supabaseService);

  final SupabaseService _supabaseService;

  static const String _publicColumns =
      'id,seller_id,title,breed,gender,estimated_age_months,asking_price_lkr,'
      'daily_yield_liters,district,city,description,health_condition,'
      'vaccination_status,listing_status,created_at,'
      'cow_images(id,image_url,is_primary,display_order),'
      'seller:profiles!cow_listings_seller_id_fkey(full_name,is_verified)';

  /// Fetches approved marketplace listings directly from Supabase.
  Future<List<CattleListing>> fetchApprovedListings({int limit = 25}) async {
    final client = _supabaseService.clientOrNull;
    if (client == null) {
      throw const AppError(
        'Marketplace data requires an active Supabase configuration.',
        code: 'supabase_unconfigured',
      );
    }

    try {
      final rows = await client
          .from('cow_listings')
          .select(_publicColumns)
          .eq('listing_status', 'approved')
          .order('created_at', ascending: false)
          .limit(limit);

      return rows
          .whereType<Map<String, dynamic>>()
          .map(CattleListing.fromJson)
          .toList();
    } on PostgrestException catch (error) {
      throw AppError(
        error.message,
        code: error.code,
        cause: error,
      );
    } catch (error) {
      throw AppError(
        'Unable to load cattle listings.',
        cause: error,
      );
    }
  }
}
