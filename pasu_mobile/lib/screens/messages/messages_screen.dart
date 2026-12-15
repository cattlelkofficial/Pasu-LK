import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/notification_bell_button.dart';
import '../../models/app_error.dart';
import '../../models/chat_models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/communication_provider.dart';
import '../../providers/service_providers.dart';
import '../../routing/app_routes.dart';
import '../../services/formatting_service.dart';
import '../../theme/pasu_colors.dart';
import '../../theme/pasu_spacing.dart';
import '../../theme/pasu_typography.dart';
import '../../widgets/pasu_app_bar.dart';
import '../../widgets/pasu_badge.dart';
import '../../widgets/pasu_button.dart';
import '../../widgets/pasu_card.dart';
import '../../widgets/pasu_motion.dart';
import '../../widgets/pasu_overlays.dart';
import '../../widgets/pasu_state_views.dart';

/// Private buyer-seller inbox and offline assistant configuration screen.
class MessagesScreen extends ConsumerWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final viewerId = auth.user?.id;
    final conversationsAsync = ref.watch(conversationsProvider);
    final aiSettingsAsync = ref.watch(aiReplySettingsProvider);

    return Scaffold(
      appBar: PasuAppBar(
        title: 'Messages',
        subtitle: auth.isAuthenticated
            ? 'Buyer & seller conversations'
            : 'Private cattle messaging',
        actions: [
          if (auth.isAuthenticated)
            IconButton(
              tooltip: 'Offline assistant settings',
              icon: const Icon(Icons.smart_toy_outlined),
              onPressed: () => showAiReplySettingsSheet(
                context: context,
                ref: ref,
                initialSettings:
                    aiSettingsAsync.asData?.value ?? const AiReplySettings(),
              ),
            ),
          const NotificationBellButton(),
        ],
      ),
      body: !auth.isAuthenticated
          ? LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: PasuSpacing.screenPadding,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - PasuSpacing.xxl).clamp(
                      0,
                      double.infinity,
                    ),
                  ),
                  child: Center(
                    child: PasuEmptyView(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: 'Sign in for private messages',
                      description: 'Message cattle sellers directly, share health photos, and manage incoming buyer enquiries in real time.',
                      actionLabel: 'Sign in',
                      onAction: () => GoRouter.maybeOf(context)?.push(
                        Uri(
                          path: AppRoutes.login,
                          queryParameters: {'from': AppRoutes.messages},
                        ).toString(),
                      ),
                    ),
                  ),
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(conversationsProvider);
                ref.invalidate(aiReplySettingsProvider);
              },
              child: conversationsAsync.when(
                loading: () =>
                    const PasuLoadingView(message: 'Loading conversations...'),
                error: (error, _) => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: PasuSpacing.screenPadding,
                  children: [
                    PasuErrorView(
                      title: 'Unable to load inbox',
                      message: AppError.userMessage(error),
                      onRetry: () => ref.invalidate(conversationsProvider),
                    ),
                  ],
                ),
                data: (conversations) {
                  final aiSettings =
                      aiSettingsAsync.asData?.value ?? const AiReplySettings();

                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: PasuSpacing.screenPadding,
                    children: [
                      PasuFadeSlideIn(
                        index: 0,
                        child: _AiStatusBanner(
                          settings: aiSettings,
                          onTap: () => showAiReplySettingsSheet(
                            context: context,
                            ref: ref,
                            initialSettings: aiSettings,
                          ),
                        ),
                      ),
                      const SizedBox(height: PasuSpacing.md),
                      if (conversations.isEmpty)
                        PasuEmptyView(
                          icon: Icons.chat_bubble_outline_rounded,
                          title: 'No conversations yet',
                          description: 'Browse cattle listings and tap Message Seller to start a direct chat.',
                          actionLabel: 'Explore Cattle',
                          onAction: () =>
                              GoRouter.maybeOf(context)?.go(AppRoutes.explore),
                        )
                      else
                        for (var i = 0; i < conversations.length; i++) ...[
                          PasuFadeSlideIn(
                            index: i + 1,
                            child: _ConversationCard(
                              conversation: conversations[i],
                              viewerId: viewerId,
                              onTap: () => GoRouter.maybeOf(context)?.push(
                                AppRoutes.conversationPath(conversations[i].id),
                                extra: conversations[i],
                              ),
                            ),
                          ),
                          if (i < conversations.length - 1)
                            const SizedBox(height: PasuSpacing.sm),
                        ],
                    ],
                  );
                },
              ),
            ),
    );
  }
}

