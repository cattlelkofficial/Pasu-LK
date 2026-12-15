import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pasu_mobile/app.dart';
import 'package:pasu_mobile/config/app_config.dart';
import 'package:pasu_mobile/models/app_notification.dart';
import 'package:pasu_mobile/models/auth_session_state.dart';
import 'package:pasu_mobile/models/cattle_filter.dart';
import 'package:pasu_mobile/models/cattle_listing.dart';
import 'package:pasu_mobile/models/chat_models.dart';
import 'package:pasu_mobile/models/farming_profile.dart';
import 'package:pasu_mobile/models/seller_enquiry.dart';
import 'package:pasu_mobile/models/seller_verification.dart';
import 'package:pasu_mobile/models/supabase_health_status.dart';
import 'package:pasu_mobile/models/user_profile.dart';
import 'package:pasu_mobile/providers/auth_provider.dart';
import 'package:pasu_mobile/providers/service_providers.dart';
import 'package:pasu_mobile/repositories/cattle_repository.dart';
import 'package:pasu_mobile/repositories/enquiries_repository.dart';
import 'package:pasu_mobile/repositories/favourites_repository.dart';
import 'package:pasu_mobile/repositories/health_repository.dart';
import 'package:pasu_mobile/repositories/messaging_repository.dart';
import 'package:pasu_mobile/repositories/notifications_repository.dart';
import 'package:pasu_mobile/repositories/verification_repository.dart';
import 'package:pasu_mobile/routing/app_router.dart';
import 'package:pasu_mobile/routing/app_routes.dart';
import 'package:pasu_mobile/services/local_storage_service.dart';
import 'package:pasu_mobile/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

SupabaseService _offlineSupabase() => SupabaseService(
  config: const AppConfig(
    supabaseUrl: '',
    supabaseAnonKey: '',
    appName: 'Pasu',
  ),
);

class _FakeAuthNotifier extends AuthNotifier {
  _FakeAuthNotifier(this.initialState);

  final AuthSessionState initialState;

  @override
  AuthSessionState build() => initialState;
}

class _FakeLocalStorageService extends LocalStorageService {
  String? _district;
  final List<String> _recentSearches = <String>[];
  bool _onboardingCompleted = true;

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> getPreferredDistrict() async => _district;

  @override
  Future<void> setPreferredDistrict(String? district) async {
    _district = district;
  }

  @override
  Future<List<String>> getRecentSearches() async => List.from(_recentSearches);

  @override
  Future<List<String>> addRecentSearch(String query) async {
    final cleaned = query.trim();
    if (cleaned.isNotEmpty) {
      _recentSearches.removeWhere(
        (e) => e.toLowerCase() == cleaned.toLowerCase(),
      );
      _recentSearches.insert(0, cleaned);
    }
    return List.from(_recentSearches);
  }

  @override
  Future<List<String>> removeRecentSearch(String query) async {
    _recentSearches.removeWhere(
      (e) => e.toLowerCase() == query.trim().toLowerCase(),
    );
    return List.from(_recentSearches);
  }

  @override
  Future<void> clearRecentSearches() async => _recentSearches.clear();

  @override
  Future<bool> hasCompletedOnboarding() async => _onboardingCompleted;

  @override
  Future<void> setOnboardingCompleted(bool completed) async {
    _onboardingCompleted = completed;
  }
}

class _FakeHealthRepository extends HealthRepository {
  _FakeHealthRepository({
    this.reachable = true,
    this.approvedCount = 2,
    this.errorMessage,
  }) : super(_offlineSupabase());

  final bool reachable;
  final int approvedCount;
  final String? errorMessage;

  @override
  Future<SupabaseHealthStatus> checkConnectivity() async =>
      SupabaseHealthStatus(
        isConfigured: true,
        host: 'pasu.lk',
        isReachable: reachable,
        hasActiveSession: false,
        checkedAt: DateTime(2026, 12, 15),
        approvedListingCount: approvedCount,
        supportEmail: 'hello@pasu.lk',
        maxListingImages: 6,
        errorMessage: errorMessage,
      );
}

class _StageFCattleRepository extends CattleRepository {
  _StageFCattleRepository(this.listings) : super(_offlineSupabase());

  final List<CattleListing> listings;
  final Set<String> forceDeactivateIds = <String>{};

  @override
  Future<int> fetchMaxListingImages() async => 6;

  @override
  Future<List<CattleListing>> fetchApprovedListings({
    CattleFilter filter = const CattleFilter(),
    int limit = 60,
  }) async {
    return filter
        .applyTo(listings.where((e) => e.listingStatus == 'approved').toList())
        .take(limit)
        .toList();
  }

