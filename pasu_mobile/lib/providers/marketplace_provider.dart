import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_error.dart';
import '../models/cattle_filter.dart';
import '../models/cattle_listing.dart';
import 'auth_provider.dart';
import 'service_providers.dart';

/// Shared state controller for marketplace filter specs (`homeFilterProvider`, `exploreFilterProvider`).
class CattleFilterNotifier extends Notifier<CattleFilter> {
  CattleFilterNotifier({this.persistDistrict = false});

  final bool persistDistrict;

  @override
  CattleFilter build() {
    if (persistDistrict) {
      Future.microtask(_restoreSavedDistrict);
    }
    return const CattleFilter();
  }

  Future<void> _restoreSavedDistrict() async {
    try {
      final saved = await ref
          .read(localStorageServiceProvider)
          .getPreferredDistrict();
      if (saved != null &&
          saved.trim().isNotEmpty &&
          state.district == 'All Districts') {
        state = state.copyWith(district: saved.trim());
      }
    } catch (_) {
      // Ignore missing platform storage in unit tests.
    }
  }

  void setFilter(CattleFilter next) {
    state = next;
    if (persistDistrict) {
      _saveDistrictPreference(next.district);
    }
  }

  void setQuery(String query) {
    state = state.copyWith(query: query);
  }

  void setBreed(String breed) {
    state = state.copyWith(breed: breed);
  }

  void setDistrict(String district) {
    state = state.copyWith(district: district);
    if (persistDistrict) {
      _saveDistrictPreference(district);
    }
  }

  void setSort(CattleSortOption sort) {
    state = state.copyWith(sort: sort);
  }

  void resetAll() {
    state = const CattleFilter();
    if (persistDistrict) {
      _saveDistrictPreference(null);
    }
  }

  Future<void> _saveDistrictPreference(String? district) async {
    try {
      final value = (district == null || district == 'All Districts')
          ? null
          : district;
      await ref.read(localStorageServiceProvider).setPreferredDistrict(value);
    } catch (_) {
      // Ignore missing platform storage in unit tests.
    }
  }
}

final homeFilterProvider = NotifierProvider<CattleFilterNotifier, CattleFilter>(
  () => CattleFilterNotifier(persistDistrict: true),
);

final exploreFilterProvider =
    NotifierProvider<CattleFilterNotifier, CattleFilter>(
      () => CattleFilterNotifier(),
    );

final searchFilterProvider =
    NotifierProvider<CattleFilterNotifier, CattleFilter>(
      () => CattleFilterNotifier(),
    );

/// Live approved cattle feed for the Home dashboard.
final homeListingsProvider = FutureProvider<List<CattleListing>>((ref) {
  final filter = ref.watch(homeFilterProvider);
  return ref
      .watch(cattleRepositoryProvider)
      .fetchApprovedListings(filter: filter, limit: 24);
});

/// Live approved cattle catalog for the Explore tab.
final exploreListingsProvider = FutureProvider<List<CattleListing>>((ref) {
  final filter = ref.watch(exploreFilterProvider);
  return ref
      .watch(cattleRepositoryProvider)
      .fetchApprovedListings(filter: filter, limit: 60);
});

/// Live approved cattle search results for the dedicated Search screen.
final searchListingsProvider = FutureProvider<List<CattleListing>>((ref) {
  final filter = ref.watch(searchFilterProvider);
  return ref
      .watch(cattleRepositoryProvider)
      .fetchApprovedListings(filter: filter, limit: 60);
});

/// Synchronized saved listing IDs backed by `public.favourites`.
final savedIdsProvider = AsyncNotifierProvider<SavedIdsNotifier, Set<String>>(
  SavedIdsNotifier.new,
);

class SavedIdsNotifier extends AsyncNotifier<Set<String>> {
  @override
  FutureOr<Set<String>> build() {
    final userId = ref.watch(authProvider.select((s) => s.user?.id));
    if (userId == null) return const <String>{};
    return ref.watch(favouritesRepositoryProvider).fetchSavedListingIds();
  }

  /// Toggles bookmark state for [listingId], returning the resulting saved flag.
  Future<bool> toggleFavourite(String listingId) async {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated) {
      throw const AppError(
        'Sign in to save cattle listings.',
        code: 'auth_required',
      );
    }

    final previous = state.asData?.value ?? const <String>{};
    final willSave = !previous.contains(listingId);

    await ref
        .read(favouritesRepositoryProvider)
        .setFavourite(listingId: listingId, save: willSave);

    final next = Set<String>.from(previous);
    if (willSave) {
      next.add(listingId);
    } else {
      next.remove(listingId);
    }
    state = AsyncData(next);
    return willSave;
  }
}

/// Full saved cattle listings ordered newest-saved-first.
final savedListingsProvider = FutureProvider<List<CattleListing>>((ref) {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return const <CattleListing>[];
  ref.watch(savedIdsProvider);
  return ref.watch(favouritesRepositoryProvider).fetchSavedListings();
});

/// Recent local search terms persisted in SharedPreferences.
final recentSearchesProvider =
    AsyncNotifierProvider<RecentSearchesNotifier, List<String>>(
      RecentSearchesNotifier.new,
    );

class RecentSearchesNotifier extends AsyncNotifier<List<String>> {
  @override
  FutureOr<List<String>> build() async {
    try {
      return await ref.watch(localStorageServiceProvider).getRecentSearches();
    } catch (_) {
      return const <String>[];
    }
  }

  Future<void> addSearch(String query) async {
    final cleaned = query.trim();
    if (cleaned.isEmpty) return;
    try {
      final updated = await ref
          .read(localStorageServiceProvider)
          .addRecentSearch(cleaned);
      state = AsyncData(updated);
    } catch (_) {
      // Ignore persistence failures when platform storage is unavailable.
    }
  }

  Future<void> removeSearch(String query) async {
    try {
      final updated = await ref
          .read(localStorageServiceProvider)
          .removeRecentSearch(query);
      state = AsyncData(updated);
    } catch (_) {
      // Ignore persistence failures when platform storage is unavailable.
    }
  }

  Future<void> clearAll() async {
    try {
      await ref.read(localStorageServiceProvider).clearRecentSearches();
      state = const AsyncData(<String>[]);
    } catch (_) {
      // Ignore persistence failures when platform storage is unavailable.
    }
  }
}
