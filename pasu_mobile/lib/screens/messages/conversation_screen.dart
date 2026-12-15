import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/app_error.dart';
import '../../models/chat_models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/communication_provider.dart';
import '../../providers/service_providers.dart';
import '../../repositories/messaging_repository.dart';
import '../../services/formatting_service.dart';
import '../../theme/pasu_colors.dart';
import '../../theme/pasu_spacing.dart';
import '../../theme/pasu_typography.dart';
import '../../widgets/pasu_app_bar.dart';
import '../../widgets/pasu_badge.dart';
import '../../widgets/pasu_motion.dart';
import '../../widgets/pasu_overlays.dart';
import '../../widgets/pasu_state_views.dart';
import '../../widgets/pasu_text_field.dart';

/// Private 1:1 conversation thread with real-time messages, attachments, and moderation.
class ConversationScreen extends ConsumerStatefulWidget {
  const ConversationScreen({
    super.key,
    required this.conversationId,
    this.initialConversation,
  });

  final String conversationId;
  final ChatConversation? initialConversation;

  @override
  ConsumerState<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends ConsumerState<ConversationScreen>
    with WidgetsBindingObserver {
  final TextEditingController _composerController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _imagePicker = ImagePicker();

  late final MessagingRepository _messagingRepo;
  final List<ChatMessage> _liveMessages = [];
  RealtimeChannel? _channel;
  Timer? _typingTimer;
  Timer? _remoteTypingClearTimer;

  XFile? _pendingAttachment;
  Uint8List? _pendingAttachmentPreview;
  bool _sending = false;
  bool _partnerTyping = false;
  bool _markedInitialRead = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _messagingRepo = ref.read(messagingRepositoryProvider);
    _initRealtime();
  }

  void _initRealtime() {
    final userId = ref.read(authProvider).user?.id;
    if (userId == null) return;

    _messagingRepo.updatePresence('online');
    _channel = _messagingRepo.subscribeToConversation(
      conversationId: widget.conversationId,
      onMessage: (message) {
        if (!mounted) return;
        setState(() {
          if (!_liveMessages.any((m) => m.id == message.id)) {
            _liveMessages.add(message);
          }
          _partnerTyping = false;
        });
        if (!message.isFromViewer(userId)) {
          _markMessageReadAndRefresh([message.id]);
        }
        _scrollToBottom();
      },
      onTyping: (senderId, isTyping) {
        if (!mounted || senderId == userId) return;
        _remoteTypingClearTimer?.cancel();
        setState(() => _partnerTyping = isTyping);
        if (isTyping) {
          _remoteTypingClearTimer = Timer(const Duration(seconds: 4), () {
            if (mounted) setState(() => _partnerTyping = false);
          });
        }
      },
    );
  }

