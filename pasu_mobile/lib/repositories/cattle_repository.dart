import 'dart:async';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_error.dart';
import '../models/cattle_filter.dart';
import '../models/cattle_listing.dart';
import '../services/supabase_service.dart';

enum ListingRemovalOutcome { deleted, deactivated }

/// Repository for reading, creating, and managing cattle listings in `public.cow_listings`
/// and photos in `public.cow_images` / `cattle-images` Storage.
class CattleRepository {
  const CattleRepository(this._supabaseService);

  final SupabaseService _supabaseService;

  static const String cattleImagesBucket = 'cattle-images';
  static const int maxImageBytes = 10 * 1024 * 1024;
  static const int defaultMaxImages = 6;

  static const String _publicColumns =
      'id,seller_id,title,breed,gender,date_of_birth,estimated_age_months,'
      'asking_price_lkr,daily_yield_liters,morning_yield_liters,'
      'evening_yield_liters,district,city,description,health_condition,'
      'vaccination_status,pregnancy_status,veterinary_inspection_status,'
      'listing_status,created_at,updated_at,'
      'cow_images(id,image_url,is_primary,display_order),'
      'seller:profiles!cow_listings_seller_id_fkey(full_name,is_verified)';

  static const String _ownerColumns =
      'id,seller_id,title,breed,gender,date_of_birth,estimated_age_months,'
      'asking_price_lkr,daily_yield_liters,morning_yield_liters,'
      'evening_yield_liters,district,city,description,health_condition,'
      'vaccination_status,pregnancy_status,veterinary_inspection_status,'
      'listing_status,verification_status,rejection_reason,created_at,updated_at,'
      'cow_images(id,image_url,is_primary,display_order),'
      'seller:profiles!cow_listings_seller_id_fkey(full_name,is_verified)';

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  /// Fetches the configured max photos per listing via `platform_setting`.
  Future<int> fetchMaxListingImages() async {
    final client = _supabaseService.clientOrNull;
    if (client == null) return defaultMaxImages;

    try {
      final raw = await client.rpc<Object?>(
        'platform_setting',
        params: {'setting_key': 'max_listing_images'},
      );
      final parsed = (raw as num?)?.toInt();
      if (parsed != null && parsed >= 1 && parsed <= 12) {
        return parsed;
      }
    } catch (_) {
      // Fall back cleanly if offline or unconfigured.
    }
    return defaultMaxImages;
  }

