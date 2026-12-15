import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/auth_provider.dart';
import '../../providers/service_providers.dart';
import '../../routing/app_routes.dart';
import '../../theme/pasu_spacing.dart';
import '../../widgets/pasu_app_bar.dart';
import '../../widgets/pasu_badge.dart';
import '../../widgets/pasu_button.dart';
import '../../widgets/pasu_card.dart';
import '../../widgets/pasu_menu_tile.dart';
import '../../widgets/pasu_motion.dart';
import '../../widgets/pasu_overlays.dart';

class AccountSettingsScreen extends ConsumerWidget {
  const AccountSettingsScreen({super.key});

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showPasuDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out of Pasu?'),
        content: const Text(
          'You will need to sign in again to access listings and messages.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authProvider.notifier).signOut();
      if (context.mounted) {
        context.go(AppRoutes.home);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    final authState = ref.watch(authProvider);

    return Scaffold(
      appBar: const PasuAppBar(
        title: 'Account Settings',
        subtitle: 'Security & Session',
        showBrandMark: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: PasuSpacing.screenPadding,
          children: [
            PasuFadeSlideIn(
              child: PasuCard(
                padding: const EdgeInsets.symmetric(vertical: PasuSpacing.xxs),
                child: Column(
                  children: [
                    if (authState.isAuthenticated)
                      PasuMenuTile(
                        icon: Icons.lock_reset_rounded,
                        title: 'Change password',
                        subtitle: 'Update the password for your Pasu account',
                        onTap: () => context.push(AppRoutes.resetPassword),
                      ),
                    PasuMenuTile(
                      icon: Icons.verified_user_outlined,
                      title: 'Session persistence',
                      subtitle:
                          'Encrypted via Android KeyStore · ${config.maskedHost}',
                      badgeLabel: authState.isAuthenticated
                          ? 'Active'
                          : 'Signed out',
                      badgeTone: authState.isAuthenticated
                          ? PasuBadgeTone.success
                          : PasuBadgeTone.neutral,
                      showDivider: false,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: PasuSpacing.lg),
            if (authState.isAuthenticated)
              PasuButton(
                label: 'Sign out',
                icon: Icons.logout_rounded,
                variant: PasuButtonVariant.outlined,
                fullWidth: true,
                onPressed: () => _confirmSignOut(context, ref),
              )
            else
              PasuButton(
                label: 'Sign in',
                icon: Icons.login_rounded,
                fullWidth: true,
                onPressed: () => context.push(AppRoutes.login),
              ),
          ],
        ),
      ),
    );
  }
}
