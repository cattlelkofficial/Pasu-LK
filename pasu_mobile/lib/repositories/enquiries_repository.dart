import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_error.dart';
import '../models/seller_enquiry.dart';
import '../services/supabase_service.dart';

/// Repository for buyer-seller livestock enquiries in `public.enquiries`.
class EnquiriesRepository {
  const EnquiriesRepository(this._supabaseService);

  final SupabaseService _supabaseService;

  static const String _selectColumns =
      'id,buyer_id,seller_id,cow_listing_id,message,enquiry_status,created_at,'
      'cow_listings(title,asking_price_lkr,district,city),'
      'buyer:profiles!enquiries_buyer_id_fkey(full_name),'
      'seller:profiles!enquiries_seller_id_fkey(full_name)';

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  /// Fetches enquiries sent or received by the authenticated user.
  Future<List<SellerEnquiry>> fetchMyEnquiries() async {
    final client = _supabaseService.clientOrNull;
    final user = _supabaseService.currentUser;
    if (client == null || user == null) {
      return const <SellerEnquiry>[];
    }

    try {
      final rows = await client
          .from('enquiries')
          .select(_selectColumns)
          .or('buyer_id.eq.${user.id},seller_id.eq.${user.id}')
          .order('created_at', ascending: false);

      return rows
          .whereType<Map<String, dynamic>>()
          .map((row) => SellerEnquiry.fromJson(row, viewerId: user.id))
          .toList();
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
        fallback: 'Unable to load enquiries.',
      );
    } catch (error) {
      throw AppError('Unable to load enquiries.', cause: error);
    }
  }

  /// Sends a new buyer enquiry for an approved listing.
  Future<void> createEnquiry({
    required String listingId,
    required String sellerId,
    required String message,
  }) async {
    final client = _supabaseService.requireClient;
    final user = client.auth.currentUser;
    if (user == null) {
      throw const AppError(
        'Sign in to send an enquiry to the seller.',
        code: 'auth_required',
      );
    }
    if (!_uuidPattern.hasMatch(listingId.trim()) ||
        !_uuidPattern.hasMatch(sellerId.trim())) {
      throw const AppError('Invalid listing details for enquiry.');
    }
    if (user.id == sellerId.trim()) {
      throw const AppError('You cannot enquire on your own listing.');
    }

    final trimmed = message.trim();
    if (trimmed.isEmpty || trimmed.length > 2000) {
      throw const AppError(
        'Enquiry message must be between 1 and 2000 characters.',
        code: 'validation_error',
      );
    }

    try {
      await client.from('enquiries').insert({
        'buyer_id': user.id,
        'seller_id': sellerId.trim(),
        'cow_listing_id': listingId.trim(),
        'message': trimmed,
        'enquiry_status': 'open',
      });
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
        fallback: 'Unable to load enquiries.',
      );
    } catch (error) {
      throw AppError('Unable to send your enquiry.', cause: error);
    }
  }

  /// Updates an enquiry lifecycle status (`open`, `replied`, or `closed`).
  Future<void> updateEnquiryStatus({
    required String enquiryId,
    required String status,
  }) async {
    final client = _supabaseService.requireClient;
    final user = client.auth.currentUser;
    if (user == null) {
      throw const AppError(
        'Sign in to update enquiry status.',
        code: 'auth_required',
      );
    }

    try {
      final updatedRows = await client
          .from('enquiries')
          .update({'enquiry_status': status})
          .eq('id', enquiryId.trim())
          .select('id');

      if (updatedRows.isEmpty) {
        throw const AppError(
          'This enquiry could not be updated.',
          code: 'enquiry_update_denied',
        );
      }
    } on AppError {
      rethrow;
    } on PostgrestException catch (error) {
      throw AppError(
        AppError.normalizePostgrestMessage(error.message),
        code: error.code,
        cause: error,
      );
    } catch (error) {
      throw AppError('Unable to update enquiry status.', cause: error);
    }
  }
}
