import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../config/sri_lanka_constants.dart';
import '../models/auth_session_state.dart';
import '../models/supabase_health_status.dart';
import '../providers/auth_provider.dart';
import '../providers/connectivity_provider.dart';
import '../providers/theme_provider.dart';
import '../routing/app_routes.dart';
import '../services/formatting_service.dart';
import '../theme/pasu_spacing.dart';
import '../theme/pasu_typography.dart';
import '../widgets/pasu_app_bar.dart';
import '../widgets/pasu_badge.dart';
import '../widgets/pasu_button.dart';
import '../widgets/pasu_card.dart';
import '../widgets/pasu_state_views.dart';

/// Phase 2 Foundation hub verifying live Supabase connectivity, theming,
/// reusable UI primitives, Sri Lankan domain formatting, and GoRouter paths.
class FoundationHomeScreen extends ConsumerWidget {
  const FoundationHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectivity = ref.watch(connectivityProvider);
    final authState = ref.watch(authProvider);
    final themeMode = ref.watch(themeModeProvider);
    final scheme = Theme.of(context).colorScheme;
    final profile = authState.profile;

    return Scaffold(
      appBar: PasuAppBar(
        title: 'Pasu',
        subtitle: 'Sri Lankan Livestock Marketplace',
        actions: [
          IconButton(
            tooltip: 'Switch theme (${themeMode.name})',
            icon: Icon(switch (themeMode) {
              ThemeMode.light => Icons.light_mode_outlined,
              ThemeMode.dark => Icons.dark_mode_outlined,
              ThemeMode.system => Icons.brightness_auto_outlined,
            }),
            onPressed: () =>
                ref.read(themeModeProvider.notifier).cycleThemeMode(),
          ),
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.push(AppRoutes.notifications),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(connectivityProvider.notifier).refresh(),
        child: ListView(
          padding: PasuSpacing.screenPadding,
          children: [
            PasuCard(
              showLimeAccent: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const PasuBadge(
                        label: 'Phase 2 · Foundation',
                        tone: PasuBadgeTone.success,
                        icon: Icons.verified_outlined,
                      ),
                      const Spacer(),
                      Text(
                        '${SriLankaConstants.districts.length} Districts',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: PasuSpacing.sm),
                  Text(
                    'Direct cattle trading across Sri Lanka.',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: PasuSpacing.xs),
                  Text(
                    'Unified buyer & seller foundation built on Riverpod, GoRouter, '
                    'Material 3, secure session storage, and the shared Pasu Supabase backend.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: PasuSpacing.md),
                  Wrap(
                    spacing: PasuSpacing.xs,
                    runSpacing: PasuSpacing.xs,
                    children: [
                      if (!authState.isAuthenticated)
                        PasuButton(
                          label: 'Sign in / Register',
                          icon: Icons.login_rounded,
                          onPressed: () => context.push(AppRoutes.login),
                        )
                      else
                        PasuButton(
                          label: profile?.isSellerReady == true
                              ? 'Open profile'
                              : 'Complete farming profile',
                          icon: Icons.person_outline_rounded,
                          onPressed: () => context.go(
                            profile?.isSellerReady == true
                                ? AppRoutes.profile
                                : AppRoutes.farmingProfile,
                          ),
                        ),
                      PasuButton(
                        label: 'Browse shell',
                        icon: Icons.storefront_outlined,
                        variant: PasuButtonVariant.tonal,
                        onPressed: () => context.go(AppRoutes.browse),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: PasuSpacing.md),
            Text(
              'Backend Connectivity',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: PasuSpacing.xs),
            connectivity.when(
              loading: () => const PasuCard(
                child: PasuLoadingView(
                  message: 'Checking Pasu Supabase connectivity...',
                ),
              ),
              error: (error, _) => PasuErrorView(
                title: 'Connectivity check failed',
                message: error.toString(),
                onRetry: () =>
                    ref.read(connectivityProvider.notifier).refresh(),
              ),
              data: (status) => _ConnectivityCard(
                status: status,
                authState: authState,
                onRefresh: () =>
                    ref.read(connectivityProvider.notifier).refresh(),
              ),
            ),
            const SizedBox(height: PasuSpacing.md),
            Text(
              'Sri Lankan Context & Design Tokens',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: PasuSpacing.xs),
            PasuCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Currency & metrics format',
                              style: Theme.of(context).textTheme.labelMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              FormattingService.formatLkr(385000),
                              style: PasuTypography.priceStyle(context),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            FormattingService.formatMilkYield(15),
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            FormattingService.formatAge(ageMonths: 48),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: PasuSpacing.sm),
                  const Divider(),
                  const SizedBox(height: PasuSpacing.sm),
                  Wrap(
                    spacing: PasuSpacing.xs,
                    runSpacing: PasuSpacing.xs,
                    children: const [
                      PasuBadge(
                        label: 'Approved',
                        tone: PasuBadgeTone.success,
                        icon: Icons.check_circle_outline_rounded,
                      ),
                      PasuBadge(
                        label: 'Pending review',
                        tone: PasuBadgeTone.warning,
                        icon: Icons.schedule_rounded,
                      ),
                      PasuBadge(
                        label: 'Action needed',
                        tone: PasuBadgeTone.error,
                        icon: Icons.warning_amber_rounded,
                      ),
                      PasuBadge(
                        label: 'Verified seller',
                        tone: PasuBadgeTone.primary,
                        icon: Icons.verified_user_outlined,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: PasuSpacing.md),
            Text(
              'Navigation Routes Check',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: PasuSpacing.xs),
            PasuCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.account_circle_outlined),
                    title: const Text('Authentication routes'),
                    subtitle: const Text('Login, Register & Password recovery'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppRoutes.login),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.pets_outlined),
                    title: const Text('Listing detail route'),
                    subtitle: const Text('Route template: /cattle/:id'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () =>
                        context.push(AppRoutes.listingDetailPath('preview')),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.notifications_none_rounded),
                    title: const Text('Notifications route'),
                    subtitle: const Text('Route: /notifications'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppRoutes.notifications),
                  ),
                ],
              ),
            ),
            const SizedBox(height: PasuSpacing.xl),
          ],
        ),
      ),
    );
  }
}

