import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pasu_mobile/components/cattle_listing_card.dart';
import 'package:pasu_mobile/components/cattle_seller_card.dart';
import 'package:pasu_mobile/config/app_config.dart';
import 'package:pasu_mobile/main.dart' show PasuCrashFallbackView;
import 'package:pasu_mobile/models/app_error.dart';
import 'package:pasu_mobile/models/auth_session_state.dart';
import 'package:pasu_mobile/models/cattle_listing.dart';
import 'package:pasu_mobile/models/chat_models.dart';
import 'package:pasu_mobile/models/farming_profile.dart';
import 'package:pasu_mobile/models/user_profile.dart';
import 'package:pasu_mobile/providers/auth_provider.dart';
import 'package:pasu_mobile/providers/service_providers.dart';
import 'package:pasu_mobile/repositories/cattle_repository.dart';
import 'package:pasu_mobile/repositories/messaging_repository.dart';
import 'package:pasu_mobile/routing/app_router.dart';
import 'package:pasu_mobile/routing/app_routes.dart';
import 'package:pasu_mobile/screens/messages/conversation_screen.dart';
import 'package:pasu_mobile/screens/profile/edit_profile_screen.dart';
import 'package:pasu_mobile/screens/profile/profile_screen.dart';
import 'package:pasu_mobile/screens/seller/create_edit_listing_screen.dart';
import 'package:pasu_mobile/services/supabase_service.dart';
import 'package:pasu_mobile/theme/pasu_colors.dart';
import 'package:pasu_mobile/theme/pasu_theme.dart';
import 'package:pasu_mobile/widgets/pasu_card.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MutableAuthNotifier extends AuthNotifier {
  _MutableAuthNotifier(this.initialState);

  final AuthSessionState initialState;
  bool signedOutCalled = false;

  @override
  AuthSessionState build() => initialState;

  void setSessionState(AuthSessionState next) {
    state = next;
  }

  @override
  Future<void> signOut() async {
    signedOutCalled = true;
    await ref.read(messagingRepositoryProvider).updatePresence('offline');
    state = const AuthSessionState(status: AuthStatus.unauthenticated);
  }
}

class _FakePartialUploadCattleRepo extends CattleRepository {
  _FakePartialUploadCattleRepo()
    : super(
        SupabaseService(
          config: const AppConfig(
            supabaseUrl: '',
            supabaseAnonKey: '',
            appName: 'Pasu',
          ),
        ),
      );

  int createCalls = 0;
  int updateCalls = 0;
  String? lastUpdatedId;
  bool failPhotoOnCreate = true;

  @override
  Future<int> fetchMaxListingImages() async => 6;

  @override
  Future<String> createListing({
    required CattleListingInput input,
    List<XFile> photos = const [],
    bool asDraft = false,
  }) async {
    createCalls++;
    const createdId = 'aaaaaaaa-aaaa-aaaa-aaaa-111111111111';
    if (failPhotoOnCreate) {
      throw const ListingPhotoUploadError(
        'Listing details were saved, but uploading a cattle photo failed.',
        listingId: createdId,
      );
    }
    return createdId;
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
    updateCalls++;
    lastUpdatedId = listingId;
  }
}

class _SpyMessagingRepo extends MessagingRepository {
  _SpyMessagingRepo()
    : super(
        SupabaseService(
          config: const AppConfig(
            supabaseUrl: '',
            supabaseAnonKey: '',
            appName: 'Pasu',
          ),
        ),
      );

  final List<String> presenceHistory = [];
  final List<List<String>> readBatches = [];

  @override
  Future<void> updatePresence(String status) async {
    presenceHistory.add(status);
  }

  @override
  Future<List<ChatConversation>> listConversations() async => const [];

  @override
  Future<List<ChatMessage>> fetchMessages(String conversationId) async => [
    ChatMessage(
      id: 'incoming-1',
      conversationId: conversationId,
      senderId: 'seller-1',
      senderType: 'human',
      body: 'Available for viewing tomorrow.',
      sentAt: DateTime(2026, 12, 1, 9, 0),
    ),
  ];

  @override
  Future<void> markMessagesRead(List<String> messageIds) async {
    readBatches.add(List<String>.from(messageIds));
  }

  @override
  RealtimeChannel? subscribeToConversation({
    required String conversationId,
    required ValueChanged<ChatMessage> onMessage,
    void Function(String userId, bool isTyping)? onTyping,
  }) => null;
}

