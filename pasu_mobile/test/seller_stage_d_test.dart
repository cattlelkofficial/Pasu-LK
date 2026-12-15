import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pasu_mobile/config/app_config.dart';
import 'package:pasu_mobile/models/auth_session_state.dart';
import 'package:pasu_mobile/models/cattle_filter.dart';
import 'package:pasu_mobile/models/cattle_listing.dart';
import 'package:pasu_mobile/models/farming_profile.dart';
import 'package:pasu_mobile/models/seller_enquiry.dart';
import 'package:pasu_mobile/models/seller_verification.dart';
import 'package:pasu_mobile/models/user_profile.dart';
import 'package:pasu_mobile/providers/auth_provider.dart';
import 'package:pasu_mobile/providers/service_providers.dart';
import 'package:pasu_mobile/repositories/cattle_repository.dart';
import 'package:pasu_mobile/repositories/enquiries_repository.dart';
import 'package:pasu_mobile/repositories/favourites_repository.dart';
import 'package:pasu_mobile/repositories/verification_repository.dart';
import 'package:pasu_mobile/screens/marketplace/listing_detail_screen.dart';
import 'package:pasu_mobile/screens/seller/create_edit_listing_screen.dart';
import 'package:pasu_mobile/screens/seller/seller_enquiries_screen.dart';
import 'package:pasu_mobile/screens/seller/seller_hub_screen.dart';
import 'package:pasu_mobile/services/supabase_service.dart';
import 'package:pasu_mobile/theme/pasu_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _StageDCattleRepo extends CattleRepository {
  _StageDCattleRepo(this.items, {this.sellerContact})
    : super(
        SupabaseService(
          config: const AppConfig(
            supabaseUrl: '',
            supabaseAnonKey: '',
            appName: 'Pasu',
          ),
        ),
      );

  final List<CattleListing> items;
  final SellerContact? sellerContact;
  CattleListingInput? createdInput;
  bool? createdAsDraft;
  String? updatedListingId;
  String? updatedStatusId;
  String? updatedStatusValue;

  @override
  Future<int> fetchMaxListingImages() async => 6;

  @override
  Future<List<CattleListing>> fetchApprovedListings({
    CattleFilter filter = const CattleFilter(),
    int limit = 60,
  }) async {
    return filter
        .applyTo(items.where((e) => e.listingStatus == 'approved').toList())
        .take(limit)
        .toList();
  }

  @override
  Future<CattleListing?> fetchListingById(String id) async {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Future<List<CattleListing>> fetchMyListings() async => List.from(items);

  @override
  Future<CattleListing?> fetchEditableListing(String id) async =>
      fetchListingById(id);

  @override
  Future<SellerContact?> fetchSellerContact(String listingId) async =>
      sellerContact;

  @override
  Future<String> createListing({
    required CattleListingInput input,
    List<XFile> photos = const [],
    bool asDraft = false,
  }) async {
    createdInput = input;
    createdAsDraft = asDraft;
    return '99999999-9999-9999-9999-999999999999';
  }

  @override
  Future<void> updateListing({
    required String listingId,
    required CattleListingInput input,
    List<String> removedImageIds = const [],
    int keptImageCount = 0,
    List<XFile> newPhotos = const [],
    String targetStatus = 'pending',
  }) async {
    updatedListingId = listingId;
    createdInput = input;
    updatedStatusValue = targetStatus;
  }

  ListingRemovalOutcome removeOutcome = ListingRemovalOutcome.deleted;
  String? removedListingId;

  @override
  Future<void> updateOwnListingStatus({
    required String listingId,
    required String nextStatus,
  }) async {
    updatedStatusId = listingId;
    updatedStatusValue = nextStatus;
  }

  @override
  Future<ListingRemovalOutcome> removeOwnListing(String listingId) async {
    removedListingId = listingId;
    return removeOutcome;
  }
}

class _StageDFavouritesRepo extends FavouritesRepository {
  _StageDFavouritesRepo()
    : super(
        SupabaseService(
          config: const AppConfig(
            supabaseUrl: '',
            supabaseAnonKey: '',
            appName: 'Pasu',
          ),
        ),
      );

  @override
  Future<Set<String>> fetchSavedListingIds() async => const <String>{};
}

class _StageDEnquiriesRepo extends EnquiriesRepository {
  _StageDEnquiriesRepo(this.rows)
    : super(
        SupabaseService(
          config: const AppConfig(
            supabaseUrl: '',
            supabaseAnonKey: '',
            appName: 'Pasu',
          ),
        ),
      );

  final List<SellerEnquiry> rows;
  String? sentMessage;
  String? updatedEnquiryId;
  String? updatedStatus;

