import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/communication_provider.dart';
import '../routing/app_routes.dart';
import '../theme/pasu_colors.dart';

/// App bar notification button displaying a live unread count badge.
class NotificationBellButton extends ConsumerWidget {
  const NotificationBellButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadNotificationCountProvider);

    return IconButton(
      tooltip: 'Notifications',
      onPressed: () => GoRouter.maybeOf(context)?.push(AppRoutes.notifications),
      icon: Badge.count(
        count: unread,
        isLabelVisible: unread > 0,
        backgroundColor: PasuColors.primary,
        textColor: Colors.white,
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}
