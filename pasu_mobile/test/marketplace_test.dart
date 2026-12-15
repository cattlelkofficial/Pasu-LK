import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pasu_mobile/components/cattle_filter_chip_strip.dart';
import 'package:pasu_mobile/config/app_config.dart';
import 'package:pasu_mobile/models/auth_session_state.dart';
import 'package:pasu_mobile/models/cattle_filter.dart';
import 'package:pasu_mobile/models/cattle_listing.dart';
import 'package:pasu_mobile/models/user_profile.dart';
import 'package:pasu_mobile/providers/auth_provider.dart';
import 'package:pasu_mobile/providers/service_providers.dart';
import 'package:pasu_mobile/repositories/cattle_repository.dart';
import 'package:pasu_mobile/repositories/favourites_repository.dart';
import 'package:pasu_mobile/screens/marketplace/explore_screen.dart';
import 'package:pasu_mobile/screens/marketplace/search_screen.dart';
import 'package:pasu_mobile/screens/saved/saved_screen.dart';
import 'package:pasu_mobile/services/local_storage_service.dart';
import 'package:pasu_mobile/services/supabase_service.dart';
import 'package:pasu_mobile/theme/pasu_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockCattleRepo extends CattleRepository {
  _MockCattleRepo(this.catalog)
    : super(
        SupabaseService(
          config: const AppConfig(
            supabaseUrl: '',
            supabaseAnonKey: '',
            appName: 'Pasu',
          ),
        ),
      );

  final List<CattleListing> catalog;

  @override
  Future<List<CattleListing>> fetchApprovedListings({
    CattleFilter filter = const CattleFilter(),
    int limit = 60,
  }) async {
    return filter.applyTo(catalog).take(limit).toList();
  }
}

class _MockFavouritesRepo extends FavouritesRepository {
  _MockFavouritesRepo(this.catalog, Set<String> initialSaved)
    : saved = Set<String>.from(initialSaved),
      super(
        SupabaseService(
          config: const AppConfig(
            supabaseUrl: '',
            supabaseAnonKey: '',
            appName: 'Pasu',
          ),
        ),
      );

  final List<CattleListing> catalog;
  final Set<String> saved;

  @override
  Future<Set<String>> fetchSavedListingIds() async => Set<String>.from(saved);

  @override
  Future<List<CattleListing>> fetchSavedListings() async =>
      catalog.where((item) => saved.contains(item.id)).toList();

  @override
  Future<void> setFavourite({
    required String listingId,
    required bool save,
  }) async {
    if (save) {
      saved.add(listingId);
    } else {
      saved.remove(listingId);
    }
  }
}

class _MockAuthNotifier extends AuthNotifier {
  _MockAuthNotifier(this.initialState);

  final AuthSessionState initialState;

  @override
  AuthSessionState build() => initialState;
}

class _InMemoryLocalStorageService extends LocalStorageService {
  final List<String> _searches = ['Jersey Cross', 'Kandy'];

  @override
  Future<List<String>> getRecentSearches() async =>
      List<String>.from(_searches);

  @override
  Future<List<String>> addRecentSearch(String query) async {
    final cleaned = query.trim();
    _searches
      ..removeWhere((e) => e.toLowerCase() == cleaned.toLowerCase())
      ..insert(0, cleaned);
    return List<String>.from(_searches);
  }

  @override
  Future<List<String>> removeRecentSearch(String query) async {
    _searches.removeWhere((e) => e.toLowerCase() == query.toLowerCase());
    return List<String>.from(_searches);
  }

  @override
  Future<void> clearRecentSearches() async {
    _searches.clear();
  }
}

