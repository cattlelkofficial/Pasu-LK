import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_error.dart';
import '../models/chat_models.dart';
import '../services/supabase_service.dart';

/// Repository for real-time buyer-seller private messaging, read receipts,
/// presence, offline assistant preferences, and conversation moderation.
class MessagingRepository {
  const MessagingRepository(this._supabaseService);

  final SupabaseService _supabaseService;

  static const String attachmentsBucket = 'message-attachments';
  static const int maxAttachmentBytes = 5 * 1024 * 1024;

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  /// Fetches all conversations visible to the authenticated user.
  Future<List<ChatConversation>> listConversations() async {
    final client = _supabaseService.clientOrNull;
    final user = _supabaseService.currentUser;
    if (client == null || user == null) {
      return const <ChatConversation>[];
    }

    try {
      final rows = await client
          .from('conversations')
          .select(
            'id,listing_id,last_message_at,blocked_at,blocked_by,ai_handover_at,'
            'cow_listings(title,asking_price_lkr,seller_id),'
            'conversation_participants(user_id,profiles(full_name,availability_status))',
          )
          .order('last_message_at', ascending: false, nullsFirst: false);

      final parsed = rows
          .whereType<Map<String, dynamic>>()
          .map(ChatConversation.fromJson)
          .toList();

      if (parsed.isEmpty) return parsed;

      final counts = await Future.wait(
        parsed.map((c) => fetchUnreadCount(c.id).catchError((_) => 0)),
      );
      return [
        for (var i = 0; i < parsed.length; i++)
          parsed[i].copyWith(unreadCount: counts[i]),
      ];
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
      );
    } catch (error) {
      throw AppError('Unable to load conversations.', cause: error);
    }
  }

  /// Opens or creates a private thread via `public.create_conversation(target_listing)`.
  Future<String> startConversationForListing(String listingId) async {
    final client = _supabaseService.requireClient;
    final user = client.auth.currentUser;
    if (user == null) {
      throw const AppError(
        'Sign in to start a private conversation.',
        code: 'auth_required',
      );
    }
    if (!_uuidPattern.hasMatch(listingId.trim())) {
      throw const AppError(
        'Private messaging is available on live approved listings only.',
      );
    }

    try {
      final result = await client.rpc<Object?>(
        'create_conversation',
        params: {'target_listing': listingId.trim()},
      );
      final id = result?.toString().trim() ?? '';
      if (id.isEmpty) {
        throw const AppError('Could not open conversation.');
      }
      return id;
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
      );
    } catch (error) {
      if (error is AppError) rethrow;
      throw AppError('Unable to open conversation.', cause: error);
    }
  }

  /// Loads ordered messages for a conversation (`sent_at` ascending).
  Future<List<ChatMessage>> fetchMessages(String conversationId) async {
    final client = _supabaseService.clientOrNull;
    final user = _supabaseService.currentUser;
    if (client == null ||
        user == null ||
        !_uuidPattern.hasMatch(conversationId.trim())) {
      return const <ChatMessage>[];
    }

    try {
      final rows = await client
          .from('messages')
          .select('*')
          .eq('conversation_id', conversationId.trim())
          .order('sent_at', ascending: true);

      return rows
          .whereType<Map<String, dynamic>>()
          .map(ChatMessage.fromJson)
          .toList();
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
      );
    } catch (error) {
      throw AppError('Unable to load messages.', cause: error);
    }
  }

  /// Sends a text message and/or image attachment (<= 5 MB) in a conversation.
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String body,
    XFile? attachment,
  }) async {
    final client = _supabaseService.requireClient;
    final user = client.auth.currentUser;
    if (user == null) {
      throw const AppError('Sign in to send messages.', code: 'auth_required');
    }

    final trimmed = body.trim();
    if (trimmed.isEmpty && attachment == null) {
      throw const AppError('Write a message or attach an image.');
    }

    String? attachmentPath;
    String? attachmentName;
    if (attachment != null) {
      try {
        final bytes = await attachment.readAsBytes();
        if (bytes.isEmpty || bytes.length > maxAttachmentBytes) {
          throw const AppError(
            'Please attach an image under 5 MB.',
            code: 'attachment_too_large',
          );
        }
        final rawName = attachment.name.isEmpty
            ? 'attachment.jpg'
            : attachment.name;
        final safeName = rawName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
        final stamp = DateTime.now().millisecondsSinceEpoch;
        attachmentPath = '${user.id}/${conversationId.trim()}/$stamp-$safeName';
        attachmentName = rawName;

        await client.storage
            .from(attachmentsBucket)
            .uploadBinary(
              attachmentPath,
              bytes,
              fileOptions: FileOptions(
                contentType: _inferMimeType(attachment),
                upsert: false,
              ),
            );
      } on AppError {
        rethrow;
      } on StorageException catch (error) {
        throw AppError.fromBackendMessage(
          error.message,
          code: error.statusCode,
          cause: error,
          fallback: 'Unable to upload image attachment.',
        );
      } catch (error) {
        throw AppError('Unable to upload image attachment.', cause: error);
      }
    }

    final effectiveBody = trimmed.isNotEmpty
        ? trimmed
        : 'Shared image: ${attachmentName ?? 'photo'}';

    try {
      final inserted = await client
          .from('messages')
          .insert({
            'conversation_id': conversationId.trim(),
            'sender_id': user.id,
            'sender_type': 'human',
            'body': effectiveBody,
            'attachment_path': attachmentPath,
            'attachment_name': attachmentName,
          })
          .select('*')
          .single();

      return ChatMessage.fromJson(inserted);
    } on PostgrestException catch (error) {
      if (attachmentPath != null) {
        await client.storage
            .from(attachmentsBucket)
            .remove([attachmentPath])
            .catchError((_) => const <FileObject>[]);
      }
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
        fallback: 'Unable to send message.',
      );
    } catch (error) {
      if (attachmentPath != null) {
        await client.storage
            .from(attachmentsBucket)
            .remove([attachmentPath])
            .catchError((_) => const <FileObject>[]);
      }
      throw AppError('Unable to send message.', cause: error);
    }
  }

  /// Creates a 1-hour signed download URL for private message attachments.
  Future<String?> getAttachmentSignedUrl(String path) async {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final client = _supabaseService.clientOrNull;
    if (client == null) return null;

    try {
      return await client.storage
          .from(attachmentsBucket)
          .createSignedUrl(trimmed, 3600);
    } catch (_) {
      return null;
    }
  }

  /// Marks message IDs as read via `public.message_read_receipts`.
  Future<void> markMessagesRead(List<String> messageIds) async {
    final client = _supabaseService.clientOrNull;
    final user = _supabaseService.currentUser;
    if (client == null || user == null || messageIds.isEmpty) return;

    final rows = messageIds
        .map((id) => {'message_id': id, 'user_id': user.id})
        .toList();

    try {
      await client
          .from('message_read_receipts')
          .upsert(
            rows,
            onConflict: 'message_id,user_id',
            ignoreDuplicates: true,
          );
    } catch (_) {
      // Read-receipt updates are non-fatal for thread rendering.
    }
  }

  /// Counts unread incoming messages in [conversationId] for the current user.
  Future<int> fetchUnreadCount(String conversationId) async {
    final client = _supabaseService.clientOrNull;
    final user = _supabaseService.currentUser;
    if (client == null || user == null) return 0;

    final incoming = await client
        .from('messages')
        .select('id')
        .eq('conversation_id', conversationId)
        .or('sender_id.neq.${user.id},sender_id.is.null');

    final incomingIds = incoming
        .whereType<Map<String, dynamic>>()
        .map((row) => row['id'] as String?)
        .whereType<String>()
        .toList();
    if (incomingIds.isEmpty) return 0;

    final receipts = await client
        .from('message_read_receipts')
        .select('message_id')
        .eq('user_id', user.id)
        .inFilter('message_id', incomingIds);

    final readIds = receipts
        .whereType<Map<String, dynamic>>()
        .map((row) => row['message_id'] as String?)
        .whereType<String>()
        .toSet();

    return incomingIds.where((id) => !readIds.contains(id)).length;
  }

  Future<void> updatePresence(String status) async {
    final client = _supabaseService.clientOrNull;
    final user = _supabaseService.currentUser;
    if (client == null || user == null) return;

    try {
      await Future.wait([
        client.from('user_presence').upsert({
          'user_id': user.id,
          'status': status,
          'last_seen_at': DateTime.now().toUtc().toIso8601String(),
        }),
        client
            .from('profiles')
            .update({'availability_status': status})
            .eq('id', user.id),
      ]);
    } catch (_) {
      // Presence errors stay silent.
    }
  }

  Future<AiReplySettings> fetchAiReplySettings() async {
    final client = _supabaseService.clientOrNull;
    final user = _supabaseService.currentUser;
    if (client == null || user == null) {
      return const AiReplySettings();
    }

    try {
      final row = await client
          .from('profiles')
          .select(
            'ai_assistant_enabled,ai_auto_reply_enabled,ai_reply_timeout_seconds',
          )
          .eq('id', user.id)
          .maybeSingle();

      if (row == null) return const AiReplySettings();
      return AiReplySettings.fromJson(row);
    } catch (_) {
      return const AiReplySettings();
    }
  }

  Future<void> updateAiReplySettings(AiReplySettings settings) async {
    final client = _supabaseService.requireClient;
    final user = client.auth.currentUser;
    if (user == null) {
      throw const AppError(
        'Sign in to update assistant preferences.',
        code: 'auth_required',
      );
    }

    final timeout = settings.aiReplyTimeoutSeconds.clamp(60, 86400);

    try {
      await client
          .from('profiles')
          .update({
            'ai_assistant_enabled': settings.aiAssistantEnabled,
            'ai_auto_reply_enabled': settings.aiAutoReplyEnabled,
            'ai_reply_timeout_seconds': timeout,
          })
          .eq('id', user.id);
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
      );
    } catch (error) {
      throw AppError('Unable to update reply settings.', cause: error);
    }
  }

  Future<void> blockConversation(String conversationId) async {
    final client = _supabaseService.requireClient;
    try {
      await client.rpc<void>(
        'block_conversation',
        params: {'target_conversation': conversationId.trim()},
      );
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
      );
    } catch (error) {
      throw AppError('Unable to block conversation.', cause: error);
    }
  }

  Future<void> handoverConversation(String conversationId) async {
    final client = _supabaseService.requireClient;
    try {
      await client.rpc<void>(
        'handover_conversation',
        params: {'target_conversation': conversationId.trim()},
      );
      await updateAiReplySettings(const AiReplySettings());
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
      );
    } catch (error) {
      throw AppError('Unable to take over conversation.', cause: error);
    }
  }

  Future<void> reportConversation({
    required String conversationId,
    required String reason,
  }) async {
    final client = _supabaseService.requireClient;
    final user = client.auth.currentUser;
    if (user == null) {
      throw const AppError(
        'Sign in to report a conversation.',
        code: 'auth_required',
      );
    }

    final trimmed = reason.trim();
    if (trimmed.length < 2) {
      throw const AppError('Please explain what happened before submitting.');
    }

    try {
      await client.from('user_reports').insert({
        'reported_conversation_id': conversationId.trim(),
        'reported_by': user.id,
        'category': 'inappropriate_messages',
        'description': trimmed,
      });
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
      );
    } catch (error) {
      throw AppError('Unable to submit report.', cause: error);
    }
  }

  /// Subscribes to real-time new messages and typing indicator broadcasts.
  RealtimeChannel? subscribeToConversation({
    required String conversationId,
    required ValueChanged<ChatMessage> onMessage,
    void Function(String userId, bool isTyping)? onTyping,
  }) {
    final client = _supabaseService.clientOrNull;
    if (client == null || !_uuidPattern.hasMatch(conversationId.trim())) {
      return null;
    }

    final channel = client
        .channel('conversation:${conversationId.trim()}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: conversationId.trim(),
          ),
          callback: (payload) {
            if (payload.newRecord.isNotEmpty) {
              onMessage(ChatMessage.fromJson(payload.newRecord));
            }
          },
        );

    if (onTyping != null) {
      channel.onBroadcast(
        event: 'typing',
        callback: (payload) {
          final inner = payload['payload'];
          final data = inner is Map<String, dynamic> ? inner : payload;
          final userId = data['userId'] as String?;
          if (userId != null) {
            onTyping(userId, data['isTyping'] == true);
          }
        },
      );
    }

    channel.subscribe();
    return channel;
  }

  Future<void> broadcastTyping({
    required RealtimeChannel? channel,
    required String userId,
    required bool isTyping,
  }) async {
    if (channel == null) return;
    try {
      await channel.sendBroadcastMessage(
        event: 'typing',
        payload: {'userId': userId, 'isTyping': isTyping},
      );
    } catch (_) {
      // Typing indicator failures stay non-fatal.
    }
  }

  Future<void> closeChannel(RealtimeChannel? channel) async {
    if (channel == null) return;
    try {
      await _supabaseService.clientOrNull?.removeChannel(channel);
    } catch (_) {
      // Ignore cleanup issues on dispose.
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
