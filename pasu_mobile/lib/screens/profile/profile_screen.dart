import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/notification_bell_button.dart';
import '../../models/auth_session_state.dart';
import '../../models/user_profile.dart';
import '../../providers/auth_provider.dart';
import '../../routing/app_routes.dart';
import '../../theme/pasu_colors.dart';
import '../../theme/pasu_spacing.dart';
import '../../widgets/pasu_app_bar.dart';
import '../../widgets/pasu_badge.dart';
import '../../widgets/pasu_button.dart';
import '../../widgets/pasu_card.dart';
import '../../widgets/pasu_menu_tile.dart';
import '../../widgets/pasu_motion.dart';
import '../../widgets/pasu_overlays.dart';
import '../../widgets/pasu_state_views.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showPasuDialog<bool>(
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

    return Scaffold(
      appBar: PasuAppBar(
        title: 'Profile',
        subtitle: 'Account & Farming Profile',
        actions: const [NotificationBellButton()],
      ),
      body: switch (authState.status) {
        AuthStatus.initializing => const PasuLoadingView(
          message: 'Restoring your Pasu session...',
        ),
        AuthStatus.unauthenticated => const _GuestProfileView(),
        AuthStatus.authenticated ||
        AuthStatus.passwordRecovery => _AuthenticatedProfileView(
          authState: authState,
          onSignOut: () => _confirmSignOut(context, ref),
        ),
      },
    );
  }
}