  /// Fetches approved marketplace listings from Supabase with server-side filters & sort.
  Future<List<CattleListing>> fetchApprovedListings({
    CattleFilter filter = const CattleFilter(),
    int limit = 60,
  }) async {
    final client = _supabaseService.clientOrNull;
    if (client == null) {
      throw const AppError(
        'Marketplace listings are currently unavailable. Please try again later.',
        code: 'service_unconfigured',
      );
    }

    try {
      var queryBuilder = client
          .from('cow_listings')
          .select(_publicColumns)
          .eq('listing_status', 'approved');

      if (filter.hasBreedFilter) {
        queryBuilder = queryBuilder.eq('breed', filter.breed);
      }
      if (filter.hasDistrictFilter) {
        queryBuilder = queryBuilder.eq('district', filter.district);
      }
      if (filter.hasGenderFilter) {
        queryBuilder = queryBuilder.eq('gender', filter.gender);
      }
      if (filter.minPriceLkr != null) {
        queryBuilder = queryBuilder.gte(
          'asking_price_lkr',
          filter.minPriceLkr!,
        );
      }
      if (filter.maxPriceLkr != null) {
        queryBuilder = queryBuilder.lte(
          'asking_price_lkr',
          filter.maxPriceLkr!,
        );
      }
      if (filter.minAgeMonths != null) {
        queryBuilder = queryBuilder.gte(
          'estimated_age_months',
          filter.minAgeMonths!,
        );
      }
      if (filter.maxAgeMonths != null) {
        queryBuilder = queryBuilder.lte(
          'estimated_age_months',
          filter.maxAgeMonths!,
        );
      }
      if (filter.minDailyYield != null && filter.minDailyYield! > 0) {
        queryBuilder = queryBuilder.gte(
          'daily_yield_liters',
          filter.minDailyYield!,
        );
      }

      if (filter.hasQuery) {
        final sanitized = filter.query
            .replaceAll(RegExp(r'''[%_\\,()"'*]'''), ' ')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        if (sanitized.isNotEmpty) {
          queryBuilder = queryBuilder.or(
            'title.ilike.%$sanitized%,'
            'breed.ilike.%$sanitized%,'
            'district.ilike.%$sanitized%,'
            'city.ilike.%$sanitized%,'
            'description.ilike.%$sanitized%',
          );
        }
      }

      final (orderColumn, ascending) = switch (filter.sort) {
        CattleSortOption.newest => ('created_at', false),
        CattleSortOption.priceLowToHigh => ('asking_price_lkr', true),
        CattleSortOption.priceHighToLow => ('asking_price_lkr', false),
        CattleSortOption.highestYield => ('daily_yield_liters', false),
      };

      final rows = await queryBuilder
          .order(orderColumn, ascending: ascending)
          .limit(limit)
          .timeout(const Duration(seconds: 15));

      var listings = rows
          .whereType<Map<String, dynamic>>()
          .map(CattleListing.fromJson)
          .toList();

      if (filter.verifiedSellerOnly) {
        listings = listings.where((l) => l.sellerVerified).toList();
      }

      return listings;
    } on TimeoutException catch (error) {
      throw AppError(
        'Request timed out while loading cattle listings.',
        code: 'timeout',
        cause: error,
      );
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
        fallback: 'Unable to load cattle listings.',
      );
    } catch (error) {
      throw AppError('Unable to load cattle listings.', cause: error);
    }
  }

  /// Fetches a single visible listing by UUID from `public.cow_listings`.
  Future<CattleListing?> fetchListingById(String id) async {
    final client = _supabaseService.clientOrNull;
    if (client == null || !_uuidPattern.hasMatch(id.trim())) {
      return null;
    }

    try {
      final row = await client
          .from('cow_listings')
          .select(_ownerColumns)
          .eq('id', id.trim())
          .maybeSingle();

      if (row == null) return null;
      return CattleListing.fromJson(row);
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
        fallback: 'Unable to load cattle details.',
      );
    } catch (error) {
      throw AppError('Unable to load cattle details.', cause: error);
    }
  }

  /// Fetches all cattle listings owned by the signed-in user across statuses.
  Future<List<CattleListing>> fetchMyListings() async {
    final client = _supabaseService.clientOrNull;
    final user = _supabaseService.currentUser;
    if (client == null || user == null) {
      return const <CattleListing>[];
    }

    try {
      final rows = await client
          .from('cow_listings')
          .select(_ownerColumns)
          .eq('seller_id', user.id)
          .order('created_at', ascending: false);

      return rows
          .whereType<Map<String, dynamic>>()
          .map(CattleListing.fromJson)
          .toList();
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
        fallback: 'Unable to load your listings.',
      );
    } catch (error) {
      throw AppError('Unable to load your listings.', cause: error);
    }
  }

  /// Fetches one listing owned by the current seller for editing.
  Future<CattleListing?> fetchEditableListing(String id) async {
    final client = _supabaseService.clientOrNull;
    final user = _supabaseService.currentUser;
    if (client == null || user == null || !_uuidPattern.hasMatch(id.trim())) {
      return null;
    }

    try {
      final row = await client
          .from('cow_listings')
          .select(_ownerColumns)
          .eq('id', id.trim())
          .eq('seller_id', user.id)
          .maybeSingle();

      if (row == null) return null;
      return CattleListing.fromJson(row);
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
        fallback: 'Unable to load listing for editing.',
      );
    } catch (error) {
      throw AppError('Unable to load listing for editing.', cause: error);
    }
  }

  /// Reads authorized seller contact via `public.seller_contact(target_listing)`.
  ///
  /// Returns `null` when the viewer is not the listing owner or an administrator.
  Future<SellerContact?> fetchSellerContact(String listingId) async {
    final client = _supabaseService.clientOrNull;
    final user = _supabaseService.currentUser;
    if (client == null ||
        user == null ||
        !_uuidPattern.hasMatch(listingId.trim())) {
      return null;
    }

    try {
      final data = await client.rpc<Object?>(
        'seller_contact',
        params: {'target_listing': listingId.trim()},
      );
      Map<String, dynamic>? row;
      if (data is List &&
          data.isNotEmpty &&
          data.first is Map<String, dynamic>) {
        row = data.first as Map<String, dynamic>;
      } else if (data is Map<String, dynamic>) {
        row = data;
      }

      final phone = (row?['phone_number'] as String?)?.trim() ?? '';
      if (phone.isEmpty) return null;
      final name = (row?['full_name'] as String?)?.trim() ?? '';
      return SellerContact(name: name, phone: phone);
    } catch (_) {
      return null;
    }
  }

  /// Creates a new cattle listing (`draft` or `pending`) and uploads any attached photos.
  Future<String> createListing({
    required CattleListingInput input,
    List<XFile> photos = const [],
    bool asDraft = false,
  }) async {
    final client = _supabaseService.requireClient;
    final user = client.auth.currentUser;
    if (user == null) {
      throw const AppError(
        'Sign in to create a cattle listing.',
        code: 'auth_required',
      );
    }

    final maxPhotos = await fetchMaxListingImages();
    final validationError = input.validate(
      totalPhotoCount: photos.length,
      maxPhotos: maxPhotos,
    );
    if (validationError != null) {
      throw AppError(validationError, code: 'validation_error');
    }

    final photoBytesList = await _preparePhotoBytes(photos);

    final targetStatus = asDraft ? 'draft' : 'pending';
    final String listingId;

    try {
      final inserted = await client
          .from('cow_listings')
          .insert({
            ...input.toDbFields(),
            'seller_id': user.id,
            'listing_status': targetStatus,
            'verification_status': 'pending',
          })
          .select('id')
          .single();

      listingId = inserted['id'] as String;
    } on PostgrestException catch (error) {
      if (error.code == '42501') {
        throw await _mapListingPermissionError(client, user.id, error);
      }
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
        fallback: 'Unable to save cattle listing.',
      );
    } catch (error) {
      throw AppError('Unable to save cattle listing.', cause: error);
    }

    await _uploadAndAttachImages(
      client: client,
      userId: user.id,
      listingId: listingId,
      preparedPhotos: photoBytesList,
      existingCount: 0,
    );

    return listingId;
  }

  Future<AppError> _mapListingPermissionError(
    SupabaseClient client,
    String userId,
    PostgrestException originalError,
  ) async {
    try {
      final profile = await client
          .from('profiles')
          .select('full_name,email,phone_number,district,city')
          .eq('id', userId)
          .maybeSingle();

      final hasFullName =
          (profile?['full_name'] as String?)?.trim().isNotEmpty ?? false;
      final hasEmail = ((profile?['email'] as String?)?.trim().length ?? 0) > 3;
      final hasPhone =
          (profile?['phone_number'] as String?)?.trim().isNotEmpty ?? false;
      final hasDistrict =
          (profile?['district'] as String?)?.trim().isNotEmpty ?? false;
      final hasCity = (profile?['city'] as String?)?.trim().isNotEmpty ?? false;

      if (!hasFullName || !hasEmail || !hasPhone || !hasDistrict || !hasCity) {
        return const AppError(
          'Complete your personal details (name, email, phone, district, and city) before publishing a listing.',
          code: 'profile_incomplete',
        );
      }
    } catch (_) {
      // Fall back to the backend policy error below.
    }
    return AppError.fromBackendMessage(
      originalError.message,
      code: originalError.code,
      cause: originalError,
      fallback: 'Unable to save cattle listing right now.',
    );
  }

  /// Updates an editable (`draft`, `pending`, or `rejected`) listing and syncs images.
  Future<void> updateListing({
    required String listingId,
    required CattleListingInput input,
    List<String> removedImageIds = const [],
    int keptImageCount = 0,
    List<XFile> newPhotos = const [],
    String targetStatus = 'pending',
  }) async {
    final client = _supabaseService.requireClient;
    final user = client.auth.currentUser;
    if (user == null) {
      throw const AppError(
        'Sign in to update your listing.',
        code: 'auth_required',
      );
    }
    if (!_uuidPattern.hasMatch(listingId.trim())) {
      throw const AppError('Invalid listing ID.', code: 'invalid_id');
    }

    final maxPhotos = await fetchMaxListingImages();
    final validationError = input.validate(
      totalPhotoCount: keptImageCount + newPhotos.length,
      maxPhotos: maxPhotos,
    );
    if (validationError != null) {
      throw AppError(validationError, code: 'validation_error');
    }

    final preparedPhotos = await _preparePhotoBytes(newPhotos);
    final payload = <String, dynamic>{
      ...input.toDbFields(),
      'listing_status': targetStatus,
    };
    if (targetStatus == 'pending') {
      payload['verification_status'] = 'pending';
      payload['rejection_reason'] = null;
    }

    try {
      final updatedRows = await client
          .from('cow_listings')
          .update(payload)
          .eq('id', listingId.trim())
          .eq('seller_id', user.id)
          .select('id');

      if (updatedRows.isEmpty) {
        throw const AppError(
          'This listing could not be updated. Approved or closed listings cannot be edited.',
          code: 'listing_update_denied',
        );
      }

      if (removedImageIds.isNotEmpty) {
        final existingImageRows = await client
            .from('cow_images')
            .select('image_url')
            .inFilter('id', removedImageIds)
            .eq('cow_listing_id', listingId.trim());

        final removablePaths = existingImageRows
            .whereType<Map<String, dynamic>>()
            .map((row) => row['image_url'] as String?)
            .whereType<String>()
            .map(
              (url) => extractOwnedListingStoragePath(
                url,
                userId: user.id,
                listingId: listingId.trim(),
              ),
            )
            .whereType<String>()
            .toSet()
            .toList();

        await client
            .from('cow_images')
            .delete()
            .inFilter('id', removedImageIds)
            .eq('cow_listing_id', listingId.trim());

        if (removablePaths.isNotEmpty) {
          await client.storage
              .from(cattleImagesBucket)
              .remove(removablePaths)
              .catchError((_) => const <FileObject>[]);
        }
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
      throw AppError('Unable to update cattle listing.', cause: error);
    }

    await _uploadAndAttachImages(
      client: client,
      userId: user.id,
      listingId: listingId.trim(),
      preparedPhotos: preparedPhotos,
      existingCount: keptImageCount,
    );
  }

  /// Updates the lifecycle status of an owned listing (`draft`, `pending`, `inactive`, etc.).
  Future<void> updateOwnListingStatus({
    required String listingId,
    required String nextStatus,
  }) async {
    final client = _supabaseService.requireClient;
    final user = client.auth.currentUser;
    if (user == null) {
      throw const AppError(
        'Sign in to manage listings.',
        code: 'auth_required',
      );
    }
    if (!_uuidPattern.hasMatch(listingId.trim())) {
      throw const AppError('Invalid listing ID.', code: 'invalid_id');
    }

    final payload = <String, dynamic>{'listing_status': nextStatus};
    if (nextStatus == 'pending') {
      payload['verification_status'] = 'pending';
      payload['rejection_reason'] = null;
    }

    try {
      final updatedRows = await client
          .from('cow_listings')
          .update(payload)
          .eq('id', listingId.trim())
          .eq('seller_id', user.id)
          .select('id');

      if (updatedRows.isEmpty) {
        throw const AppError(
          'This listing status cannot be updated under marketplace review rules.',
          code: 'listing_status_update_denied',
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
      throw AppError('Unable to update listing status.', cause: error);
    }
  }

  /// Removes an owned listing permanently (and cleans up its listing-scoped storage photos),
  /// or deactivates it (`inactive`) if financial transactions or moderation reports forbid hard deletion.
  Future<ListingRemovalOutcome> removeOwnListing(String listingId) async {
    final client = _supabaseService.requireClient;
    final user = client.auth.currentUser;
    if (user == null) {
      throw const AppError(
        'Sign in to manage your cattle listings.',
        code: 'auth_required',
      );
    }
    final cleanId = listingId.trim();
    if (!_uuidPattern.hasMatch(cleanId)) {
      throw const AppError('Invalid listing ID.', code: 'invalid_id');
    }

    try {
      final existing = await client
          .from('cow_listings')
          .select('id,seller_id,listing_status,cow_images(image_url)')
          .eq('id', cleanId)
          .eq('seller_id', user.id)
          .maybeSingle();

      if (existing == null) {
        throw const AppError(
          'This cattle listing was not found under your seller account.',
          code: 'listing_not_found',
        );
      }

      final currentStatus =
          (existing['listing_status'] as String?)?.toLowerCase().trim() ?? '';
      final imageUrls = (existing['cow_images'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map((row) => row['image_url'] as String?)
          .whereType<String>()
          .toList();

      bool hasTransactions = false;
      try {
        final txRows = await client
            .from('transactions')
            .select('id')
            .eq('listing_id', cleanId)
            .limit(1);
        hasTransactions = txRows.isNotEmpty;
      } catch (_) {
        // Defer cleanly to database foreign key & RLS checks below.
      }

      if (!hasTransactions) {
        bool deleted = false;
        try {
          final deletedRows = await client
              .from('cow_listings')
              .delete()
              .eq('id', cleanId)
              .eq('seller_id', user.id)
              .select('id');
          deleted = deletedRows.isNotEmpty;
        } on PostgrestException catch (error) {
          if (error.code != '23503' &&
              error.code != '42501' &&
              error.code != 'PGRST116') {
            throw AppError(
              AppError.normalizePostgrestMessage(error.message),
              code: error.code,
              cause: error,
            );
          }
        }

        if (deleted) {
          await _deleteOwnedListingStorageFolder(
            client: client,
            userId: user.id,
            listingId: cleanId,
            knownImageUrls: imageUrls,
          );
          return ListingRemovalOutcome.deleted;
        }
      }

      // Fall back to deactivating when transactions/reports prevent hard delete.
      if (currentStatus != 'sold' && currentStatus != 'inactive') {
        try {
          final archivedRows = await client
              .from('cow_listings')
              .update({'listing_status': 'inactive'})
              .eq('id', cleanId)
              .eq('seller_id', user.id)
              .select('id');

          if (archivedRows.isNotEmpty) {
            return ListingRemovalOutcome.deactivated;
          }
        } on PostgrestException catch (error) {
          if (error.code != '42501' && error.code != 'PGRST116') {
            throw AppError(
              AppError.normalizePostgrestMessage(error.message),
              code: error.code,
              cause: error,
            );
          }
        }
      }

      if (hasTransactions || currentStatus == 'sold') {
        throw const AppError(
          'Listings with completed sales or transaction history cannot be permanently deleted.',
          code: 'listing_has_transactions',
        );
      }

      throw const AppError(
        'This listing cannot be removed right now. Please try again later or contact Pasu support.',
        code: 'listing_delete_denied',
      );
    } on AppError {
      rethrow;
    } on PostgrestException catch (error) {
      throw AppError(
        AppError.normalizePostgrestMessage(error.message),
        code: error.code,
        cause: error,
      );
    } catch (error) {
      throw AppError('Unable to remove cattle listing.', cause: error);
    }
  }

  /// Extracts a Storage object path only when it belongs strictly to
  /// `{userId}/{listingId}/...` so shared seed photos are never deleted.
  static String? extractOwnedListingStoragePath(
    String imageUrl, {
    required String userId,
    required String listingId,
  }) {
    final uri = Uri.tryParse(imageUrl.trim());
    if (uri == null) return null;
    final cleanUser = userId.trim();
    final cleanListing = listingId.trim();
    if (cleanUser.isEmpty || cleanListing.isEmpty) return null;

    const marker = '/object/public/$cattleImagesBucket/';
    final decodedPath = Uri.decodeComponent(uri.path);
    final idx = decodedPath.indexOf(marker);
    if (idx < 0) return null;

    final objectPath = decodedPath.substring(idx + marker.length);
    final requiredPrefix = '$cleanUser/$cleanListing/';
    if (!objectPath.startsWith(requiredPrefix) ||
        objectPath.length <= requiredPrefix.length) {
      return null;
    }
    return objectPath;
  }

  Future<void> _deleteOwnedListingStorageFolder({
    required SupabaseClient client,
    required String userId,
    required String listingId,
    required List<String> knownImageUrls,
  }) async {
    final paths = <String>{};
    for (final url in knownImageUrls) {
      final extracted = extractOwnedListingStoragePath(
        url,
        userId: userId,
        listingId: listingId,
      );
      if (extracted != null) {
        paths.add(extracted);
      }
    }

    final folderPrefix = '$userId/$listingId';
    try {
      final listed = await client.storage
          .from(cattleImagesBucket)
          .list(path: folderPrefix);
      for (final file in listed) {
        if (file.name.trim().isNotEmpty) {
          paths.add('$folderPrefix/${file.name}');
        }
      }
    } catch (_) {
      // Best-effort folder sweep; rely on extracted paths if listing fails.
    }

    if (paths.isEmpty) return;
    await client.storage
        .from(cattleImagesBucket)
        .remove(paths.toList())
        .catchError((_) => const <FileObject>[]);
  }

  Future<List<({String name, String contentType, Uint8List bytes})>>
  _preparePhotoBytes(List<XFile> photos) async {
    final prepared = <({String name, String contentType, Uint8List bytes})>[];
    for (var i = 0; i < photos.length; i++) {
      final file = photos[i];
      final Uint8List bytes;
      try {
        bytes = await file.readAsBytes();
      } catch (error) {
        throw AppError('Unable to read photo "${file.name}".', cause: error);
      }
      if (bytes.isEmpty) {
        throw AppError('Photo "${file.name}" is empty.');
      }
      if (bytes.length > maxImageBytes) {
        throw AppError(
          'Photo "${file.name}" exceeds the 10 MB size limit.',
          code: 'image_too_large',
        );
      }
      final safeName = (file.name.isEmpty ? 'cattle_$i.jpg' : file.name)
          .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      prepared.add((
        name: safeName,
        contentType: _inferMimeType(file),
        bytes: bytes,
      ));
    }
    return prepared;
  }

  Future<void> _uploadAndAttachImages({
    required SupabaseClient client,
    required String userId,
    required String listingId,
    required List<({String name, String contentType, Uint8List bytes})>
    preparedPhotos,
    required int existingCount,
  }) async {
    if (preparedPhotos.isEmpty) return;

    final uploadedPaths = <String>[];
    final insertedImageIds = <String>[];
    try {
      final stamp = DateTime.now().millisecondsSinceEpoch;
      for (var index = 0; index < preparedPhotos.length; index++) {
        final photo = preparedPhotos[index];
        final storagePath = '$userId/$listingId/$stamp-$index-${photo.name}';
        await client.storage
            .from(cattleImagesBucket)
            .uploadBinary(
              storagePath,
              photo.bytes,
              fileOptions: FileOptions(
                contentType: photo.contentType,
                upsert: false,
              ),
            );
        uploadedPaths.add(storagePath);

        final publicUrl = client.storage
            .from(cattleImagesBucket)
            .getPublicUrl(storagePath);

        final insertedRow = await client
            .from('cow_images')
            .insert({
              'cow_listing_id': listingId,
              'image_url': publicUrl,
              'is_primary': existingCount == 0 && index == 0,
              'display_order': existingCount + index,
            })
            .select('id')
            .single();
        final imageId = insertedRow['id'] as String?;
        if (imageId != null) {
          insertedImageIds.add(imageId);
        }
      }
    } catch (error) {
      if (insertedImageIds.isNotEmpty) {
        try {
          await client
              .from('cow_images')
              .delete()
              .inFilter('id', insertedImageIds)
              .eq('cow_listing_id', listingId);
        } catch (_) {
          // Best-effort rollback of partial image records.
        }
      }
      if (uploadedPaths.isNotEmpty) {
        await client.storage
            .from(cattleImagesBucket)
            .remove(uploadedPaths)
            .catchError((_) => const <FileObject>[]);
      }
      throw ListingPhotoUploadError(
        'Listing details were saved, but uploading a cattle photo failed. Try submitting again to retry photo upload.',
        listingId: listingId,
        cause: error,
      );
    }
  }

  static String _inferMimeType(XFile file) {
    final mime = file.mimeType?.toLowerCase().trim();
    if (mime != null && mime.startsWith('image/')) {
      return mime;
    }
    final lower = file.name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}
