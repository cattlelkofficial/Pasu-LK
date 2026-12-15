import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_error.dart';
import '../../models/app_notification.dart';
import '../../providers/auth_provider.dart';
import '../../providers/communication_provider.dart';
import '../../providers/service_providers.dart';
import '../../routing/app_routes.dart';
import '../../theme/pasu_colors.dart';
import '../../theme/pasu_spacing.dart';
import '../../widgets/pasu_app_bar.dart';
import '../../widgets/pasu_badge.dart';
import '../../widgets/pasu_card.dart';
import '../../widgets/pasu_motion.dart';
import '../../widgets/pasu_state_views.dart';

/// User notifications feed backed by `public.notifications`.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _markingAll = false;

  Future<void> _markAllRead() async {
    if (_markingAll) return;
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() => _markingAll = true);
    try {
      await container.read(notificationsRepositoryProvider).markAllAsRead();
      container.invalidate(notificationsProvider);
    } on AppError catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to mark notifications as read.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _markingAll = false);
      }
    }
  }

  Future<void> _handleTap(AppNotification item) async {
    if (!item.isRead) {
      final container = ProviderScope.containerOf(context, listen: false);
      try {
        await container
            .read(notificationsRepositoryProvider)
            .markAsRead(item.id);
        container.invalidate(notificationsProvider);
      } on AppError catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(error.message)));
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Unable to update notification.')),
          );
        }
      }
    }

    if (!mounted) return;
    final router = GoRouter.maybeOf(context);
    if (router == null) return;

    final type = item.notificationType.toLowerCase();
    if (type.contains('message') || type.contains('chat')) {
      router.go(AppRoutes.messages);
    } else if (type.contains('enquir')) {
      router.push(AppRoutes.sellerEnquiries);
    } else if (type.contains('listing') || type.contains('verif')) {
      router.push(AppRoutes.sellerDashboard);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final notificationsAsync = ref.watch(notificationsProvider);
    final unread = ref.watch(unreadNotificationCountProvider);

    return Scaffold(
      appBar: PasuAppBar(
        title: 'Notifications',
        subtitle: 'Alerts, enquiries & messages',
        showBrandMark: false,
        actions: [
          if (auth.isAuthenticated && unread > 0)
            Padding(
              padding: const EdgeInsets.only(right: PasuSpacing.xs),
              child: TextButton(
                style: TextButton.styleFrom(
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: _markingAll ? null : _markAllRead,
                child: const Text('Mark all read'),
              ),
            ),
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
                      icon: Icons.notifications_none_rounded,
                      title: 'Sign in for notifications',
                      description: 'Get notified when buyers send enquiries, message you about cattle, or when listings are verified.',
                      actionLabel: 'Sign in',
                      onAction: () => GoRouter.maybeOf(context)?.push(
                        Uri(
                          path: AppRoutes.login,
                          queryParameters: {'from': AppRoutes.notifications},
                        ).toString(),
                      ),
                    ),
                  ),
                ),
              ),
            )
          : notificationsAsync.when(
              loading: () =>
                  const PasuLoadingView(message: 'Loading notifications...'),
              error: (error, _) => RefreshIndicator(
                onRefresh: () async => ref.invalidate(notificationsProvider),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: PasuSpacing.screenPadding,
                  children: [
                    PasuErrorView(
                      title: 'Could not load notifications',
                      message: AppError.userMessage(error),
                      onRetry: () => ref.invalidate(notificationsProvider),
                    ),
                  ],
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () async =>
                        ref.invalidate(notificationsProvider),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: PasuSpacing.screenPadding,
                      children: const [
                        PasuEmptyView(
                          icon: Icons.notifications_none_rounded,
                          title: 'No notifications yet',
                          description: 'Buyer enquiries, direct messages, and listing updates will appear here.',
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async => ref.invalidate(notificationsProvider),
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: PasuSpacing.screenPadding,
                    itemCount: items.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: PasuSpacing.sm),
                    itemBuilder: (context, index) => PasuFadeSlideIn(
                      index: index,
                      child: _NotificationTile(
                        item: items[index],
                        onTap: () => _handleTap(items[index]),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});

  final AppNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final icon = _iconForType(item.notificationType);
    final timestamp = DateFormat('d MMM · HH:mm')
        .format(item.createdAt.toLocal());

    return PasuCard(
      onTap: onTap,
      borderColor: item.isRead ? null : scheme.primary.withValues(alpha: 0.35),
      backgroundColor: item.isRead
          ? scheme.surface
          : PasuColors.primarySoft.withValues(alpha: 0.35),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: item.isRead
                  ? PasuColors.surfaceMuted
                  : PasuColors.primarySoft,
              borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
            ),
            child: Icon(
              icon,
              size: 20,
              color: item.isRead ? scheme.onSurfaceVariant : scheme.primary,
            ),
          ),
          const SizedBox(width: PasuSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title.isNotEmpty
                            ? item.title
                            : 'Marketplace update',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: item.isRead
                              ? FontWeight.w600
                              : FontWeight.w700,
                        ),
                      ),
                    ),
                    if (!item.isRead)
                      const Padding(
                        padding: EdgeInsets.only(left: 6),
                        child: PasuBadge(
                          label: 'New',
                          tone: PasuBadgeTone.primary,
                          compact: true,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  item.message,
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  timestamp,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static IconData _iconForType(String type) {
    final lower = type.toLowerCase();
    if (lower.contains('message') || lower.contains('chat')) {
      return Icons.chat_bubble_outline_rounded;
    }
    if (lower.contains('enquir')) {
      return Icons.assignment_outlined;
    }
    if (lower.contains('verif') || lower.contains('listing')) {
      return Icons.verified_outlined;
    }
    return Icons.notifications_outlined;
  }
}