class _GuestProfileView extends StatelessWidget {
  const _GuestProfileView();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: PasuSpacing.screenPadding,
      children: [
        PasuFadeSlideIn(
          child: PasuCard(
            padding: const EdgeInsets.all(PasuSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: PasuColors.primarySoft,
                        borderRadius: BorderRadius.circular(
                          PasuSpacing.radiusMd,
                        ),
                      ),
                      child: Icon(
                        Icons.person_outline_rounded,
                        color: scheme.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: PasuSpacing.sm),
                    const Flexible(
                      flex: 0,
                      child: PasuBadge(
                        label: 'Guest mode',
                        tone: PasuBadgeTone.neutral,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: PasuSpacing.md),
                Text(
                  'One Pasu account for buying & selling.',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: PasuSpacing.xs),
                Text(
                  'Sign in or register to save favourite cattle, message verified sellers, '
                  'and set up your farming profile to publish listings.',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: PasuSpacing.lg),
                PasuButton(
                  label: 'Sign in',
                  icon: Icons.login_rounded,
                  fullWidth: true,
                  onPressed: () => context.push(AppRoutes.login),
                ),
                const SizedBox(height: PasuSpacing.sm),
                PasuButton(
                  label: 'Create account',
                  icon: Icons.person_add_alt_1_outlined,
                  variant: PasuButtonVariant.tonal,
                  fullWidth: true,
                  onPressed: () => context.push(AppRoutes.register),
                ),
                const SizedBox(height: PasuSpacing.xs),
                Center(
                  child: TextButton.icon(
                    onPressed: () => context.push(AppRoutes.welcome),
                    icon: const Icon(Icons.explore_outlined, size: 18),
                    label: const Text('How Pasu Works'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: PasuSpacing.md),
        PasuFadeSlideIn(
          index: 1,
          child: PasuCard(
            padding: const EdgeInsets.symmetric(vertical: PasuSpacing.xxs),
            child: PasuMenuTile(
              icon: Icons.bookmark_outline_rounded,
              title: 'Saved Cattle',
              subtitle: 'Shortlisted cattle listings',
              showDivider: false,
              onTap: () => context.push(AppRoutes.saved),
            ),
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
      return Center(
        child: SingleChildScrollView(
          padding: PasuSpacing.screenPadding,
          child: PasuErrorView(
            title: 'Profile unavailable',
            message:
                authState.errorMessage ??
                'Could not load your profile details right now.',
            onRetry: () => ref.read(authProvider.notifier).refreshProfile(),
          ),
        ),
      );
    }

    final completedSteps =
        (profile.isProfileComplete ? 1 : 0) +
        (profile.farmingProfile.isComplete ? 1 : 0);

    return RefreshIndicator(
      onRefresh: () => ref.read(authProvider.notifier).refreshProfile(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: PasuSpacing.screenPadding,
        children: [
          if (profile.isSuspended) ...[
            PasuErrorView(
              title: 'Account suspended',
              message: profile.suspensionReason ?? 'Contact hello@pasu.lk for assistance regarding your account status.',
            ),
            const SizedBox(height: PasuSpacing.md),
          ],
          PasuFadeSlideIn(
            index: 0,
            child: PasuCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: PasuColors.primarySoft,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: PasuColors.successBorder,
                            width: 1.5,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          profile.initials,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: PasuColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      const SizedBox(width: PasuSpacing.md),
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
                  const SizedBox(height: PasuSpacing.md),
                  Wrap(
                    spacing: PasuSpacing.xs,
                    runSpacing: PasuSpacing.xs,
                    children: [
                      const PasuBadge(
                        label: 'Buyer & Seller',
                        tone: PasuBadgeTone.neutral,
                        icon: Icons.storefront_outlined,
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
          ),
          const SizedBox(height: PasuSpacing.md),
          PasuFadeSlideIn(
            index: 1,
            child: _SellerReadinessCard(
              profile: profile,
              completedSteps: completedSteps,
            ),
          ),
          if (profile.farmingProfile.isComplete) ...[
            const SizedBox(height: PasuSpacing.md),
            PasuFadeSlideIn(
              index: 2,
              child: _FarmingSummaryCard(profile: profile),
            ),
          ],
          const SizedBox(height: PasuSpacing.md),
          PasuFadeSlideIn(
            index: 3,
            child: PasuCard(
              padding: const EdgeInsets.symmetric(vertical: PasuSpacing.xxs),
              child: Column(
                children: [
                  PasuMenuTile(
                    icon: Icons.badge_outlined,
                    title: 'Personal & Location Details',
                    subtitle: profile.isProfileComplete
                        ? '${profile.city}, ${profile.district}'
                        : 'Add contact and district details',
                    onTap: () => context.push(AppRoutes.editProfile),
                  ),
                  PasuMenuTile(
                    icon: Icons.agriculture_outlined,
                    title: 'Farming Profile',
                    subtitle: profile.farmingProfile.isComplete
                        ? '${profile.farmingProfile.farmName} · ${profile.farmingProfile.herdSize} cattle'
                        : 'Required before publishing seller listings',
                    onTap: () => context.push(AppRoutes.farmingProfile),
                  ),
                  PasuMenuTile(
                    icon: Icons.bookmark_outline_rounded,
                    title: 'Saved Cattle',
                    subtitle: 'Shortlisted cattle listings',
                    onTap: () => context.push(AppRoutes.saved),
                  ),
                  PasuMenuTile(
                    icon: Icons.storefront_outlined,
                    title: 'Seller Hub',
                    subtitle: 'Manage cattle listings & seller verification',
                    onTap: () => context.push(AppRoutes.sellerDashboard),
                  ),
                  PasuMenuTile(
                    icon: Icons.question_answer_outlined,
                    title: 'Enquiries',
                    subtitle: 'Sent & received cattle questions',
                    onTap: () => context.push(AppRoutes.sellerEnquiries),
                  ),
                  PasuMenuTile(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'Messages & Offline AI',
                    subtitle: 'Private buyer-seller inbox & auto-replies',
                    onTap: () => context.go(AppRoutes.messages),
                  ),
                  PasuMenuTile(
                    icon: Icons.notifications_outlined,
                    title: 'Notifications',
                    subtitle: 'Listing updates, messages & enquiries',
                    onTap: () => context.push(AppRoutes.notifications),
                  ),
                  PasuMenuTile(
                    icon: Icons.settings_outlined,
                    title: 'Account & Security Settings',
                    subtitle: 'Password & session security',
                    showDivider: false,
                    onTap: () => context.push(AppRoutes.accountSettings),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: PasuSpacing.lg),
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
    final targetProgress = completedSteps / 2;

    return PasuCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Seller Readiness',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: PasuSpacing.xs),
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
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: PasuSpacing.sm),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: targetProgress),
            duration: PasuMotion.medium,
            curve: PasuMotion.standardCurve,
            builder: (context, value, _) => ClipRRect(
              borderRadius: BorderRadius.circular(PasuSpacing.radiusPill),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 8,
                backgroundColor: scheme.surfaceContainerHigh,
              ),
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
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Icon(
              done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
              size: 20,
              color: done ? scheme.primary : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: PasuSpacing.xs + 2),
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  farm.farmName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: PasuSpacing.xs),
              Flexible(
                flex: 0,
                child: PasuBadge(
                  label: farm.farmingType,
                  tone: PasuBadgeTone.success,
                ),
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
                  (breed) =>
                      PasuBadge(label: breed, tone: PasuBadgeTone.neutral),
                )
                .toList(),
          ),
          if (farm.bio.isNotEmpty) ...[
            const SizedBox(height: PasuSpacing.sm),
            Text(farm.bio, style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}