  Future<void> _markMessageReadAndRefresh(List<String> messageIds) async {
    await _messagingRepo.markMessagesRead(messageIds);
    if (mounted) {
      ref.invalidate(conversationsProvider);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _messagingRepo.updatePresence('online');
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        _messagingRepo.updatePresence('away');
      case AppLifecycleState.detached:
        _messagingRepo.updatePresence('offline');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _typingTimer?.cancel();
    _remoteTypingClearTimer?.cancel();
    _composerController.dispose();
    _scrollController.dispose();
    _messagingRepo.updatePresence('offline');
    _messagingRepo.closeChannel(_channel);
    super.dispose();
  }

  void _onComposerChanged(String value) {
    final userId = ref.read(authProvider).user?.id;
    if (userId == null || _channel == null) return;

    final repo = ref.read(messagingRepositoryProvider);
    repo.broadcastTyping(
      channel: _channel,
      userId: userId,
      isTyping: value.trim().isNotEmpty,
    );
    _typingTimer?.cancel();
    if (value.trim().isNotEmpty) {
      _typingTimer = Timer(const Duration(seconds: 2), () {
        repo.broadcastTyping(
          channel: _channel,
          userId: userId,
          isTyping: false,
        );
      });
    }
  }

  Future<void> _pickAttachment() async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Selected image could not be read.')),
          );
        }
        return;
      }
      if (bytes.length > MessagingRepository.maxAttachmentBytes) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please choose an image under 5 MB.')),
          );
        }
        return;
      }
      if (!mounted) return;
      setState(() {
        _pendingAttachment = picked;
        _pendingAttachmentPreview = bytes;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to pick image from gallery.')),
        );
      }
    }
  }

  Future<void> _sendMessage() async {
    final text = _composerController.text.trim();
    if (text.isEmpty && _pendingAttachment == null) return;
    if (_sending) return;

    final container = ProviderScope.containerOf(context, listen: false);
    setState(() => _sending = true);
    try {
      final sent = await _messagingRepo.sendMessage(
        conversationId: widget.conversationId,
        body: text,
        attachment: _pendingAttachment,
      );
      container.invalidate(conversationsProvider);
      if (!mounted) return;
      final userId = ref.read(authProvider).user?.id;
      if (userId != null) {
        _messagingRepo.broadcastTyping(
          channel: _channel,
          userId: userId,
          isTyping: false,
        );
      }
      _composerController.clear();
      setState(() {
        _pendingAttachment = null;
        _pendingAttachmentPreview = null;
        if (!_liveMessages.any((m) => m.id == sent.id)) {
          _liveMessages.add(sent);
        }
      });
      _scrollToBottom();
    } on AppError catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to send message right now. Please try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleMenuAction(String action) async {
    final container = ProviderScope.containerOf(context, listen: false);
    switch (action) {
      case 'handover':
        try {
          await _messagingRepo.handoverConversation(widget.conversationId);
          container.invalidate(conversationsProvider);
          container.invalidate(aiReplySettingsProvider);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('You have taken over this conversation.'),
              ),
            );
          }
        } on AppError catch (error) {
          if (mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(error.message)));
          }
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Unable to take over conversation.'),
              ),
            );
          }
        }
      case 'block':
        final confirmed = await showPasuDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Block conversation?'),
            content: const Text(
              'Neither participant will be able to send new messages in this thread.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Block'),
              ),
            ],
          ),
        );
        if (confirmed != true || !mounted) return;
        try {
          await _messagingRepo.blockConversation(widget.conversationId);
          container.invalidate(conversationsProvider);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Conversation blocked.')),
            );
          }
        } on AppError catch (error) {
          if (mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(error.message)));
          }
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Unable to block conversation.')),
            );
          }
        }
      case 'report':
        await _openReportDialog();
    }
  }

  Future<void> _openReportDialog() async {
    final reason = await showPasuDialog<String>(
      context: context,
      builder: (_) => const _ReportConversationDialog(),
    );
    if (reason == null || reason.isEmpty || !mounted) return;

    try {
      await _messagingRepo.reportConversation(
        conversationId: widget.conversationId,
        reason: reason,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Thank you. Your report has been submitted.'),
          ),
        );
      }
    } on AppError catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to submit report right now.')),
        );
      }
    }
  }

  void _markLoadedIncomingRead(List<ChatMessage> messages, String? viewerId) {
    if (_markedInitialRead || viewerId == null) return;
    final incomingIds = messages
        .where((m) => !m.isFromViewer(viewerId))
        .map((m) => m.id)
        .toList();
    if (incomingIds.isEmpty) return;
    _markedInitialRead = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _markMessageReadAndRefresh(incomingIds);
    });
  }

  @override
  Widget build(BuildContext context) {
    final viewerId = ref.watch(authProvider.select((s) => s.user?.id));
    final conversations = ref.watch(conversationsProvider).asData?.value;
    ChatConversation? conversation = widget.initialConversation;
    if (conversations != null) {
      for (final item in conversations) {
        if (item.id == widget.conversationId) {
          conversation = item;
          break;
        }
      }
    }

    final messagesAsync = ref.watch(
      conversationMessagesProvider(widget.conversationId),
    );
    final isBlocked = conversation?.isBlocked ?? false;
    final partnerName = conversation?.partnerName(viewerId) ?? 'Conversation';
    final isOnline = conversation?.isPartnerOnline(viewerId) ?? false;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: PasuAppBar(
        title: partnerName,
        subtitle: _partnerTyping
            ? 'Typing...'
            : isOnline
            ? 'Online now'
            : (conversation?.listingTitle ?? 'Direct marketplace chat'),
        showBrandMark: false,
        actions: [
          PopupMenuButton<String>(
            onSelected: _handleMenuAction,
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'handover',
                child: Text('Take over from AI'),
              ),
              const PopupMenuItem(
                value: 'report',
                child: Text('Report conversation'),
              ),
              if (!isBlocked)
                const PopupMenuItem(
                  value: 'block',
                  child: Text('Block conversation'),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (conversation != null)
            _ListingContextStrip(conversation: conversation),
          if (isBlocked)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: PasuSpacing.md,
                vertical: PasuSpacing.xs + 2,
              ),
              decoration: const BoxDecoration(
                color: PasuColors.errorBg,
                border: Border(
                  bottom: BorderSide(color: PasuColors.errorBorder),
                ),
              ),
              child: Text(
                'This conversation has been blocked. New messages are disabled.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: PasuColors.errorLight,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          Expanded(
            child: messagesAsync.when(
              loading: () =>
                  const PasuLoadingView(message: 'Loading messages...'),
              error: (error, _) => Center(
                child: SingleChildScrollView(
                  padding: PasuSpacing.screenPadding,
                  child: PasuErrorView(
                    title: 'Could not load conversation',
                    message: AppError.userMessage(error),
                    onRetry: () => ref.invalidate(
                      conversationMessagesProvider(widget.conversationId),
                    ),
                  ),
                ),
              ),
              data: (initialMessages) {
                _markLoadedIncomingRead(initialMessages, viewerId);
                final combined = _mergeMessages(initialMessages, _liveMessages);

                if (combined.isEmpty) {
                  return LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      padding: PasuSpacing.screenPadding,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (constraints.maxHeight - PasuSpacing.xxl)
                              .clamp(0, double.infinity),
                        ),
                        child: const Center(
                          child: PasuEmptyView(
                            icon: Icons.chat_bubble_outline_rounded,
                            title: 'Start the conversation',
                            description: 'Introduce yourself or ask about vaccination records, milk yield, or viewing times.',
                          ),
                        ),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  controller: _scrollController,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: PasuSpacing.screenPadding,
                  itemCount: combined.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: PasuSpacing.xs + 2),
                  itemBuilder: (context, index) {
                    final message = combined[index];
                    return _MessageBubble(
                      message: message,
                      isMine: message.isFromViewer(viewerId),
                      onLoadAttachmentUrl: (path) => ref
                          .read(messagingRepositoryProvider)
                          .getAttachmentSignedUrl(path),
                    );
                  },
                );
              },
            ),
          ),
          if (!isBlocked)
            SafeArea(
              top: false,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.surface,
                  boxShadow: PasuShadows.dock,
                  border: Border(top: BorderSide(color: scheme.outlineVariant)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    PasuSpacing.sm,
                    PasuSpacing.xs + 2,
                    PasuSpacing.sm,
                    PasuSpacing.xs + 2,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_pendingAttachmentPreview != null)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: PasuSpacing.xs,
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  PasuSpacing.radiusSm,
                                ),
                                child: Image.memory(
                                  _pendingAttachmentPreview!,
                                  width: 52,
                                  height: 52,
                                  fit: BoxFit.cover,
                                  cacheWidth: 200,
                                  gaplessPlayback: true,
                                ),
                              ),
                              const SizedBox(width: PasuSpacing.xs),
                              Expanded(
                                child: Text(
                                  _pendingAttachment?.name ?? 'Selected photo',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove image',
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () => setState(() {
                                  _pendingAttachment = null;
                                  _pendingAttachmentPreview = null;
                                }),
                              ),
                            ],
                          ),
                        ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          IconButton(
                            tooltip: 'Attach image',
                            onPressed: _sending ? null : _pickAttachment,
                            icon: const Icon(
                              Icons.add_photo_alternate_outlined,
                            ),
                          ),
                          const SizedBox(width: PasuSpacing.xxs),
                          Expanded(
                            child: TextField(
                              controller: _composerController,
                              onChanged: _onComposerChanged,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _sendMessage(),
                              minLines: 1,
                              maxLines: 4,
                              decoration: InputDecoration(
                                hintText: 'Write a message...',
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                fillColor: scheme.surfaceContainerLow,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    PasuSpacing.radiusXl,
                                  ),
                                  borderSide: BorderSide(
                                    color: scheme.outlineVariant,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    PasuSpacing.radiusXl,
                                  ),
                                  borderSide: BorderSide(
                                    color: scheme.outlineVariant,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    PasuSpacing.radiusXl,
                                  ),
                                  borderSide: BorderSide(
                                    color: scheme.primary,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: PasuSpacing.xs),
                          PasuPressable(
                            enabled: !_sending,
                            pressedScale: 0.92,
                            child: IconButton.filled(
                              tooltip: 'Send message',
                              onPressed: _sending ? null : _sendMessage,
                              icon: AnimatedSwitcher(
                                duration: PasuMotion.fast,
                                child: _sending
                                    ? const SizedBox(
                                        key: ValueKey('sending'),
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: PasuColors.surface,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.send_rounded,
                                        key: ValueKey('send'),
                                      ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  static List<ChatMessage> _mergeMessages(
    List<ChatMessage> fetched,
    List<ChatMessage> live,
  ) {
    final seen = <String>{};
    final result = <ChatMessage>[];
    for (final msg in [...fetched, ...live]) {
      if (seen.add(msg.id)) {
        result.add(msg);
      }
    }
    result.sort((a, b) => a.sentAt.compareTo(b.sentAt));
    return result;
  }
}

class _ListingContextStrip extends StatelessWidget {
  const _ListingContextStrip({required this.conversation});

  final ChatConversation conversation;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        boxShadow: PasuShadows.soft,
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: PasuSpacing.md,
          vertical: PasuSpacing.xs + 2,
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(PasuSpacing.radiusSm),
              ),
              child: Icon(Icons.pets_outlined, size: 17, color: scheme.primary),
            ),
            const SizedBox(width: PasuSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    conversation.listingTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  if (conversation.listingPriceLkr != null)
                    Text(
                      FormattingService.formatLkr(
                        conversation.listingPriceLkr!,
                      ),
                      style: PasuTypography.priceStyle(context, fontSize: 13),
                    ),
                ],
              ),
            ),
            if (conversation.listingId.isNotEmpty) ...[
              const SizedBox(width: PasuSpacing.sm),
              TextButton(
                style: TextButton.styleFrom(
                  backgroundColor: scheme.primaryContainer.withValues(
                    alpha: 0.65,
                  ),
                  foregroundColor: scheme.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: PasuSpacing.sm,
                    vertical: 4,
                  ),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(PasuSpacing.radiusPill),
                  ),
                ),
                onPressed: () =>
                    GoRouter.maybeOf(context)
                        ?.push('/cattle/${conversation.listingId}'),
                child: const Text('View'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.isMine,
    required this.onLoadAttachmentUrl,
  });

  final ChatMessage message;
  final bool isMine;
  final Future<String?> Function(String path) onLoadAttachmentUrl;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final time = DateFormat.Hm().format(message.sentAt.toLocal());

    if (message.isSystem) {
      return Center(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: PasuSpacing.sm,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: PasuColors.surfaceMuted,
            borderRadius: BorderRadius.circular(PasuSpacing.radiusPill),
          ),
          child: Text(
            message.body,
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final bubbleColor = isMine
        ? PasuColors.primarySoft
        : message.isAi
        ? PasuColors.accentSoft
        : PasuColors.surface;
    final borderColor = message.isAi
        ? PasuColors.warningBorder
        : isMine
        ? PasuColors.successBorder
        : PasuColors.borderLight;

    final borderRadius = BorderRadius.only(
      topLeft: const Radius.circular(PasuSpacing.radiusLg),
      topRight: const Radius.circular(PasuSpacing.radiusLg),
      bottomLeft: Radius.circular(isMine ? PasuSpacing.radiusLg : 6),
      bottomRight: Radius.circular(isMine ? 6 : PasuSpacing.radiusLg),
    );

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: borderRadius,
            border: Border.all(color: borderColor),
            boxShadow: PasuShadows.soft,
          ),
          child: Padding(
            padding: const EdgeInsets.all(PasuSpacing.sm + 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (message.isAi) ...[
                  PasuBadge(
                    label: message.aiLabel?.trim().isNotEmpty == true
                        ? message.aiLabel!
                        : 'AI Assistant',
                    tone: PasuBadgeTone.accent,
                    icon: Icons.smart_toy_outlined,
                    compact: true,
                  ),
                  const SizedBox(height: 6),
                ],
                if (message.hasAttachment) ...[
                  _AttachmentPreview(
                    attachmentPath: message.attachmentPath!,
                    onLoadUrl: onLoadAttachmentUrl,
                  ),
                  const SizedBox(height: 6),
                ],
                Text(message.body, style: textTheme.bodyMedium),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    time,
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AttachmentPreview extends StatefulWidget {
  const _AttachmentPreview({
    required this.attachmentPath,
    required this.onLoadUrl,
  });

  final String attachmentPath;
  final Future<String?> Function(String path) onLoadUrl;

  @override
  State<_AttachmentPreview> createState() => _AttachmentPreviewState();
}

class _AttachmentPreviewState extends State<_AttachmentPreview> {
  late final Future<String?> _urlFuture = widget.onLoadUrl(
    widget.attachmentPath,
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _urlFuture,
      builder: (context, snapshot) {
        final url = snapshot.data;
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const PasuSkeletonBox(
            height: 120,
            width: double.infinity,
            borderRadius: PasuSpacing.radiusSm,
          );
        }
        if (url == null || url.isEmpty) {
          return Text(
            'Attachment unavailable',
            style: Theme.of(context).textTheme.bodySmall,
          );
        }
        return InkWell(
          onTap: () => showPasuDialog<void>(
            context: context,
            builder: (_) => Dialog(
              child: InteractiveViewer(
                child: Image.network(url, fit: BoxFit.contain),
              ),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(PasuSpacing.radiusSm),
            child: Image.network(
              url,
              height: 160,
              width: double.infinity,
              fit: BoxFit.cover,
              cacheWidth: 900,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => Container(
                height: 80,
                alignment: Alignment.center,
                color: PasuColors.surfaceMuted,
                child: const Text('Image preview unavailable'),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ReportConversationDialog extends StatefulWidget {
  const _ReportConversationDialog();

  @override
  State<_ReportConversationDialog> createState() =>
      _ReportConversationDialogState();
}

class _ReportConversationDialogState extends State<_ReportConversationDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Report conversation'),
      content: PasuTextField(
        label: 'Reason',
        controller: _controller,
        hintText: 'Describe spam, harassment, or suspicious activity',
        maxLines: 3,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Submit report'),
        ),
      ],
    );
  }
}
