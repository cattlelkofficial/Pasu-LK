import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pasu_mobile/config/app_config.dart';
import 'package:pasu_mobile/models/app_notification.dart';
import 'package:pasu_mobile/models/auth_session_state.dart';
import 'package:pasu_mobile/models/chat_models.dart';
import 'package:pasu_mobile/models/user_profile.dart';
import 'package:pasu_mobile/providers/auth_provider.dart';
import 'package:pasu_mobile/providers/service_providers.dart';
import 'package:pasu_mobile/repositories/messaging_repository.dart';
import 'package:pasu_mobile/repositories/notifications_repository.dart';
import 'package:pasu_mobile/screens/messages/conversation_screen.dart';
import 'package:pasu_mobile/screens/messages/messages_screen.dart';
import 'package:pasu_mobile/screens/notifications/notifications_screen.dart';
import 'package:pasu_mobile/screens/onboarding/welcome_screen.dart';
import 'package:pasu_mobile/services/local_storage_service.dart';
import 'package:pasu_mobile/services/supabase_service.dart';
import 'package:pasu_mobile/theme/pasu_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockAuthNotifier extends AuthNotifier {
  _MockAuthNotifier(this.initialState);

  final AuthSessionState initialState;

  @override
  AuthSessionState build() => initialState;
}

class _FakeLocalStorageService extends LocalStorageService {
  bool completed = false;

  @override
  Future<bool> hasCompletedOnboarding() async => completed;

  @override
  Future<void> setOnboardingCompleted(bool value) async {
    completed = value;
  }
}

class _FakeMessagingRepo extends MessagingRepository {
  _FakeMessagingRepo({
    required this.conversations,
    required this.messagesByConv,
  }) : super(
         SupabaseService(
           config: const AppConfig(
             supabaseUrl: '',
             supabaseAnonKey: '',
             appName: 'Pasu',
           ),
         ),
       );

  final List<ChatConversation> conversations;
  final Map<String, List<ChatMessage>> messagesByConv;
  AiReplySettings aiSettings = const AiReplySettings(
    aiAssistantEnabled: true,
    aiAutoReplyEnabled: true,
    aiReplyTimeoutSeconds: 300,
  );
  final List<String> reportedReasons = [];
  final Set<String> blockedConversations = {};
  final List<String> readIds = [];

  @override
  Future<List<ChatConversation>> listConversations() async =>
      List<ChatConversation>.from(conversations);

  @override
  Future<List<ChatMessage>> fetchMessages(String conversationId) async =>
      List<ChatMessage>.from(messagesByConv[conversationId] ?? const []);

  @override
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String body,
    XFile? attachment,
  }) async {
    final msg = ChatMessage(
      id: 'msg-${DateTime.now().microsecondsSinceEpoch}',
      conversationId: conversationId,
      senderId: 'buyer-1',
      senderType: 'human',
      body: body.trim(),
      sentAt: DateTime.now(),
    );
    messagesByConv.putIfAbsent(conversationId, () => []).add(msg);
    return msg;
  }

  @override
  Future<AiReplySettings> fetchAiReplySettings() async => aiSettings;

  @override
  Future<void> updateAiReplySettings(AiReplySettings settings) async {
    aiSettings = settings;
  }

  @override
  Future<void> markMessagesRead(List<String> messageIds) async {
    readIds.addAll(messageIds);
  }

  @override
  Future<void> updatePresence(String status) async {}

  @override
  RealtimeChannel? subscribeToConversation({
    required String conversationId,
    required ValueChanged<ChatMessage> onMessage,
    void Function(String userId, bool isTyping)? onTyping,
  }) => null;

  @override
  Future<void> reportConversation({
    required String conversationId,
    required String reason,
  }) async {
    reportedReasons.add(reason);
  }

  @override
  Future<void> blockConversation(String conversationId) async {
    blockedConversations.add(conversationId);
  }
}

class _FakeNotificationsRepo extends NotificationsRepository {
  _FakeNotificationsRepo(this.items)
    : super(
        SupabaseService(
          config: const AppConfig(
            supabaseUrl: '',
            supabaseAnonKey: '',
            appName: 'Pasu',
          ),
        ),
      );

  List<AppNotification> items;

  @override
  Future<List<AppNotification>> fetchNotifications() async =>
      List<AppNotification>.from(items);

  @override
  Future<void> markAsRead(String notificationId) async {
    items = [
      for (final item in items)
        if (item.id == notificationId) item.copyWith(isRead: true) else item,
    ];
  }