  @override
  Future<CattleListing?> fetchListingById(String id) async {
    for (final item in listings) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Future<List<CattleListing>> fetchMyListings() async => List.from(listings);

  @override
  Future<SellerContact?> fetchSellerContact(String listingId) async {
    final item = await fetchListingById(listingId);
    if (item == null) return null;
    return SellerContact(name: item.sellerName, phone: '+94 77 123 4567');
  }

  @override
  Future<void> updateOwnListingStatus({
    required String listingId,
    required String nextStatus,
  }) async {
    final idx = listings.indexWhere((e) => e.id == listingId);
    if (idx != -1) {
      final current = listings[idx];
      listings[idx] = CattleListing(
        id: current.id,
        sellerId: current.sellerId,
        title: current.title,
        breed: current.breed,
        gender: current.gender,
        estimatedAgeMonths: current.estimatedAgeMonths,
        askingPriceLkr: current.askingPriceLkr,
        dailyYieldLiters: current.dailyYieldLiters,
        district: current.district,
        city: current.city,
        description: current.description,
        healthCondition: current.healthCondition,
        vaccinationStatus: current.vaccinationStatus,
        listingStatus: nextStatus,
        verificationStatus: current.verificationStatus,
        sellerName: current.sellerName,
        sellerVerified: current.sellerVerified,
      );
    }
  }

  @override
  Future<ListingRemovalOutcome> removeOwnListing(String listingId) async {
    if (forceDeactivateIds.contains(listingId)) {
      await updateOwnListingStatus(
        listingId: listingId,
        nextStatus: 'inactive',
      );
      return ListingRemovalOutcome.deactivated;
    }
    listings.removeWhere((e) => e.id == listingId);
    return ListingRemovalOutcome.deleted;
  }
}

class _StageFFavouritesRepository extends FavouritesRepository {
  _StageFFavouritesRepository(this.listings) : super(_offlineSupabase());

  final List<CattleListing> listings;
  final Set<String> savedIds = <String>{};

  @override
  Future<Set<String>> fetchSavedListingIds() async => Set.from(savedIds);

  @override
  Future<List<CattleListing>> fetchSavedListings() async =>
      listings.where((e) => savedIds.contains(e.id)).toList();

  @override
  Future<void> setFavourite({
    required String listingId,
    required bool save,
  }) async {
    if (save) {
      savedIds.add(listingId);
    } else {
      savedIds.remove(listingId);
    }
  }
}

class _StageFEnquiriesRepository extends EnquiriesRepository {
  _StageFEnquiriesRepository() : super(_offlineSupabase());

  final List<SellerEnquiry> _items = <SellerEnquiry>[];

  @override
  Future<List<SellerEnquiry>> fetchMyEnquiries() async => List.from(_items);
}

class _StageFVerificationRepository extends VerificationRepository {
  _StageFVerificationRepository() : super(_offlineSupabase());

  @override
  Future<SellerVerificationState> fetchMyVerificationState() async =>
      const SellerVerificationState(isVerified: true);
}

class _StageFMessagingRepository extends MessagingRepository {
  _StageFMessagingRepository(this.conversations, this.messagesByConv)
    : super(_offlineSupabase());

  final List<ChatConversation> conversations;
  final Map<String, List<ChatMessage>> messagesByConv;
  final List<String> sentBodies = <String>[];

  @override
  Future<List<ChatConversation>> listConversations() async =>
      List.from(conversations);

  @override
  Future<List<ChatMessage>> fetchMessages(String conversationId) async =>
      List.from(messagesByConv[conversationId] ?? const []);

  @override
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String body,
    XFile? attachment,
  }) async {
    final cleaned = body.trim();
    sentBodies.add(cleaned);
    final msg = ChatMessage(
      id: 'msg-${DateTime.now().microsecondsSinceEpoch}',
      conversationId: conversationId,
      senderId: 'seller-1',
      senderType: 'human',
      body: cleaned,
      sentAt: DateTime(2026, 12, 15, 10, 30),
    );
    messagesByConv.putIfAbsent(conversationId, () => []).add(msg);
    return msg;
  }

  @override
  Future<void> markMessagesRead(List<String> messageIds) async {}

  @override
  Future<void> updatePresence(String status) async {}

  @override
  Future<AiReplySettings> fetchAiReplySettings() async =>
      const AiReplySettings();

  @override
  RealtimeChannel? subscribeToConversation({
    required String conversationId,
    required ValueChanged<ChatMessage> onMessage,
    void Function(String userId, bool isTyping)? onTyping,
  }) => null;
}

