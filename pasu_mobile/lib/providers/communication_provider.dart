import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_notification.dart';
import '../models/chat_models.dart';
import 'auth_provider.dart';
import 'service_providers.dart';

/// Inbox threads for the authenticated user (`public.conversations`).
final conversationsProvider = FutureProvider<List<ChatConversation>>((ref) {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return const <ChatConversation>[];
  return ref.watch(messagingRepositoryProvider).listConversations();
});

/// Total unread direct messages across conversations.
final unreadMessagesTotalProvider = Provider<int>((ref) {
  final conversations = ref.watch(conversationsProvider).asData?.value;
  if (conversations == null) return 0;
  return conversations.fold<int>(0, (sum, c) => sum + c.unreadCount);
});

/// Offline assistant auto-reply preferences from `public.profiles`.
final aiReplySettingsProvider = FutureProvider<AiReplySettings>((ref) {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return const AiReplySettings();
  return ref.watch(messagingRepositoryProvider).fetchAiReplySettings();
});

/// Ordered messages for a single conversation thread.
final conversationMessagesProvider =
    FutureProvider.family<List<ChatMessage>, String>((ref, conversationId) {
      final userId = ref.watch(authProvider.select((s) => s.user?.id));
      if (userId == null) return const <ChatMessage>[];
      return ref
          .watch(messagingRepositoryProvider)
          .fetchMessages(conversationId);
    });

/// User notifications from `public.notifications`.
final notificationsProvider = FutureProvider<List<AppNotification>>((ref) {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return const <AppNotification>[];
  return ref.watch(notificationsRepositoryProvider).fetchNotifications();
});

/// Unread notification badge count derived from notifications or backend count.
final unreadNotificationCountProvider = Provider<int>((ref) {
  final items = ref.watch(notificationsProvider).asData?.value;
  if (items == null) return 0;
  return items.where((item) => !item.isRead).length;
});