  @override
  Future<void> markAllAsRead() async {
    items = [for (final item in items) item.copyWith(isRead: true)];
  }
}

void main() {
  final mockUser = User(
    id: 'buyer-1',
    appMetadata: const {},
    userMetadata: const {},
    aud: 'authenticated',
    email: 'buyer@pasu.lk',
    createdAt: DateTime(2026, 11, 1).toIso8601String(),
  );

  final authenticatedState = AuthSessionState(
    status: AuthStatus.authenticated,
    user: mockUser,
    profile: const UserProfile(
      id: 'buyer-1',
      fullName: 'Kasun Perera',
      phoneNumber: '+94771234567',
      email: 'buyer@pasu.lk',
      role: 'buyer',
      district: 'Kandy',
      city: 'Gampola',
    ),
  );

  group('Stage E data models', () {
    test(
      'parses conversation, nested participants, messages, and notifications',
      () {
        final conversation = ChatConversation.fromJson({
          'id': 'conv-1',
          'listing_id': 'listing-1',
          'last_message_at': '2026-11-27T10:15:00.000Z',
          'cow_listings': {
            'title': 'High-Yield Jersey Cow',
            'asking_price_lkr': 385000,
            'seller_id': 'seller-1',
          },
          'conversation_participants': [
            {
              'user_id': 'buyer-1',
              'profiles': {
                'full_name': 'Kasun Perera',
                'availability_status': 'offline',
              },
            },
            {
              'user_id': 'seller-1',
              'profiles': {
                'full_name': 'Bandara Dairy',
                'availability_status': 'online',
              },
            },
          ],
        }, unreadCount: 2);

        expect(conversation.partnerName('buyer-1'), 'Bandara Dairy');
        expect(conversation.isPartnerOnline('buyer-1'), isTrue);
        expect(conversation.isBlocked, isFalse);
        expect(conversation.unreadCount, 2);

        final aiMsg = ChatMessage.fromJson({
          'id': 'm1',
          'conversation_id': 'conv-1',
          'sender_type': 'ai',
          'body': 'The cow yields 15L per day.',
          'sent_at': '2026-11-27T10:16:00.000Z',
          'ai_label': 'Farm Assistant',
        });
        expect(aiMsg.isAi, isTrue);
        expect(aiMsg.isFromViewer('buyer-1'), isFalse);

        final settings = AiReplySettings.fromJson({
          'ai_assistant_enabled': true,
          'ai_auto_reply_enabled': false,
          'ai_reply_timeout_seconds': 900,
        });
        expect(settings.aiAssistantEnabled, isTrue);
        expect(settings.aiReplyTimeoutSeconds, 900);

        final notif = AppNotification.fromJson({
          'id': 'n1',
          'title': 'New buyer message',
          'message': 'Bandara Dairy replied to your enquiry.',
          'notification_type': 'message',
          'is_read': false,
          'created_at': '2026-11-27T10:20:00.000Z',
        });
        expect(notif.isRead, isFalse);
        expect(notif.copyWith(isRead: true).isRead, isTrue);
      },
    );
  });

  group('Stage E UI screens', () {
    testWidgets(
      'MessagesScreen shows inbox conversations and saves AI settings',
      (tester) async {
        final repo = _FakeMessagingRepo(
          conversations: [
            ChatConversation(
              id: 'conv-1',
              listingId: 'listing-1',
              lastMessageAt: DateTime(2026, 11, 27, 9, 30),
              listingTitle: 'High-Yield Jersey Cow',
              listingPriceLkr: 385000,
              listingSellerId: 'seller-1',
              unreadCount: 2,
              participants: const [
                ChatParticipant(
                  userId: 'seller-1',
                  fullName: 'Bandara Dairy',
                  availabilityStatus: 'online',
                ),
              ],
            ),
            ChatConversation(
              id: 'conv-2',
              listingId: 'listing-2',
              blockedAt: DateTime(2026, 11, 26),
              listingTitle: 'Sahiwal Stud Bull',
              listingSellerId: 'seller-2',
              participants: const [
                ChatParticipant(userId: 'seller-2', fullName: 'Wayamba Farms'),
              ],
            ),
          ],
          messagesByConv: const {},
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(
                () => _MockAuthNotifier(authenticatedState),
              ),
              messagingRepositoryProvider.overrideWithValue(repo),
              notificationsRepositoryProvider.overrideWithValue(
                _FakeNotificationsRepo(const []),
              ),
            ],
            child: MaterialApp(
              theme: PasuTheme.light(),
              home: const MessagesScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Bandara Dairy'), findsOneWidget);
        expect(find.text('High-Yield Jersey Cow'), findsOneWidget);
        expect(find.text('2 unread'), findsOneWidget);
        expect(find.text('Blocked'), findsOneWidget);

        await tester.tap(find.text('Offline AI Assistant'));
        await tester.pumpAndSettle();
        expect(find.text('Reply wait window'), findsOneWidget);

        await tester.tap(find.text('15 min'));
        await tester.tap(find.text('Save settings'));
        await tester.pumpAndSettle();

        expect(repo.aiSettings.aiReplyTimeoutSeconds, 900);
      },
    );

    testWidgets(
      'ConversationScreen renders AI message, sends text, and reports',
      (tester) async {
        final conversation = ChatConversation(
          id: 'conv-1',
          listingId: 'listing-1',
          listingTitle: 'High-Yield Jersey Cow',
          listingPriceLkr: 385000,
          listingSellerId: 'seller-1',
          participants: const [
            ChatParticipant(
              userId: 'seller-1',
              fullName: 'Bandara Dairy',
              availabilityStatus: 'online',
            ),
          ],
        );
        final repo = _FakeMessagingRepo(
          conversations: [conversation],
          messagesByConv: {
            'conv-1': [
              ChatMessage(
                id: 'm-1',
                conversationId: 'conv-1',
                senderType: 'ai',
                body: 'Milking occurs at 5 AM and 5 PM.',
                sentAt: DateTime(2026, 11, 27, 8, 0),
              ),
            ],
          },
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(
                () => _MockAuthNotifier(authenticatedState),
              ),
              messagingRepositoryProvider.overrideWithValue(repo),
            ],
            child: MaterialApp(
              theme: PasuTheme.light(),
              home: ConversationScreen(
                conversationId: 'conv-1',
                initialConversation: conversation,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Bandara Dairy'), findsOneWidget);
        expect(find.text('AI Assistant'), findsOneWidget);
        expect(find.text('Milking occurs at 5 AM and 5 PM.'), findsOneWidget);

        await tester.enterText(
          find.byType(TextField),
          'Can I visit on Saturday?',
        );
        await tester.tap(find.byTooltip('Send message'));
        await tester.pumpAndSettle();

        expect(find.text('Can I visit on Saturday?'), findsOneWidget);

        await tester.tap(find.byType(PopupMenuButton<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Report conversation'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextField),
          ),
          'Suspicious pricing claim',
        );
        await tester.tap(find.text('Submit report'));
        await tester.pumpAndSettle();

        expect(repo.reportedReasons, ['Suspicious pricing claim']);
      },
    );

    testWidgets('NotificationsScreen marks individual and all items read', (
      tester,
    ) async {
      final repo = _FakeNotificationsRepo([
        AppNotification(
          id: 'n-1',
          title: 'New enquiry',
          message: 'Buyer asked about calving date.',
          notificationType: 'enquiry',
          isRead: false,
          createdAt: DateTime(2026, 11, 27, 9, 0),
        ),
        AppNotification(
          id: 'n-2',
          title: 'Listing verified',
          message: 'Your Jersey cow is now live.',
          notificationType: 'listing',
          isRead: false,
          createdAt: DateTime(2026, 11, 27, 8, 0),
        ),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(
              () => _MockAuthNotifier(authenticatedState),
            ),
            notificationsRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            theme: PasuTheme.light(),
            home: const NotificationsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('New'), findsNWidgets(2));
      await tester.tap(find.text('New enquiry'));
      await tester.pumpAndSettle();
      expect(find.text('New'), findsOneWidget);

      await tester.tap(find.text('Mark all read'));
      await tester.pumpAndSettle();
      expect(find.text('New'), findsNothing);
    });

    testWidgets(
      'WelcomeScreen advances pages and records onboarding completion',
      (tester) async {
        final storage = _FakeLocalStorageService();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [localStorageServiceProvider.overrideWithValue(storage)],
            child: MaterialApp(
              theme: PasuTheme.light(),
              home: const WelcomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Browse trusted dairy cattle across Sri Lanka'),
          findsOneWidget,
        );
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(
          find.text('Speak directly with verified farmers'),
          findsOneWidget,
        );

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.text('Get Started'), findsOneWidget);

        await tester.tap(find.text('Get Started'));
        await tester.pumpAndSettle();
        expect(storage.completed, isTrue);
      },
    );
  });
}