  @override
  Future<List<SellerEnquiry>> fetchMyEnquiries() async => List.from(rows);

  @override
  Future<void> createEnquiry({
    required String listingId,
    required String sellerId,
    required String message,
  }) async {
    sentMessage = message;
  }

  @override
  Future<void> updateEnquiryStatus({
    required String enquiryId,
    required String status,
  }) async {
    updatedEnquiryId = enquiryId;
    updatedStatus = status;
  }
}

class _StageDVerificationRepo extends VerificationRepository {
  _StageDVerificationRepo(this.state)
    : super(
        SupabaseService(
          config: const AppConfig(
            supabaseUrl: '',
            supabaseAnonKey: '',
            appName: 'Pasu',
          ),
        ),
      );

  final SellerVerificationState state;
  String? submittedNote;

  @override
  Future<SellerVerificationState> fetchMyVerificationState() async => state;

  @override
  Future<String> requestVerification({String? note}) async {
    submittedNote = note;
    return 'req-1';
  }
}

class _TestAuthNotifier extends AuthNotifier {
  _TestAuthNotifier(this.initialState);

  final AuthSessionState initialState;

  @override
  AuthSessionState build() => initialState;
}

void main() {
  const sellerId = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
  const buyerId = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb';
  const approvedId = '11111111-1111-1111-1111-111111111111';
  const rejectedId = '22222222-2222-2222-2222-222222222222';

  final sampleCatalog = [
    const CattleListing(
      id: approvedId,
      sellerId: sellerId,
      title: 'Nanda Milker',
      breed: 'Jersey Cross',
      gender: 'Female',
      estimatedAgeMonths: 48,
      askingPriceLkr: 385000,
      dailyYieldLiters: 15,
      morningYieldLiters: 8,
      eveningYieldLiters: 7,
      district: 'Kandy',
      city: 'Gampola',
      description: 'Calm hand-milked Jersey cross.',
      healthCondition: 'Excellent',
      vaccinationStatus: 'Up to date',
      pregnancyStatus: 'Not pregnant',
      veterinaryInspectionStatus: 'Approved',
      listingStatus: 'approved',
      sellerName: 'Nimal Perera',
      sellerVerified: true,
    ),
    const CattleListing(
      id: rejectedId,
      sellerId: sellerId,
      title: 'Wayamba Bull',
      breed: 'Sahiwal',
      gender: 'Male',
      estimatedAgeMonths: 36,
      askingPriceLkr: 420000,
      dailyYieldLiters: 0,
      district: 'Kurunegala',
      city: 'Narammala',
      description: 'Breeding stud bull.',
      healthCondition: 'Good',
      vaccinationStatus: 'Up to date',
      pregnancyStatus: 'Not applicable',
      listingStatus: 'rejected',
      rejectionReason: 'Please add clearer daytime side photos.',
      sellerName: 'Nimal Perera',
      sellerVerified: true,
    ),
  ];

  final sampleEnquiries = [
    SellerEnquiry(
      id: 'e1',
      buyerId: buyerId,
      sellerId: sellerId,
      listingId: approvedId,
      message: 'Is Nanda available for a morning visit tomorrow?',
      enquiryStatus: 'open',
      createdAt: DateTime(2026, 11, 25),
      listingTitle: 'Nanda Milker',
      listingPriceLkr: 385000,
      listingDistrict: 'Kandy',
      listingCity: 'Gampola',
      buyerName: 'Kasun Silva',
      sellerName: 'Nimal Perera',
      viewerId: sellerId,
    ),
  ];

  User buildUser(String id, String email) => User(
    id: id,
    appMetadata: const {},
    userMetadata: const {},
    aud: 'authenticated',
    email: email,
    createdAt: DateTime(2026, 11, 1).toIso8601String(),
  );

  UserProfile buildProfile(String id, String name) => UserProfile(
    id: id,
    fullName: name,
    phoneNumber: '+94771234567',
    email: 'user@pasu.lk',
    role: 'user',
    district: 'Kandy',
    city: 'Gampola',
    isVerified: true,
    farmingProfile: const FarmingProfile(
      farmName: 'Kandy Highland Farm',
      farmingType: 'Dairy',
      herdSize: 12,
      yearsExperience: 7,
      primaryBreeds: ['Jersey Cross'],
    ),
  );

  group('Stage D Models', () {
    test('CattleListingInput validates constraints and serializes fields', () {
      const invalid = CattleListingInput(
        title: 'A',
        breed: 'Jersey Cross',
        gender: 'Female',
        estimatedAgeMonths: 48,
        askingPriceLkr: 350000,
        dailyYieldLiters: 14,
        district: 'Kandy',
        city: 'Gampola',
        description: '',
        healthCondition: 'Excellent',
        vaccinationStatus: 'Up to date',
        pregnancyStatus: 'Not applicable',
      );
      expect(invalid.validate(totalPhotoCount: 0), isNotNull);

      const valid = CattleListingInput(
        title: 'Nanda Milker',
        breed: 'Jersey Cross',
        gender: 'Female',
        estimatedAgeMonths: 48,
        askingPriceLkr: 385000,
        dailyYieldLiters: 15,
        morningYieldLiters: 8,
        eveningYieldLiters: 7,
        district: 'Kandy',
        city: 'Gampola',
        description: 'Calm milker',
        healthCondition: 'Excellent',
        vaccinationStatus: 'Up to date',
        pregnancyStatus: 'Not pregnant',
      );
      expect(valid.validate(totalPhotoCount: 2, maxPhotos: 6), isNull);
      final map = valid.toDbFields();
      expect(map['title'], 'Nanda Milker');
      expect(map['asking_price_lkr'], 385000);
      expect(map['estimated_age_months'], 48);
    });

    test('SellerVerificationRequest parses note documents cleanly', () {
      final req = SellerVerificationRequest.fromJson({
        'id': 'vr-1',
        'user_id': sellerId,
        'status': 'pending',
        'documents': {'note': 'Dairy cooperative registration #44'},
        'created_at': '2026-11-27T10:00:00Z',
      });
      expect(req.isPending, isTrue);
      expect(req.note, 'Dairy cooperative registration #44');
    });
  });

  group('Stage D Screens', () {
    testWidgets(
      'CattleListingDetailScreen shows full specs for buyer and sends enquiry',
      (tester) async {
        final cattleRepo = _StageDCattleRepo(sampleCatalog);
        final enquiriesRepo = _StageDEnquiriesRepo(sampleEnquiries);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(
                () => _TestAuthNotifier(
                  AuthSessionState(
                    status: AuthStatus.authenticated,
                    user: buildUser(buyerId, 'buyer@pasu.lk'),
                    profile: buildProfile(buyerId, 'Kasun Silva'),
                  ),
                ),
              ),
              cattleRepositoryProvider.overrideWithValue(cattleRepo),
              favouritesRepositoryProvider.overrideWithValue(
                _StageDFavouritesRepo(),
              ),
              enquiriesRepositoryProvider.overrideWithValue(enquiriesRepo),
            ],
            child: MaterialApp(
              theme: PasuTheme.light(),
              home: const CattleListingDetailScreen(listingId: approvedId),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Nanda Milker'), findsOneWidget);
        expect(find.text('LKR 385,000'), findsOneWidget);
        expect(find.text('Livestock & Health Profile'), findsOneWidget);
        expect(find.text('8.0 L / 7.0 L'), findsOneWidget);
        expect(find.text('Nimal Perera'), findsOneWidget);
        expect(find.text('Send Enquiry'), findsOneWidget);

        await tester.tap(find.text('Send Enquiry').first);
        await tester.pumpAndSettle();

        expect(find.text('Message to seller'), findsOneWidget);
        await tester.enterText(
          find.byType(TextField),
          'Can I visit tomorrow at 9 AM?',
        );
        await tester.tap(find.text('Send Enquiry').last);
        await tester.pumpAndSettle();

        expect(enquiriesRepo.sentMessage, 'Can I visit tomorrow at 9 AM?');
      },
    );

    testWidgets(
      'CattleListingDetailScreen shows owner rejection feedback and phone contact',
      (tester) async {
        final cattleRepo = _StageDCattleRepo(
          sampleCatalog,
          sellerContact: const SellerContact(
            name: 'Nimal Perera',
            phone: '+94 77 123 4567',
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(
                () => _TestAuthNotifier(
                  AuthSessionState(
                    status: AuthStatus.authenticated,
                    user: buildUser(sellerId, 'seller@pasu.lk'),
                    profile: buildProfile(sellerId, 'Nimal Perera'),
                  ),
                ),
              ),
              cattleRepositoryProvider.overrideWithValue(cattleRepo),
              favouritesRepositoryProvider.overrideWithValue(
                _StageDFavouritesRepo(),
              ),
            ],
            child: MaterialApp(
              theme: PasuTheme.light(),
              home: const CattleListingDetailScreen(listingId: rejectedId),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Review feedback'), findsOneWidget);
        expect(
          find.text('Please add clearer daytime side photos.'),
          findsOneWidget,
        );
        expect(find.text('+94 77 123 4567'), findsOneWidget);
        expect(find.text('Edit Listing'), findsOneWidget);
        expect(find.text('Seller Hub'), findsOneWidget);
      },
    );

    testWidgets('SellerHubScreen displays metrics, verification & filters', (
      tester,
    ) async {
      final cattleRepo = _StageDCattleRepo(sampleCatalog);
      final enquiriesRepo = _StageDEnquiriesRepo(sampleEnquiries);
      final verificationRepo = _StageDVerificationRepo(
        const SellerVerificationState(isVerified: false),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(
              () => _TestAuthNotifier(
                AuthSessionState(
                  status: AuthStatus.authenticated,
                  user: buildUser(sellerId, 'seller@pasu.lk'),
                  profile: buildProfile(sellerId, 'Nimal Perera'),
                ),
              ),
            ),
            cattleRepositoryProvider.overrideWithValue(cattleRepo),
            enquiriesRepositoryProvider.overrideWithValue(enquiriesRepo),
            verificationRepositoryProvider.overrideWithValue(verificationRepo),
          ],
          child: MaterialApp(
            theme: PasuTheme.light(),
            home: const SellerHubScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Seller Hub'), findsOneWidget);
      expect(find.text('Unverified Seller'), findsOneWidget);
      expect(find.text('Nanda Milker'), findsOneWidget);
      expect(find.text('Wayamba Bull'), findsOneWidget);

      await tester.tap(find.text('Needs edits').first);
      await tester.pumpAndSettle();

      expect(find.text('Wayamba Bull'), findsOneWidget);
      expect(find.text('Nanda Milker'), findsNothing);

      await tester.tap(find.text('Submit review'));
      await tester.pumpAndSettle();
      expect(cattleRepo.updatedStatusId, rejectedId);
      expect(cattleRepo.updatedStatusValue, 'pending');
    });

    testWidgets('CreateEditListingScreen creates listing via repository', (
      tester,
    ) async {
      final cattleRepo = _StageDCattleRepo(sampleCatalog);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(
              () => _TestAuthNotifier(
                AuthSessionState(
                  status: AuthStatus.authenticated,
                  user: buildUser(sellerId, 'seller@pasu.lk'),
                  profile: buildProfile(sellerId, 'Nimal Perera'),
                ),
              ),
            ),
            cattleRepositoryProvider.overrideWithValue(cattleRepo),
          ],
          child: MaterialApp(
            theme: PasuTheme.light(),
            home: const CreateEditListingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Create Cattle Listing'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Listing title'),
        'Sudu Menike Dairy Cow',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Asking price (LKR)'),
        '450000',
      );
      await tester.tap(find.text('Save Draft'));
      await tester.pumpAndSettle();

      expect(cattleRepo.createdInput?.title, 'Sudu Menike Dairy Cow');
      expect(cattleRepo.createdInput?.askingPriceLkr, 450000);
      expect(cattleRepo.createdAsDraft, isTrue);
    });

    testWidgets('SellerEnquiriesScreen filters and marks enquiry replied', (
      tester,
    ) async {
      final enquiriesRepo = _StageDEnquiriesRepo(sampleEnquiries);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(
              () => _TestAuthNotifier(
                AuthSessionState(
                  status: AuthStatus.authenticated,
                  user: buildUser(sellerId, 'seller@pasu.lk'),
                  profile: buildProfile(sellerId, 'Nimal Perera'),
                ),
              ),
            ),
            enquiriesRepositoryProvider.overrideWithValue(enquiriesRepo),
          ],
          child: MaterialApp(
            theme: PasuTheme.light(),
            home: const SellerEnquiriesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nanda Milker'), findsOneWidget);
      expect(
        find.text('Is Nanda available for a morning visit tomorrow?'),
        findsOneWidget,
      );

      await tester.tap(find.text('Sent'));
      await tester.pumpAndSettle();
      expect(find.text('No matching enquiries'), findsOneWidget);

      await tester.tap(find.text('Received'));
      await tester.pumpAndSettle();
      expect(find.text('Nanda Milker'), findsOneWidget);

      await tester.tap(find.text('Mark replied'));
      await tester.pumpAndSettle();
      expect(enquiriesRepo.updatedEnquiryId, 'e1');
      expect(enquiriesRepo.updatedStatus, 'replied');
    });
  });

  group('Seller listing removal', () {
    test('extractOwnedListingStoragePath isolates listing folder and protects seed assets', () {
      final ownedUrl =
          'https://rbjzbvzgpolmdmdpjgki.supabase.co/storage/v1/object/public/${CattleRepository.cattleImagesBucket}/$sellerId/$approvedId/1734192000-0-cow.jpg';
      final seedUrl =
          'https://rbjzbvzgpolmdmdpjgki.supabase.co/storage/v1/object/public/${CattleRepository.cattleImagesBucket}/$sellerId/seed-jersey-barn.jpg';
      final otherListingUrl =
          'https://rbjzbvzgpolmdmdpjgki.supabase.co/storage/v1/object/public/${CattleRepository.cattleImagesBucket}/$sellerId/$rejectedId/1734192000-0-bull.jpg';
      final wrongBucketUrl =
          'https://rbjzbvzgpolmdmdpjgki.supabase.co/storage/v1/object/public/other-bucket/$sellerId/$approvedId/1734192000-0-cow.jpg';

      expect(
        CattleRepository.extractOwnedListingStoragePath(
          ownedUrl,
          userId: sellerId,
          listingId: approvedId,
        ),
        '$sellerId/$approvedId/1734192000-0-cow.jpg',
      );
      expect(
        CattleRepository.extractOwnedListingStoragePath(
          seedUrl,
          userId: sellerId,
          listingId: approvedId,
        ),
        isNull,
      );
      expect(
        CattleRepository.extractOwnedListingStoragePath(
          otherListingUrl,
          userId: sellerId,
          listingId: approvedId,
        ),
        isNull,
      );
      expect(
        CattleRepository.extractOwnedListingStoragePath(
          wrongBucketUrl,
          userId: sellerId,
          listingId: approvedId,
        ),
        isNull,
      );
    });

    testWidgets(
      'SellerHubScreen supports hiding live listing and confirming permanent removal',
      (tester) async {
        final cattleRepo = _StageDCattleRepo(sampleCatalog);
        final enquiriesRepo = _StageDEnquiriesRepo(sampleEnquiries);
        final verificationRepo = _StageDVerificationRepo(
          const SellerVerificationState(isVerified: false),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(
                () => _TestAuthNotifier(
                  AuthSessionState(
                    status: AuthStatus.authenticated,
                    user: buildUser(sellerId, 'seller@pasu.lk'),
                    profile: buildProfile(sellerId, 'Nimal Perera'),
                  ),
                ),
              ),
              cattleRepositoryProvider.overrideWithValue(cattleRepo),
              enquiriesRepositoryProvider.overrideWithValue(enquiriesRepo),
              verificationRepositoryProvider.overrideWithValue(
                verificationRepo,
              ),
            ],
            child: MaterialApp(
              theme: PasuTheme.light(),
              home: const SellerHubScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final hideButton = find.text('Hide').first;
        await tester.ensureVisible(hideButton);
        await tester.tap(hideButton);
        await tester.pumpAndSettle();

        expect(cattleRepo.updatedStatusId, approvedId);
        expect(cattleRepo.updatedStatusValue, 'inactive');

        final removeButton = find.text('Remove').first;
        await tester.ensureVisible(removeButton);
        await tester.tap(removeButton);
        await tester.pumpAndSettle();

        expect(find.text('Remove cattle listing?'), findsOneWidget);
        expect(find.text('Live on marketplace'), findsOneWidget);

        await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
        await tester.pumpAndSettle();

        expect(cattleRepo.removedListingId, approvedId);
        expect(
          find.text('Removed "Nanda Milker" permanently.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'CattleListingDetailScreen owner delete shows dialog and audit-safe deactivation notice',
      (tester) async {
        final cattleRepo = _StageDCattleRepo(sampleCatalog)
          ..removeOutcome = ListingRemovalOutcome.deactivated;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(
                () => _TestAuthNotifier(
                  AuthSessionState(
                    status: AuthStatus.authenticated,
                    user: buildUser(sellerId, 'seller@pasu.lk'),
                    profile: buildProfile(sellerId, 'Nimal Perera'),
                  ),
                ),
              ),
              cattleRepositoryProvider.overrideWithValue(cattleRepo),
              favouritesRepositoryProvider.overrideWithValue(
                _StageDFavouritesRepo(),
              ),
            ],
            child: MaterialApp(
              theme: PasuTheme.light(),
              home: const CattleListingDetailScreen(listingId: approvedId),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final removeAction = find.byTooltip('Remove listing');
        expect(removeAction, findsOneWidget);

        await tester.tap(removeAction);
        await tester.pumpAndSettle();

        expect(find.text('Remove cattle listing?'), findsOneWidget);
        expect(find.text('Live on marketplace'), findsOneWidget);

        await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
        await tester.pumpAndSettle();

        expect(cattleRepo.removedListingId, approvedId);
        expect(
          find.text(
            '"Nanda Milker" was hidden from the marketplace to preserve transaction records.',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
