import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/auth_session_state.dart';
import '../../models/user_profile.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../routing/app_routes.dart';
import '../../theme/pasu_colors.dart';
import '../../theme/pasu_spacing.dart';
import '../../widgets/pasu_app_bar.dart';
import '../../widgets/pasu_badge.dart';
import '../../widgets/pasu_button.dart';
import '../../widgets/pasu_card.dart';
import '../../widgets/pasu_state_views.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out of Pasu?'),
        content: const Text(
          'Your encrypted session will be cleared from this device.',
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
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: PasuAppBar(
        title: 'Profile',
        subtitle: 'Account & Farming Profile',
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.push(AppRoutes.notifications),
          ),
        ],
      ),
      body: switch (authState.status) {
        AuthStatus.initializing => const PasuLoadingView(
          message: 'Restoring your Pasu session...',
        ),
        AuthStatus.unauthenticated => _GuestProfileView(themeMode: themeMode),
        AuthStatus.authenticated || AuthStatus.passwordRecovery =>
          _AuthenticatedProfileView(
            authState: authState,
            onSignOut: () => _confirmSignOut(context, ref),
          ),
      },
    );
  }
}

class _GuestProfileView extends ConsumerWidget {
  const _GuestProfileView({required this.themeMode});

  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: PasuSpacing.screenPadding,
      children: [
        PasuCard(
          showLimeAccent: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PasuBadge(
                label: 'Guest mode',
                tone: PasuBadgeTone.neutral,
                icon: Icons.person_outline_rounded,
              ),
              const SizedBox(height: PasuSpacing.sm),
              Text(
                'One Pasu account for buying & selling.',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: PasuSpacing.xs),
              Text(
                'Sign in or register to save favourite cattle, message verified sellers, '
                'and set up your farming profile to publish listings.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: PasuSpacing.md),
              PasuButton(
                label: 'Sign in',
                icon: Icons.login_rounded,
                fullWidth: true,
                onPressed: () => context.push(AppRoutes.login),
              ),
              const SizedBox(height: PasuSpacing.xs),
              PasuButton(
                label: 'Create account',
                icon: Icons.person_add_alt_1_outlined,
                variant: PasuButtonVariant.tonal,
                fullWidth: true,
                onPressed: () => context.push(AppRoutes.register),
              ),
            ],
          ),
        ),
        const SizedBox(height: PasuSpacing.md),
        PasuCard(
          padding: EdgeInsets.zero,
          child: ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: const Text('Appearance'),
            subtitle: Text('Current: ${themeMode.name}'),
            trailing: const Icon(Icons.sync_rounded),
            onTap: () => ref.read(themeModeProvider.notifier).cycleThemeMode(),
          ),
        ),
      ],
    );
  }
}

class _AuthenticatedProfileView extends ConsumerWidget {
  const _AuthenticatedProfileView({
    required this.authState,
    required this.onSignOut,
  });

  final AuthSessionState authState;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = authState.profile;
    final user = authState.user;

    if (profile == null) {
      if (authState.isSyncingProfile) {
        return const PasuLoadingView(message: 'Loading your profile...');
      }
      return Padding(
        padding: PasuSpacing.screenPadding,
        child: PasuErrorView(
          title: 'Profile unavailable',
          message:
              authState.errorMessage ??
              'Could not load your profile details from Supabase.',
          onRetry: () => ref.read(authProvider.notifier).refreshProfile(),
        ),
      );
    }

    final completedSteps =
        (profile.isProfileComplete ? 1 : 0) +
        (profile.farmingProfile.isComplete ? 1 : 0);