class _StageFNotificationsRepository extends NotificationsRepository {
  _StageFNotificationsRepository() : super(_offlineSupabase());

  @override
  Future<List<AppNotification>> fetchNotifications() async => const [];
}

void main() {
  final sampleListings = <CattleListing>[
    const CattleListing(
      id: '11111111-1111-1111-1111-111111111111',
      sellerId: 'seller-1',
      title: 'Nanda',
      breed: 'Jersey Cross',
      gender: 'Female',
      estimatedAgeMonths: 48,
      askingPriceLkr: 385000,
      dailyYieldLiters: 15,
      district: 'Kandy',
      city: 'Gampola',
      description: 'Calm hand-milked Jersey cross settled on grass ration.',
      healthCondition: 'Excellent',
      vaccinationStatus: 'Up to date',
      listingStatus: 'approved',
      verificationStatus: 'verified',
      sellerName: 'Nive',
    ),
    const CattleListing(
      id: '22222222-2222-2222-2222-222222222222',
      sellerId: 'seller-1',
      title: 'Sudu Menike',
      breed: 'Friesian Cross',
      gender: 'Female',
      estimatedAgeMonths: 60,
      askingPriceLkr: 520000,
      dailyYieldLiters: 21,
      district: 'Nuwara Eliya',
      city: 'Ambewela',
      description: 'High-yielding dairy cow from up-country pasture.',
      healthCondition: 'Excellent',
      vaccinationStatus: 'Up to date',
      listingStatus: 'approved',
      verificationStatus: 'verified',
      sellerName: 'Nive',
    ),
  ];

  final signedInUser = User(
    id: 'seller-1',
    appMetadata: const {},
    userMetadata: const {},
    aud: 'authenticated',
    email: 'niknive7@gmail.com',
    createdAt: DateTime(2026, 12, 1).toIso8601String(),
  );

  final signedInAuthState = AuthSessionState(
    status: AuthStatus.authenticated,
    user: signedInUser,
    profile: const UserProfile(
      id: 'seller-1',
      fullName: 'Nive',
      phoneNumber: '+94 77 123 4567',
      email: 'niknive7@gmail.com',
      role: 'user',
      district: 'Kandy',
      city: 'Gampola',
      isVerified: true,
      farmingProfile: FarmingProfile(
        farmName: 'Kandy Green Dairy',
        primaryBreeds: ['Jersey Cross'],
        herdSize: 8,
        yearsExperience: 5,
      ),
    ),
  );

  testWidgets(
    'Stage F E2E: Home -> Explore -> Detail -> Profile Saved Navigation',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final cattleRepo = _StageFCattleRepository(List.from(sampleListings));
      final favsRepo = _StageFFavouritesRepository(cattleRepo.listings);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(
              () => _FakeAuthNotifier(
                const AuthSessionState(status: AuthStatus.unauthenticated),
              ),
            ),
            localStorageServiceProvider.overrideWithValue(
              _FakeLocalStorageService(),
            ),
            healthRepositoryProvider.overrideWithValue(
              _FakeHealthRepository(approvedCount: 2),
            ),
            cattleRepositoryProvider.overrideWithValue(cattleRepo),
            favouritesRepositoryProvider.overrideWithValue(favsRepo),
            enquiriesRepositoryProvider.overrideWithValue(
              _StageFEnquiriesRepository(),
            ),
            verificationRepositoryProvider.overrideWithValue(
              _StageFVerificationRepository(),
            ),
            messagingRepositoryProvider.overrideWithValue(
              _StageFMessagingRepository(const [], const {}),
            ),
            notificationsRepositoryProvider.overrideWithValue(
              _StageFNotificationsRepository(),
            ),
          ],
          child: const PasuApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Home displays live cattle and contains zero backend brand strings.
      expect(find.text('Nanda'), findsOneWidget);
      expect(find.text('Sudu Menike'), findsOneWidget);
      expect(find.textContaining('Supabase'), findsNothing);
      expect(find.textContaining('supabase.co'), findsNothing);

      // Navigate via bottom shell dock to Explore tab.
      await tester.tap(find.text('Explore'));
      await tester.pumpAndSettle();
      expect(find.text('Sudu Menike'), findsOneWidget);

      // Tap listing to open CattleListingDetailScreen.
      await tester.tap(find.text('Nanda').first);
      await tester.pumpAndSettle();
      expect(find.text('Jersey Cross'), findsWidgets);
      expect(find.text('Gampola, Kandy'), findsWidgets);

      // Pop back via system back gesture and inspect Profile -> Saved Cattle link (guest flow).
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Saved Cattle'), findsOneWidget);
    },
  );

  testWidgets(
    'Stage F E2E: Authenticated Seller Hub hides & deactivates listing + Messages send flow',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final listings = List<CattleListing>.from(sampleListings);
      final cattleRepo = _StageFCattleRepository(listings)
        ..forceDeactivateIds.add(sampleListings.first.id);
      final favsRepo = _StageFFavouritesRepository(listings);
      final messagingRepo = _StageFMessagingRepository(
        [
          ChatConversation(
            id: 'conv-stage-f',
            listingId: sampleListings.first.id,
            listingTitle: 'Nanda',
            listingPriceLkr: 385000,
            listingSellerId: 'seller-1',
            lastMessageAt: DateTime(2026, 12, 15, 9, 45),
            participants: const [
              ChatParticipant(
                userId: 'buyer-99',
                fullName: 'Kasun Perera',
                availabilityStatus: 'online',
              ),
            ],
            unreadCount: 1,
          ),
        ],
        {
          'conv-stage-f': [
            ChatMessage(
              id: 'm1',
              conversationId: 'conv-stage-f',
              senderId: 'buyer-99',
              senderType: 'human',
              body: 'Is Nanda still available for milking?',
              sentAt: DateTime(2026, 12, 15, 9, 45),
            ),
          ],
        },
      );

      final container = ProviderContainer(
        overrides: [
          authProvider.overrideWith(() => _FakeAuthNotifier(signedInAuthState)),
          localStorageServiceProvider.overrideWithValue(
            _FakeLocalStorageService(),
          ),
          healthRepositoryProvider.overrideWithValue(
            _FakeHealthRepository(
              reachable: false,
              errorMessage: 'Network request failed while connecting.',
            ),
          ),
          cattleRepositoryProvider.overrideWithValue(cattleRepo),
          favouritesRepositoryProvider.overrideWithValue(favsRepo),
          enquiriesRepositoryProvider.overrideWithValue(
            _StageFEnquiriesRepository(),
          ),
          verificationRepositoryProvider.overrideWithValue(
            _StageFVerificationRepository(),
          ),
          messagingRepositoryProvider.overrideWithValue(messagingRepo),
          notificationsRepositoryProvider.overrideWithValue(
            _StageFNotificationsRepository(),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: const PasuApp()),
      );
      await tester.pumpAndSettle();

      // Navigate to Seller Hub via GoRouter and test Hide + Hidden tab filtering.
      container.read(appRouterProvider).go(AppRoutes.sellerDashboard);
      await tester.pumpAndSettle();
      expect(find.text('Nanda'), findsOneWidget);
      expect(find.text('Sudu Menike'), findsOneWidget);

      await tester.tap(find.text('Hide').first);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Switch to Hidden filter chip tab and verify Nanda moves to Hidden.
      final hiddenChip = find.widgetWithText(ChoiceChip, 'Hidden');
      await tester.ensureVisible(hiddenChip);
      await tester.pumpAndSettle();
      await tester.tap(hiddenChip);
      await tester.pumpAndSettle();
      expect(find.text('Nanda'), findsOneWidget);

      // Remove second listing cleanly from All tab -> deleted.
      final allChip = find.widgetWithText(ChoiceChip, 'All');
      await tester.ensureVisible(allChip);
      await tester.pumpAndSettle();
      await tester.tap(allChip);
      await tester.pumpAndSettle();
      final removeButton = find.text('Remove').last;
      await tester.ensureVisible(removeButton);
      await tester.pumpAndSettle();
      await tester.tap(removeButton);
      await tester.pumpAndSettle();
      expect(find.text('Remove cattle listing?'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Remove'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sudu Menike'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Switch to Messages inbox via bottom dock and open thread.
      container.read(appRouterProvider).go(AppRoutes.messages);
      await tester.pumpAndSettle();
      expect(find.text('Kasun Perera'), findsOneWidget);
      await tester.tap(find.text('Kasun Perera'));
      await tester.pumpAndSettle();
      expect(
        find.text('Is Nanda still available for milking?'),
        findsOneWidget,
      );

      // Send reply and verify optimistic update + repo persistence.
      await tester.enterText(
        find.byType(TextField).last,
        'Yes, morning and evening milking records are ready.',
      );
      await tester.tap(find.byTooltip('Send message'));
      await tester.pumpAndSettle();
      expect(
        messagingRepo.sentBodies,
        contains('Yes, morning and evening milking records are ready.'),
      );
      expect(
        find.text('Yes, morning and evening milking records are ready.'),
        findsOneWidget,
      );
    },
  );
}
