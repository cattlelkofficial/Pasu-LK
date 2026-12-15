/// Participant in a private marketplace conversation (`conversation_participants`).
class ChatParticipant {
  const ChatParticipant({
    required this.userId,
    this.fullName,
    this.availabilityStatus = 'offline',
  });

  final String userId;
  final String? fullName;
  final String availabilityStatus;

  bool get isOnline => availabilityStatus.toLowerCase() == 'online';

  factory ChatParticipant.fromJson(Map<String, dynamic> json) {
    final rawProfile = json['profiles'];
    Map<String, dynamic>? profileMap;
    if (rawProfile is Map<String, dynamic>) {
      profileMap = rawProfile;
    } else if (rawProfile is List &&
        rawProfile.isNotEmpty &&
        rawProfile.first is Map<String, dynamic>) {
      profileMap = rawProfile.first as Map<String, dynamic>;
    }

    return ChatParticipant(
      userId: json['user_id'] as String? ?? '',
      fullName: profileMap?['full_name'] as String?,
      availabilityStatus:
          profileMap?['availability_status'] as String? ?? 'offline',
    );
  }
}

/// Conversation thread linked to a cattle listing (`public.conversations`).
class ChatConversation {
  const ChatConversation({
    required this.id,
    required this.listingId,
    this.lastMessageAt,
    this.blockedAt,
    this.blockedBy,
    this.aiHandoverAt,
    this.listingTitle = 'Cattle listing',
    this.listingPriceLkr,
    this.listingSellerId,
    this.participants = const [],
    this.unreadCount = 0,
  });

  final String id;
  final String listingId;
  final DateTime? lastMessageAt;
  final DateTime? blockedAt;
  final String? blockedBy;
  final DateTime? aiHandoverAt;
  final String listingTitle;
  final double? listingPriceLkr;
  final String? listingSellerId;
  final List<ChatParticipant> participants;
  final int unreadCount;

  bool get isBlocked => blockedAt != null;

  ChatParticipant? otherParticipant(String? currentUserId) {
    for (final participant in participants) {
      if (participant.userId != currentUserId) return participant;
    }
    return null;
  }

  String partnerName(String? currentUserId) {
    final other = otherParticipant(currentUserId);
    final name = other?.fullName?.trim() ?? '';
    if (name.isNotEmpty) return name;
    if (listingSellerId != null && other?.userId == listingSellerId) {
      return 'Cattle Seller';
    }
    return 'Interested Buyer';
  }

  bool isPartnerOnline(String? currentUserId) =>
      otherParticipant(currentUserId)?.isOnline ?? false;

  ChatConversation copyWith({int? unreadCount, DateTime? blockedAt}) {
    return ChatConversation(
      id: id,
      listingId: listingId,
      lastMessageAt: lastMessageAt,
      blockedAt: blockedAt ?? this.blockedAt,
      blockedBy: blockedBy,
      aiHandoverAt: aiHandoverAt,
      listingTitle: listingTitle,
      listingPriceLkr: listingPriceLkr,
      listingSellerId: listingSellerId,
      participants: participants,
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }

  factory ChatConversation.fromJson(
    Map<String, dynamic> json, {
    int unreadCount = 0,
  }) {
    final rawListing = json['cow_listings'];
    Map<String, dynamic>? listingMap;
    if (rawListing is Map<String, dynamic>) {
      listingMap = rawListing;
    } else if (rawListing is List &&
        rawListing.isNotEmpty &&
        rawListing.first is Map<String, dynamic>) {
      listingMap = rawListing.first as Map<String, dynamic>;
    }

    final rawParticipants =
        (json['conversation_participants'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(ChatParticipant.fromJson)
            .toList();

    final title = (listingMap?['title'] as String?)?.trim() ?? '';

    return ChatConversation(
      id: json['id'] as String? ?? '',
      listingId: json['listing_id'] as String? ?? '',
      lastMessageAt: _parseDate(json['last_message_at']),
      blockedAt: _parseDate(json['blocked_at']),
      blockedBy: json['blocked_by'] as String?,
      aiHandoverAt: _parseDate(json['ai_handover_at']),
      listingTitle: title.isNotEmpty ? title : 'Cattle listing',
      listingPriceLkr: (listingMap?['asking_price_lkr'] as num?)?.toDouble(),
      listingSellerId: listingMap?['seller_id'] as String?,
      participants: rawParticipants,
      unreadCount: unreadCount,
    );
  }

  static DateTime? _parseDate(Object? value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}

/// Message item matching `public.messages`.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    this.senderId,
    this.senderType = 'human',
    required this.body,
    this.attachmentPath,
    this.attachmentName,
    required this.sentAt,
    this.aiLabel,
  });

  final String id;
  final String conversationId;
  final String? senderId;
  final String senderType;
  final String body;
  final String? attachmentPath;
  final String? attachmentName;
  final DateTime sentAt;
  final String? aiLabel;

  bool get isAi => senderType == 'ai';
  bool get isSystem => senderType == 'system';
  bool get hasAttachment =>
      attachmentPath != null && attachmentPath!.trim().isNotEmpty;

  bool isFromViewer(String? viewerId) =>
      viewerId != null && senderId == viewerId && !isAi && !isSystem;

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String? ?? '',
      conversationId: json['conversation_id'] as String? ?? '',
      senderId: json['sender_id'] as String?,
      senderType: json['sender_type'] as String? ?? 'human',
      body: json['body'] as String? ?? '',
      attachmentPath: json['attachment_path'] as String?,
      attachmentName: json['attachment_name'] as String?,
      sentAt:
          DateTime.tryParse(json['sent_at'] as String? ?? '') ?? DateTime.now(),
      aiLabel: json['ai_label'] as String?,
    );
  }
}

/// User-configured offline AI assistant reply settings stored on `public.profiles`.
class AiReplySettings {
  const AiReplySettings({
    this.aiAssistantEnabled = false,
    this.aiAutoReplyEnabled = false,
    this.aiReplyTimeoutSeconds = 300,
  });

  final bool aiAssistantEnabled;
  final bool aiAutoReplyEnabled;
  final int aiReplyTimeoutSeconds;

  AiReplySettings copyWith({
    bool? aiAssistantEnabled,
    bool? aiAutoReplyEnabled,
    int? aiReplyTimeoutSeconds,
  }) {
    return AiReplySettings(
      aiAssistantEnabled: aiAssistantEnabled ?? this.aiAssistantEnabled,
      aiAutoReplyEnabled: aiAutoReplyEnabled ?? this.aiAutoReplyEnabled,
      aiReplyTimeoutSeconds:
          aiReplyTimeoutSeconds ?? this.aiReplyTimeoutSeconds,
    );
  }

  factory AiReplySettings.fromJson(Map<String, dynamic> json) {
    return AiReplySettings(
      aiAssistantEnabled: json['ai_assistant_enabled'] as bool? ?? false,
      aiAutoReplyEnabled: json['ai_auto_reply_enabled'] as bool? ?? false,
      aiReplyTimeoutSeconds:
          (json['ai_reply_timeout_seconds'] as num?)?.toInt() ?? 300,
    );
  }
}