class _BrokenReadXFile extends XFile {
  _BrokenReadXFile() : super('broken.jpg');

  @override
  Future<Uint8List> readAsBytes() async {
    throw StateError('Simulated read failure');
  }
}

void main() {
  final mockUser = User(
    id: 'user-1',
    appMetadata: const {},
    userMetadata: const {},
    aud: 'authenticated',
    email: 'nimal@pasu.lk',
    createdAt: DateTime(2026, 11, 1).toIso8601String(),
  );

  const longFarmProfile = UserProfile(
    id: 'user-1',
    fullName: 'Nimal Perera',
    phoneNumber: '+94771234567',
    email: 'nimal@pasu.lk',
    role: 'user',
    district: 'Kandy',
    city: 'Gampola',
    farmingProfile: FarmingProfile(
      farmName: 'Highland Heritage Organic Dairy and Livestock Cooperative Unit Kandy',
      farmingType: 'Commercial Dairy',
      herdSize: 28,
      yearsExperience: 12,
      primaryBreeds: ['Jersey Cross', 'Sahiwal'],
    ),
  );

  group('Bug Fix Regressions', () {
    testWidgets(
      'EditProfileScreen hydrates controllers when profile loads after mount',
      (tester) async {
        final notifier = _MutableAuthNotifier(
          AuthSessionState(
            status: AuthStatus.authenticated,
            user: mockUser,
            isSyncingProfile: true,
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authProvider.overrideWith(() => notifier)],
            child: MaterialApp(
              theme: PasuTheme.light(),
              home: const EditProfileScreen(),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Loading profile...'), findsOneWidget);

        notifier.setSessionState(
          AuthSessionState(
            status: AuthStatus.authenticated,
            user: mockUser,
            profile: longFarmProfile,
            isSyncingProfile: false,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Nimal Perera'), findsOneWidget);
        expect(find.text('Gampola'), findsOneWidget);
        expect(find.text('Kandy'), findsOneWidget);
      },
    );

    testWidgets(
      'ProfileScreen _FarmingSummaryCard handles long farm names without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(
                () => _MutableAuthNotifier(
                  AuthSessionState(
                    status: AuthStatus.authenticated,
                    user: mockUser,
                    profile: longFarmProfile,
                  ),
                ),
              ),
            ],
            child: MaterialApp(
              theme: PasuTheme.light(),
              home: const ProfileScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(longFarmProfile.farmingProfile.farmName),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'CreateEditListingScreen retries photo failure via update instead of duplicating',
      (tester) async {
        final repo = _FakePartialUploadCattleRepo();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(
                () => _MutableAuthNotifier(
                  AuthSessionState(
                    status: AuthStatus.authenticated,
                    user: mockUser,
                    profile: longFarmProfile,
                  ),
                ),
              ),
              cattleRepositoryProvider.overrideWithValue(repo),
            ],
            child: MaterialApp(
              theme: PasuTheme.light(),
              home: const CreateEditListingScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Listing title'),
          'Rani Jersey Milker',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Asking price (LKR)'),
          '390000',
        );

        await tester.tap(find.text('Save Draft'));
        await tester.pumpAndSettle();

        expect(repo.createCalls, 1);
        expect(repo.updateCalls, 0);
        expect(
          find.text(
            'Listing details were saved, but uploading a cattle photo failed.',
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Save Draft'));
        await tester.pumpAndSettle();

        expect(repo.createCalls, 1);
        expect(repo.updateCalls, 1);
        expect(repo.lastUpdatedId, 'aaaaaaaa-aaaa-aaaa-aaaa-111111111111');
      },
    );

    testWidgets(
      'ConversationScreen marks online, marks read, and sets offline on dispose',
      (tester) async {
        final spyRepo = _SpyMessagingRepo();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(
                () => _MutableAuthNotifier(
                  AuthSessionState(
                    status: AuthStatus.authenticated,
                    user: mockUser,
                    profile: longFarmProfile,
                  ),
                ),
              ),
              messagingRepositoryProvider.overrideWithValue(spyRepo),
            ],
            child: MaterialApp(
              theme: PasuTheme.light(),
              home: const ConversationScreen(conversationId: 'conv-1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(spyRepo.presenceHistory.first, 'online');
        expect(spyRepo.readBatches, [
          ['incoming-1'],
        ]);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        expect(spyRepo.presenceHistory.last, 'offline');
      },
    );

    testWidgets(
      'AccountSettings signOut navigates directly to Home and marks offline',
      (tester) async {
        final spyRepo = _SpyMessagingRepo();
        final authNotifier = _MutableAuthNotifier(
          AuthSessionState(
            status: AuthStatus.authenticated,
            user: mockUser,
            profile: longFarmProfile,
          ),
        );

        final container = ProviderContainer(
          overrides: [
            authProvider.overrideWith(() => authNotifier),
            messagingRepositoryProvider.overrideWithValue(spyRepo),
          ],
        );
        addTearDown(container.dispose);

        final router = container.read(appRouterProvider);
        router.go(AppRoutes.accountSettings);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              theme: PasuTheme.light(),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Account Settings'), findsOneWidget);

        await tester.tap(find.text('Sign out'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Sign out'),
          ),
        );
        await tester.pumpAndSettle();

        expect(authNotifier.signedOutCalled, isTrue);
        expect(spyRepo.presenceHistory, contains('offline'));
        expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
      },
    );

    test('MessagingRepository.sendMessage wraps attachment read errors as AppError', () async {
      final service = SupabaseService(
        config: const AppConfig(
          supabaseUrl: '',
          supabaseAnonKey: '',
          appName: 'Pasu',
        ),
        clientOverride: SupabaseClient(
          'https://example-pasu.supabase.co',
          'sb_publishable_test_key',
        ),
      );
      final repo = MessagingRepository(service);

      await expectLater(
        () => repo.sendMessage(
          conversationId: 'conv-1',
          body: 'Hello',
          attachment: _BrokenReadXFile(),
        ),
        throwsA(isA<AppError>()),
      );
    });

    testWidgets(
      'CattleListingCard, CattleSellerCard, and PasuCard omit verified badges and gold lines',
      (tester) async {
        const listing = CattleListing(
          id: 'listing-1',
          sellerId: 'seller-1',
          title: 'Nanda Jersey Milker',
          breed: 'Jersey Cross',
          gender: 'Female',
          estimatedAgeMonths: 48,
          askingPriceLkr: 385000,
          dailyYieldLiters: 15,
          district: 'Kandy',
          city: 'Gampola',
          sellerName: 'Nimal Perera',
          sellerVerified: true,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: PasuTheme.light(),
            home: Scaffold(
              body: ListView(
                children: const [
                  PasuCard(
                    showAccentBar: true,
                    showLimeAccent: true,
                    child: Text('Card content'),
                  ),
                  CattleListingCard(listing: listing),
                  CattleSellerCard(
                    sellerName: 'Nimal Perera',
                    locationLabel: 'Gampola, Kandy',
                    isVerified: true,
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.text('Verified'), findsNothing);
        expect(find.byIcon(Icons.verified_rounded), findsNothing);
        final containers = tester.widgetList<Container>(find.byType(Container));
        expect(containers.where((c) => c.color == PasuColors.accent), isEmpty);
      },
    );

    test('AppError.toString omits internal code and userMessage normalizes network errors', () {
      const error = AppError(
        'Could not save listing right now.',
        code: 'rls_denied',
      );
      expect(error.toString(), 'Could not save listing right now.');
      expect(error.toString(), isNot(contains('[rls_denied]')));

      expect(AppError.userMessage(error), 'Could not save listing right now.');
      expect(
        AppError.userMessage(
          Exception(
            'SocketException: Failed host lookup: rbjzbvzgpolmdmdpjgki.supabase.co',
          ),
        ),
        'Unable to connect to Pasu right now. Check your internet connection and try again.',
      );
      expect(
        AppError.normalizePostgrestMessage(
          '{"code":"PGRST116","details":"The result contains 0 rows","hint":null,"message":"Cannot coerce the result to a single JSON object"}',
        ),
        'Request could not be completed. Please try again.',
      );
      expect(
        AppError.userMessage(
          const AppError(
            'Run SQL migration in Supabase at rbjzbvzgpolmdmdpjgki.supabase.co',
          ),
        ),
        'Something went wrong. Please try again.',
      );
      expect(
        AppError.userMessage(
          Exception("type 'Null' is not a subtype of type 'String'"),
        ),
        'Something went wrong. Please try again.',
      );
      expect(
        AppError.fromBackendMessage(
          'new row violates row-level security policy for table "cow_listings"',
        ).message,
        'Unable to complete this request right now. Please try again.',
      );
    });

    testWidgets('PasuCrashFallbackView hides internal and Supabase details', (
      tester,
    ) async {
      await tester.pumpWidget(const PasuCrashFallbackView());
      await tester.pump();

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(
        find.text(
          'Unable to display this section right now. Pull down or reopen the screen.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Supabase'), findsNothing);
      expect(find.textContaining('supabase'), findsNothing);
    });

    test('CattleRepository.removeOwnListing avoids PGRST116 object+json on 0-row delete/update mutations', () async {
      const userId = '5988949f-fe05-4f00-a395-cf1c907f40d3';
      const listingId = '11111111-1111-4111-8111-111111111111';
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      var allowDeactivate = true;
      final observedAcceptHeaders = <String, String?>{};

      server.listen((request) async {
        final path = request.uri.path;
        final method = request.method;
        await request.drain<void>();
        request.response.headers.contentType = ContentType.json;

        if (path.endsWith('/auth/v1/token')) {
          request.response.write(
            jsonEncode({
              'access_token': 'test-access-token',
              'token_type': 'bearer',
              'expires_in': 3600,
              'expires_at': 4102444800,
              'refresh_token': 'test-refresh-token',
              'user': {
                'id': userId,
                'aud': 'authenticated',
                'role': 'authenticated',
                'email': 'seller@pasu.lk',
                'app_metadata': {},
                'user_metadata': {},
                'created_at': '2026-01-01T00:00:00Z',
              },
            }),
          );
          await request.response.close();
          return;
        }

        observedAcceptHeaders['$method $path'] = request.headers.value(
          HttpHeaders.acceptHeader,
        );

        if (method == 'GET' && path.endsWith('/rest/v1/cow_listings')) {
          request.response.write(
            jsonEncode({
              'id': listingId,
              'seller_id': userId,
              'listing_status': 'approved',
              'cow_images': [],
            }),
          );
        } else if (method == 'GET' && path.endsWith('/rest/v1/transactions')) {
          request.response.write('[]');
        } else if (method == 'DELETE' &&
            path.endsWith('/rest/v1/cow_listings')) {
          // Simulate RLS blocking hard delete (0 rows returned as empty array,
          // or PGRST116 if object+json had been requested).
          expect(
            request.headers.value(HttpHeaders.acceptHeader),
            isNot('application/vnd.pgrst.object+json'),
          );
          request.response.write('[]');
        } else if (method == 'PATCH' &&
            path.endsWith('/rest/v1/cow_listings')) {
          expect(
            request.headers.value(HttpHeaders.acceptHeader),
            isNot('application/vnd.pgrst.object+json'),
          );
          request.response.write(
            allowDeactivate
                ? jsonEncode([
                    {'id': listingId},
                  ])
                : '[]',
          );
        } else {
          request.response.statusCode = HttpStatus.notFound;
          request.response.write('{}');
        }
        await request.response.close();
      });

      await HttpOverrides.runWithHttpOverrides(() async {
        final client = SupabaseClient(
          'http://127.0.0.1:${server.port}',
          'test-anon-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        );
        addTearDown(client.dispose);

        await client.auth.signInWithPassword(
          email: 'seller@pasu.lk',
          password: 'password123',
        );

        final repo = CattleRepository(_TestSupabaseService(client));

        final outcome = await repo.removeOwnListing(listingId);
        expect(outcome, ListingRemovalOutcome.deactivated);
        expect(
          observedAcceptHeaders['DELETE /rest/v1/cow_listings'],
          isNot('application/vnd.pgrst.object+json'),
        );

        allowDeactivate = false;
        await expectLater(
          () => repo.removeOwnListing(listingId),
          throwsA(
            isA<AppError>().having(
              (e) => e.code,
              'code',
              'listing_delete_denied',
            ),
          ),
        );
      }, _PassthroughHttpOverrides());
    });
  });
}

class _PassthroughHttpOverrides extends HttpOverrides {}

class _TestSupabaseService extends SupabaseService {
  _TestSupabaseService(this._client)
    : super(
        config: const AppConfig(
          supabaseUrl: 'http://127.0.0.1',
          supabaseAnonKey: 'test-anon-key',
          appName: 'Pasu',
        ),
      );

  final SupabaseClient _client;

  @override
  SupabaseClient? get clientOrNull => _client;
}
