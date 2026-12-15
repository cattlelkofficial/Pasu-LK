import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_error.dart';
import '../models/cattle_listing.dart';
import '../services/supabase_service.dart';

/// Repository for syncing user bookmarks against `public.favourites`.
class FavouritesRepository {
  const FavouritesRepository(this._supabaseService);

  final SupabaseService _supabaseService;

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  static const String _savedListingColumns =
      'id,seller_id,title,breed,gender,date_of_birth,estimated_age_months,'
      'asking_price_lkr,daily_yield_liters,morning_yield_liters,'
      'evening_yield_liters,district,city,description,health_condition,'
      'vaccination_status,pregnancy_status,veterinary_inspection_status,'
      'listing_status,created_at,updated_at,'
      'cow_images(id,image_url,is_primary,display_order),'
      'seller:profiles!cow_listings_seller_id_fkey(full_name,is_verified)';

  /// Returns saved listing IDs for the active user, or an empty set for guests.
  Future<Set<String>> fetchSavedListingIds() async {
    final client = _supabaseService.clientOrNull;
    final user = _supabaseService.currentUser;
    if (client == null || user == null) {
      return const <String>{};
    }

    try {
      final rows = await client
          .from('favourites')
          .select('cow_listing_id')
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      return rows
          .whereType<Map<String, dynamic>>()
          .map((row) => row['cow_listing_id'] as String?)
          .whereType<String>()
          .toSet();
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
        fallback: 'Unable to load saved listings.',
      );
    } catch (error) {
      throw AppError('Unable to load saved listings.', cause: error);
    }
  }

  /// Returns full `CattleListing` records saved in `public.favourites`, newest saved first.
  Future<List<CattleListing>> fetchSavedListings() async {
    final client = _supabaseService.clientOrNull;
    final user = _supabaseService.currentUser;
    if (client == null || user == null) {
      return const <CattleListing>[];
    }

    try {
      final favRows = await client
          .from('favourites')
          .select('cow_listing_id')
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      final orderedIds = favRows
          .whereType<Map<String, dynamic>>()
          .map((row) => row['cow_listing_id'] as String?)
          .whereType<String>()
          .toList();

      if (orderedIds.isEmpty) return const <CattleListing>[];

      final listingRows = await client
          .from('cow_listings')
          .select(_savedListingColumns)
          .inFilter('id', orderedIds);

      final byId = <String, CattleListing>{};
      for (final row in listingRows.whereType<Map<String, dynamic>>()) {
        final parsed = CattleListing.fromJson(row);
        byId[parsed.id] = parsed;
      }

      return orderedIds
          .map((id) => byId[id])
          .whereType<CattleListing>()
          .toList();
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
        fallback: 'Unable to load saved listings.',
      );
    } catch (error) {
      throw AppError(
        'Unable to load your saved cattle listings.',
        cause: error,
      );
    }
  }

  /// Adds or removes a listing bookmark in `public.favourites`.
  Future<void> setFavourite({
    required String listingId,
    required bool save,
  }) async {
    final client = _supabaseService.clientOrNull;
    final user = _supabaseService.currentUser;
    if (client == null || user == null) {
      throw const AppError(
        'Sign in to save cattle listings.',
        code: 'auth_required',
      );
    }

    if (!_uuidPattern.hasMatch(listingId.trim())) {
      throw const AppError(
        'Only live marketplace listings can be saved.',
        code: 'invalid_listing_id',
      );
    }

    try {
      if (save) {
        await client.from('favourites').insert({
          'user_id': user.id,
          'cow_listing_id': listingId.trim(),
        });
      } else {
        await client
            .from('favourites')
            .delete()
            .eq('user_id', user.id)
            .eq('cow_listing_id', listingId.trim());
      }
    } on PostgrestException catch (error) {
      // Ignore duplicate favourite insert (`unique(user_id, cow_listing_id)`).
      if (save && error.code == '23505') return;
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
        fallback: 'Unable to update saved listing.',
      );
    } catch (error) {
      throw AppError('Unable to update saved listing.', cause: error);
    }
  }
}