class _ConnectivityCard extends StatelessWidget {
  const _ConnectivityCard({
    required this.status,
    required this.authState,
    required this.onRefresh,
  });

  final SupabaseHealthStatus status;
  final AuthSessionState authState;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final badge = !status.isConfigured
        ? const PasuBadge(
            label: 'Not configured',
            tone: PasuBadgeTone.warning,
            icon: Icons.settings_outlined,
          )
        : status.isReachable
        ? const PasuBadge(
            label: 'Live connected',
            tone: PasuBadgeTone.success,
            icon: Icons.cloud_done_outlined,
          )
        : const PasuBadge(
            label: 'Unreachable',
            tone: PasuBadgeTone.error,
            icon: Icons.cloud_off_outlined,
          );

    return PasuCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Supabase Project',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const Spacer(),
              badge,
            ],
          ),
          const SizedBox(height: PasuSpacing.sm),
          _InfoRow(label: 'Host', value: status.host),
          _InfoRow(
            label: 'Auth session',
            value: authState.isAuthenticated
                ? (authState.profile?.displayName ??
                      authState.user?.email ??
                      'Signed in')
                : 'Guest (anon)',
          ),
          if (status.approvedListingCount != null)
            _InfoRow(
              label: 'Approved listings',
              value: '${status.approvedListingCount}',
            ),
          if (status.supportEmail != null)
            _InfoRow(
              label: 'Support address',
              value: status.supportEmail!.replaceAll('"', ''),
            ),
          if (status.maxListingImages != null)
            _InfoRow(
              label: 'Max photos / listing',
              value: '${status.maxListingImages}',
            ),
          if (status.errorMessage != null) ...[
            const SizedBox(height: PasuSpacing.xs),
            Text(
              status.errorMessage!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: PasuSpacing.sm),
          PasuButton(
            label: 'Verify connection',
            icon: Icons.sync_rounded,
            variant: PasuButtonVariant.outlined,
            fullWidth: true,
            onPressed: onRefresh,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(width: PasuSpacing.sm),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
