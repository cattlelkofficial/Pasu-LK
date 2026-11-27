import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/auth_provider.dart';
import '../../providers/service_providers.dart';
import '../../providers/theme_provider.dart';
import '../../routing/app_routes.dart';
import '../../theme/pasu_spacing.dart';
import '../../widgets/pasu_app_bar.dart';
import '../../widgets/pasu_badge.dart';
import '../../widgets/pasu_button.dart';
import '../../widgets/pasu_card.dart';

class AccountSettingsScreen extends ConsumerWidget {
  const AccountSettingsScreen({super.key});

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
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
        context.go(AppRoutes.profile);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final config = ref.watch(appConfigProvider);
    final authState = ref.watch(authProvider);

    return Scaffold(
      appBar: const PasuAppBar(
        title: 'Account Settings',
        subtitle: 'Preferences & Security',
        showBrandMark: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: PasuSpacing.screenPadding,
          children: [
            PasuCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Appearance',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: PasuSpacing.xs),
                  Text(
                    'Choose how Pasu looks on your Android device.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: PasuSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('System'),
                          icon: Icon(Icons.brightness_auto_outlined),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('Light'),
                          icon: Icon(Icons.light_mode_outlined),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('Dark'),
                          icon: Icon(Icons.dark_mode_outlined),
                        ),
                      ],
                      selected: {themeMode},
                      onSelectionChanged: (selection) {
                        ref
                            .read(themeModeProvider.notifier)
                            .setThemeMode(selection.first);
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: PasuSpacing.md),
            PasuCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.lock_reset_rounded),
                    title: const Text('Change password'),
                    subtitle: const Text(
                      'Update the password for your Pasu account',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppRoutes.resetPassword),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.verified_user_outlined),
                    title: const Text('Session persistence'),
                    subtitle: Text(
                      'Encrypted via Android KeyStore · ${config.maskedHost}',
                    ),
                    trailing: PasuBadge(
                      label: authState.isAuthenticated
                          ? 'Active'
                          : 'Signed out',
                      tone: authState.isAuthenticated
                          ? PasuBadgeTone.success
                          : PasuBadgeTone.neutral,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: PasuSpacing.md),
            PasuButton(
              label: 'Sign out',
              icon: Icons.logout_rounded,
              variant: PasuButtonVariant.outlined,
              fullWidth: true,
              onPressed: () => _confirmSignOut(context, ref),
            ),
          ],
        ),
      ),
    );
  }
}