    return RefreshIndicator(
      onRefresh: () => ref.read(authProvider.notifier).refreshProfile(),
      child: ListView(
        padding: PasuSpacing.screenPadding,
        children: [
          if (profile.isSuspended) ...[
            PasuErrorView(
              title: 'Account suspended',
              message:
                  profile.suspensionReason ??
                  'Contact hello@pasu.lk for assistance regarding your account status.',
            ),
            const SizedBox(height: PasuSpacing.md),
          ],
          PasuCard(
            showLimeAccent: profile.isSellerReady,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: PasuColors.limeTint,
                      child: Text(
                        profile.initials,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: PasuColors.forestGreen,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: PasuSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.displayName,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            profile.email.isNotEmpty
                                ? profile.email
                                : (user?.email ?? ''),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (profile.phoneNumber.isNotEmpty)
                            Text(
                              profile.phoneNumber,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: PasuSpacing.sm),
                Wrap(
                  spacing: PasuSpacing.xs,
                  runSpacing: PasuSpacing.xs,
                  children: [
                    PasuBadge(
                      label: profile.isVerified
                          ? 'Verified seller'
                          : 'Buyer & Seller',
                      tone: profile.isVerified
                          ? PasuBadgeTone.success
                          : PasuBadgeTone.neutral,
                      icon: profile.isVerified
                          ? Icons.verified_user_outlined
                          : Icons.storefront_outlined,
                    ),
                    if ((profile.district ?? '').isNotEmpty)
                      PasuBadge(
                        label: [
                          if ((profile.city ?? '').isNotEmpty) profile.city!,
                          profile.district!,
                        ].join(', '),
                        tone: PasuBadgeTone.neutral,
                        icon: Icons.location_on_outlined,
                      ),
                    if (profile.isAdmin)
                      const PasuBadge(
                        label: 'Admin',
                        tone: PasuBadgeTone.primary,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: PasuSpacing.md),
          _SellerReadinessCard(
            profile: profile,
            completedSteps: completedSteps,
          ),
          if (profile.farmingProfile.isComplete) ...[
            const SizedBox(height: PasuSpacing.md),
            _FarmingSummaryCard(profile: profile),
          ],
          const SizedBox(height: PasuSpacing.md),
          PasuCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: const Text('Personal & Location Details'),
                  subtitle: Text(
                    profile.isProfileComplete
                        ? '${profile.city}, ${profile.district}'
                        : 'Add contact and district details',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppRoutes.editProfile),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.agriculture_outlined),
                  title: const Text('Farming Profile'),
                  subtitle: Text(
                    profile.farmingProfile.isComplete
                        ? '${profile.farmingProfile.farmName} · ${profile.farmingProfile.herdSize} cattle'
                        : 'Required before publishing seller listings',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppRoutes.farmingProfile),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: const Text('Account & Security Settings'),
                  subtitle: const Text('Theme, password & session security'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppRoutes.accountSettings),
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
            onPressed: onSignOut,
          ),
          const SizedBox(height: PasuSpacing.xl),
        ],
      ),
    );
  }
}

class _SellerReadinessCard extends StatelessWidget {
  const _SellerReadinessCard({
    required this.profile,
    required this.completedSteps,
  });

  final UserProfile profile;
  final int completedSteps;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ready = profile.isSellerReady;

    return PasuCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Seller Readiness',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              PasuBadge(
                label: ready ? 'Ready to sell' : '$completedSteps / 2 complete',
                tone: ready ? PasuBadgeTone.success : PasuBadgeTone.warning,
              ),
            ],
          ),
          const SizedBox(height: PasuSpacing.xs),
          Text(
            ready
                ? 'Your personal, location, and farming profile details are complete.'
                : 'Complete your core contact details and farming profile before accessing full seller functionality.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: PasuSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(PasuSpacing.radiusPill),
            child: LinearProgressIndicator(
              value: completedSteps / 2,
              minHeight: 8,
              backgroundColor: scheme.surfaceContainerHigh,
            ),
          ),
          const SizedBox(height: PasuSpacing.sm),
          _ChecklistTile(
            label: 'Personal contact & Sri Lankan location',
            done: profile.isProfileComplete,
            onTap: () => context.push(AppRoutes.editProfile),
          ),
          _ChecklistTile(
            label: 'Detailed farming profile',
            done: profile.farmingProfile.isComplete,
            onTap: () => context.push(AppRoutes.farmingProfile),
          ),
        ],
      ),
    );
  }
}

class _ChecklistTile extends StatelessWidget {
  const _ChecklistTile({
    required this.label,
    required this.done,
    required this.onTap,
  });

  final String label;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(PasuSpacing.radiusSm),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(
              done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
              size: 20,
              color: done ? scheme.primary : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: PasuSpacing.xs),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _FarmingSummaryCard extends StatelessWidget {
  const _FarmingSummaryCard({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final farm = profile.farmingProfile;
    return PasuCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                farm.farmName,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              PasuBadge(
                label: farm.farmingType,
                tone: PasuBadgeTone.success,
              ),
            ],
          ),
          const SizedBox(height: PasuSpacing.xs),
          Text(
            '${farm.herdSize} cattle · ${farm.yearsExperience} yrs experience',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: PasuSpacing.sm),
          Wrap(
            spacing: PasuSpacing.xs,
            runSpacing: PasuSpacing.xs,
            children: farm.primaryBreeds
                .map(
                  (breed) => PasuBadge(
                    label: breed,
                    tone: PasuBadgeTone.neutral,
                  ),
                )
                .toList(),
          ),
          if (farm.bio.isNotEmpty) ...[
            const SizedBox(height: PasuSpacing.sm),
            Text(
              farm.bio,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