class _AiStatusBanner extends StatelessWidget {
  const _AiStatusBanner({required this.settings, required this.onTap});

  final AiReplySettings settings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final active = settings.aiAssistantEnabled && settings.aiAutoReplyEnabled;
    final minutes = (settings.aiReplyTimeoutSeconds / 60).round();

    return PasuCard(
      onTap: onTap,
      backgroundColor: active ? PasuColors.primarySoft : scheme.surface,
      borderColor: active ? PasuColors.successBorder : null,
      padding: const EdgeInsets.symmetric(
        horizontal: PasuSpacing.md,
        vertical: PasuSpacing.sm + 2,
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: active ? PasuColors.primary : PasuColors.surfaceMuted,
              borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
            ),
            child: Icon(
              Icons.smart_toy_outlined,
              size: 20,
              color: active ? Colors.white : scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: PasuSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Offline AI Assistant',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  active
                      ? 'Auto-replies after $minutes min when you are offline'
                      : settings.aiAssistantEnabled
                      ? 'Assistant ready · auto-reply off'
                      : 'Tap to enable offline auto-replies',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: PasuSpacing.xs),
          PasuBadge(
            label: active ? 'Active' : 'Off',
            tone: active ? PasuBadgeTone.success : PasuBadgeTone.neutral,
            compact: true,
          ),
        ],
      ),
    );
  }
}

class _ConversationCard extends StatelessWidget {
  const _ConversationCard({
    required this.conversation,
    required this.viewerId,
    required this.onTap,
  });

  final ChatConversation conversation;
  final String? viewerId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final partner = conversation.partnerName(viewerId);
    final isOnline = conversation.isPartnerOnline(viewerId);
    final initial = partner.isNotEmpty ? partner[0].toUpperCase() : 'P';
    final timestamp = conversation.lastMessageAt != null
        ? _formatTimestamp(conversation.lastMessageAt!)
        : '';