void main() {
  final catalog = [
    CattleListing(
      id: '11111111-1111-1111-1111-111111111111',
      sellerId: 'seller-1',
      title: 'Jersey Cross Milker',
      breed: 'Jersey Cross',
      gender: 'Female',
      estimatedAgeMonths: 48,
      askingPriceLkr: 385000,
      dailyYieldLiters: 15,
      district: 'Kandy',
      city: 'Gampola',
      sellerName: 'Bandara Farm',
      sellerVerified: true,
      createdAt: DateTime(2026, 11, 25),
    ),
    CattleListing(
      id: '22222222-2222-2222-2222-222222222222',
      sellerId: 'seller-2',
      title: 'Sahiwal Stud Bull',
      breed: 'Sahiwal',
      gender: 'Male',
      estimatedAgeMonths: 36,
      askingPriceLkr: 440000,
      dailyYieldLiters: 0,
      district: 'Kurunegala',
      city: 'Kuliyapitiya',
      sellerName: 'Wayamba Cattle',
      sellerVerified: false,
      createdAt: DateTime(2026, 11, 26),
    ),
    CattleListing(
      id: '33333333-3333-3333-3333-333333333333',
      sellerId: 'seller-3',
      title: 'Friesian Cross Heifer',
      breed: 'Friesian Cross',
      gender: 'Female',
      estimatedAgeMonths: 24,
      askingPriceLkr: 295000,
      dailyYieldLiters: 18,
      district: 'Nuwara Eliya',
      city: 'Hatton',
      sellerName: 'Ambewela Herd',
      sellerVerified: true,
      createdAt: DateTime(2026, 11, 24),
    ),
  ];

  group('CattleFilter model', () {
    test('filters by district, breed, price, age, yield & sort accurately', () {
      const priceFilter = CattleFilter(
        gender: 'Female',
        minDailyYield: 14,
        sort: CattleSortOption.priceLowToHigh,
      );
      final res = priceFilter.applyTo(catalog);
      expect(res.map((e) => e.id).toList(), [
        '33333333-3333-3333-3333-333333333333',
        '11111111-1111-1111-1111-111111111111',
      ]);

      const verifiedDistrict = CattleFilter(
        district: 'Kandy',
        verifiedSellerOnly: true,
      );
      final kandy = verifiedDistrict.applyTo(catalog);
      expect(kandy.length, 1);
      expect(kandy.first.city, 'Gampola');
      expect(verifiedDistrict.activeFilterCount, 2);

      const yieldSort = CattleFilter(sort: CattleSortOption.highestYield);
      expect(yieldSort.applyTo(catalog).first.breed, 'Friesian Cross');
    });
  });

  group('Stage C Marketplace Screens', () {
    testWidgets('ExploreScreen renders grid, sorts, and opens filter sheet', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            cattleRepositoryProvider.overrideWithValue(
              _MockCattleRepo(catalog),
            ),
          ],
          child: MaterialApp(
            theme: PasuTheme.light(),
            home: const ExploreScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Explore'), findsOneWidget);
      expect(find.text('Jersey Cross Milker'), findsOneWidget);
      expect(find.text('Sahiwal Stud Bull'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Friesian Cross Heifer'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Friesian Cross Heifer'), findsOneWidget);

      final breedChip = find.descendant(
        of: find.byType(CattleBreedChipStrip),
        matching: find.text('Sahiwal'),
      );
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 600));
      await tester.pumpAndSettle();
      await tester.ensureVisible(breedChip);
      await tester.pumpAndSettle();

      await tester.tap(breedChip);
      await tester.pumpAndSettle();
      expect(find.text('Sahiwal Stud Bull'), findsOneWidget);
      expect(find.text('Jersey Cross Milker'), findsNothing);

      final sortStripScrollable = find
          .ancestor(of: find.text('Newest'), matching: find.byType(Scrollable))
          .first;
      await tester.scrollUntilVisible(
        find.text('Reset'),
        150,
        scrollable: sortStripScrollable,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Filters'));
      await tester.pumpAndSettle();
      expect(find.text('Apply Filters'), findsOneWidget);
    });

    testWidgets('SearchScreen shows recent searches and filters catalog live', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localStorageServiceProvider.overrideWithValue(
              _InMemoryLocalStorageService(),
            ),
            cattleRepositoryProvider.overrideWithValue(
              _MockCattleRepo(catalog),
            ),
          ],
          child: MaterialApp(
            theme: PasuTheme.light(),
            home: const SearchScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Recent Searches'), findsOneWidget);
      expect(find.text('Kandy'), findsNWidgets(2)); // Recent + Dairy Districts

      await tester.tap(find.text('Kandy').first);
      await tester.pumpAndSettle();

      expect(find.text('1 Results'), findsOneWidget);
      expect(find.text('Jersey Cross Milker'), findsOneWidget);
    });

    testWidgets(
      'SavedScreen displays bookmarked listings and removes saved item',
      (tester) async {
        final mockUser = User(
          id: 'user-1',
          appMetadata: const {},
          userMetadata: const {},
          aud: 'authenticated',
          email: 'buyer@pasu.lk',
          createdAt: DateTime(2026, 11, 1).toIso8601String(),
        );
        final favRepo = _MockFavouritesRepo(catalog, {
          '11111111-1111-1111-1111-111111111111',
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(
                () => _MockAuthNotifier(
                  AuthSessionState(
                    status: AuthStatus.authenticated,
                    user: mockUser,
                    profile: const UserProfile(
                      id: 'user-1',
                      fullName: 'Test Buyer',
                      phoneNumber: '+94771234567',
                      email: 'buyer@pasu.lk',
                      role: 'user',
                      district: 'Kandy',
                      city: 'Kandy',
                    ),
                  ),
                ),
              ),
              favouritesRepositoryProvider.overrideWithValue(favRepo),
            ],
            child: MaterialApp(
              theme: PasuTheme.light(),
              home: const SavedScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Jersey Cross Milker'), findsOneWidget);
        expect(find.text('Sahiwal Stud Bull'), findsNothing);

        await tester.tap(find.byIcon(Icons.bookmark_rounded));
        await tester.pumpAndSettle();
        expect(find.text('No saved cattle yet'), findsOneWidget);
        expect(favRepo.saved, isEmpty);
      },
    );
  });
}
