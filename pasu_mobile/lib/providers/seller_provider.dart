import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../models/cattle_listing.dart';
import '../models/seller_enquiry.dart';
import '../models/seller_verification.dart';
import 'auth_provider.dart';
import 'communication_provider.dart';
import 'connectivity_provider.dart';
import 'marketplace_provider.dart';
import 'service_providers.dart';

/// Live listing details for `/cattle/:id`.
final listingDetailProvider = FutureProvider.family<CattleListing?, String>((
  ref,
  listingId,
) {
  return ref.watch(cattleRepositoryProvider).fetchListingById(listingId);
});

/// Editable listing details owned by the signed-in seller.
final editableListingProvider = FutureProvider.family<CattleListing?, String>((
  ref,
  listingId,
) {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return null;
  return ref.watch(cattleRepositoryProvider).fetchEditableListing(listingId);
});

/// Authorized seller phone contact via `public.seller_contact(target_listing)`.
final sellerContactProvider = FutureProvider.family<SellerContact?, String>((
  ref,
  listingId,
) {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return null;
  return ref.watch(cattleRepositoryProvider).fetchSellerContact(listingId);
});

/// Configured per-listing maximum image limit (`platform_setting`).
final maxListingImagesProvider = FutureProvider<int>((ref) {
  return ref.watch(cattleRepositoryProvider).fetchMaxListingImages();
});

/// All cattle listings owned by the active seller.
final myListingsProvider = FutureProvider<List<CattleListing>>((ref) {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return const <CattleListing>[];
  return ref.watch(cattleRepositoryProvider).fetchMyListings();
});

/// Buyer and seller enquiries linked to the active user.
final myEnquiriesProvider = FutureProvider<List<SellerEnquiry>>((ref) {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return const <SellerEnquiry>[];
  return ref.watch(enquiriesRepositoryProvider).fetchMyEnquiries();
});

/// Seller verification status & latest request.
final verificationStateProvider = FutureProvider<SellerVerificationState>((
  ref,
) {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) {
    return const SellerVerificationState(isVerified: false);
  }
  return ref.watch(verificationRepositoryProvider).fetchMyVerificationState();
});

void _invalidateListingMutations(
  void Function(ProviderOrFamily provider) invalidate, {
  String? listingId,
}) {
  invalidate(myListingsProvider);
  invalidate(homeListingsProvider);
  invalidate(exploreListingsProvider);
  invalidate(searchListingsProvider);
  invalidate(savedIdsProvider);
  invalidate(savedListingsProvider);
  invalidate(myEnquiriesProvider);
  invalidate(conversationsProvider);
  invalidate(connectivityProvider);
  if (listingId != null) {
    invalidate(listingDetailProvider(listingId));
    invalidate(editableListingProvider(listingId));
    invalidate(sellerContactProvider(listingId));
  }
}

/// Invalidates seller and public catalog feeds after listing changes.
void invalidateListingMutationProviders(WidgetRef ref, {String? listingId}) {
  _invalidateListingMutations(ref.invalidate, listingId: listingId);
}

/// Container-safe variant for async callbacks whose originating widget may unmount.
void invalidateListingMutationProvidersFromContainer(
  ProviderContainer container, {
  String? listingId,
}) {
  _invalidateListingMutations(container.invalidate, listingId: listingId);
}