    return PasuCard(
      onTap: onTap,
      borderColor: conversation.unreadCount > 0
          ? scheme.primary.withValues(alpha: 0.35)
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: PasuColors.primarySoft,
                  shape: BoxShape.circle,
                  border: Border.all(color: PasuColors.successBorder),
                ),
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: textTheme.titleMedium?.copyWith(
                    color: PasuColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (isOnline)
                Positioned(
                  right: 1,
                  bottom: 1,
                  child: Container(
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                      color: PasuColors.secondary,
                      shape: BoxShape.circle,
                      border: Border.all(color: scheme.surface, width: 2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: PasuSpacing.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        partner,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: conversation.unreadCount > 0
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (timestamp.isNotEmpty) ...[
                      const SizedBox(width: PasuSpacing.sm),
                      Text(
                        timestamp,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  conversation.listingTitle,
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (conversation.listingPriceLkr != null ||
                    conversation.isBlocked ||
                    conversation.unreadCount > 0) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (conversation.listingPriceLkr != null)
                        Expanded(
                          child: Text(
                            FormattingService.formatLkr(
                              conversation.listingPriceLkr!,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: PasuTypography.priceStyle(
                              context,
                              fontSize: 13.5,
                            ),
                          ),
                        )
                      else
                        const Spacer(),
                      if (conversation.listingPriceLkr != null &&
                          (conversation.isBlocked ||
                              conversation.unreadCount > 0))
                        const SizedBox(width: PasuSpacing.xs),
                      if (conversation.isBlocked)
                        const PasuBadge(
                          label: 'Blocked',
                          tone: PasuBadgeTone.error,
                          compact: true,
                        )
                      else if (conversation.unreadCount > 0)
                        PasuBadge(
                          label: '${conversation.unreadCount} unread',
                          tone: PasuBadgeTone.primary,
                          compact: true,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _formatTimestamp(DateTime dt) {
    final local = dt.toLocal();
    final now = DateTime.now();
    if (local.year == now.year &&
        local.month == now.month &&
        local.day == now.day) {
      return DateFormat.Hm().format(local);
    }
    return DateFormat.MMMd().format(local);
  }
}

/// Modal bottom sheet to configure offline AI auto-reply preferences.
Future<void> showAiReplySettingsSheet({
  required BuildContext context,
  required WidgetRef ref,
  required AiReplySettings initialSettings,
}) async {
  final parentMessenger = ScaffoldMessenger.maybeOf(context);
  final saved = await showPasuBottomSheet<bool>(
    context: context,
    builder: (sheetContext) =>
        _AiReplySettingsSheet(initialSettings: initialSettings),
  );
  if (saved == true) {
    parentMessenger?.showSnackBar(
      const SnackBar(content: Text('Offline assistant preferences saved.')),
    );
  }
}

class _AiReplySettingsSheet extends ConsumerStatefulWidget {
  const _AiReplySettingsSheet({required this.initialSettings});

  final AiReplySettings initialSettings;

  @override
  ConsumerState<_AiReplySettingsSheet> createState() =>
      _AiReplySettingsSheetState();
}

class _AiReplySettingsSheetState extends ConsumerState<_AiReplySettingsSheet> {
  static const List<int> _delayOptions = [60, 300, 900, 1800];

  late AiReplySettings _draft;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialSettings;
  }

  Future<void> _save() async {
    if (_saving) return;
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() => _saving = true);
    try {
      await container
          .read(messagingRepositoryProvider)
          .updateAiReplySettings(_draft);
      container.invalidate(aiReplySettingsProvider);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AppError catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to update reply settings.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        PasuSpacing.lg,
        PasuSpacing.sm,
        PasuSpacing.lg,
        PasuSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Offline AI Assistant', style: textTheme.titleLarge),
          const SizedBox(height: PasuSpacing.xxs),
          Text(
            'Automatically answer buyer questions using your verified listing details when you are away.',
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: PasuSpacing.md),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Enable AI assistant'),
            subtitle: const Text('Draft helpful buyer replies while offline'),
            value: _draft.aiAssistantEnabled,
            onChanged: (value) => setState(() {
              _draft = _draft.copyWith(
                aiAssistantEnabled: value,
                aiAutoReplyEnabled: value ? _draft.aiAutoReplyEnabled : false,
              );
            }),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Send replies automatically'),
            subtitle: const Text(
              'Replies only when your status stays away/offline',
            ),
            value: _draft.aiAutoReplyEnabled,
            onChanged: _draft.aiAssistantEnabled
                ? (value) => setState(() {
                    _draft = _draft.copyWith(aiAutoReplyEnabled: value);
                  })
                : null,
          ),
          const SizedBox(height: PasuSpacing.xs),
          Text('Reply wait window', style: textTheme.labelLarge),
          const SizedBox(height: PasuSpacing.xs),
          Wrap(
            spacing: PasuSpacing.xs,
            runSpacing: PasuSpacing.xs,
            children: _delayOptions.map((seconds) {
              final minutes = seconds ~/ 60;
              return ChoiceChip(
                label: Text('$minutes min'),
                selected: _draft.aiReplyTimeoutSeconds == seconds,
                onSelected: _draft.aiAssistantEnabled
                    ? (_) => setState(() {
                        _draft = _draft.copyWith(
                          aiReplyTimeoutSeconds: seconds,
                        );
                      })
                    : null,
              );
            }).toList(),
          ),
          const SizedBox(height: PasuSpacing.lg),
          PasuButton(
            label: 'Save settings',
            fullWidth: true,
            isLoading: _saving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
