import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../components/cattle_filter_chip_strip.dart';
import '../components/cattle_listing_card.dart';
import '../models/cattle_listing.dart';
import '../models/supabase_health_status.dart';
import '../providers/auth_provider.dart';
import '../providers/connectivity_provider.dart';
import '../providers/theme_provider.dart';
import '../routing/app_routes.dart';
import '../theme/pasu_spacing.dart';
import '../widgets/pasu_app_bar.dart';
import '../widgets/pasu_badge.dart';
import '../widgets/pasu_button.dart';
import '../widgets/pasu_card.dart';
import '../widgets/pasu_search_bar_button.dart';
import '../widgets/pasu_section_header.dart';
import '../widgets/pasu_state_views.dart';

/// Clean, off-white Pasu Home dashboard prioritising cattle listings,
/// search, and quick breed filtering while keeping live Supabase state wired.
class FoundationHomeScreen extends ConsumerStatefulWidget {
  const FoundationHomeScreen({super.key});

  @override
  ConsumerState<FoundationHomeScreen> createState() =>
      _FoundationHomeScreenState();
}

class _FoundationHomeScreenState extends ConsumerState<FoundationHomeScreen> {
  String _selectedBreed = 'All';
  final Set<String> _savedIds = <String>{};

  static const List<CattleCategoryChipData> _breedCategories = [
    CattleCategoryChipData(label: 'All', icon: Icons.apps_rounded),
    CattleCategoryChipData(
      label: 'Jersey Cross',
      icon: Icons.water_drop_outlined,
    ),
    CattleCategoryChipData(
      label: 'Friesian Cross',
      icon: Icons.verified_outlined,
    ),
    CattleCategoryChipData(label: 'Sahiwal', icon: Icons.wb_sunny_outlined),
    CattleCategoryChipData(label: 'Ayrshire', icon: Icons.grass_rounded),
    CattleCategoryChipData(label: 'Local Cross', icon: Icons.pets_outlined),
  ];

  // Isolated sample models shown cleanly until Stage C connects live cow_listings feeds.
  static const CattleListing _previewDairyListing = CattleListing(
    id: 'ui-preview-dairy',
    sellerId: 'preview-seller',
    title: 'High-Yield Jersey Cow',
    breed: 'Jersey Cross',
    gender: 'Female',
    estimatedAgeMonths: 48,
    askingPriceLkr: 385000,
    dailyYieldLiters: 15,
    morningYieldLiters: 8.5,
    eveningYieldLiters: 6.5,
    district: 'Kandy',
    city: 'Gampola',
    healthCondition: 'Excellent, calm temperament',
    vaccinationStatus: 'FMD & BQ Up to date',
    pregnancyStatus: '3 months pregnant',
    veterinaryInspectionStatus: 'Approved',
    listingStatus: 'approved',
    sellerName: 'Bandara Dairy Farm',
    sellerVerified: true,
  );

  static const CattleListing _previewBreedingListing = CattleListing(
    id: 'ui-preview-bull',
    sellerId: 'preview-seller-2',
    title: 'Purebred Sahiwal Stud Bull',
    breed: 'Sahiwal',
    gender: 'Male',
    estimatedAgeMonths: 36,
    askingPriceLkr: 440000,
    dailyYieldLiters: 0,
    district: 'Kurunegala',
    city: 'Kuliyapitiya',
    healthCondition: 'Strong frame, active',
    vaccinationStatus: 'Vaccinated',
    veterinaryInspectionStatus: 'Pending',
    listingStatus: 'pending',
    sellerName: 'Wayamba Cattle Care',
    sellerVerified: true,
  );

  void _toggleSaved(String listingId) {
    setState(() {
      if (_savedIds.contains(listingId)) {
        _savedIds.remove(listingId);
      } else {
        _savedIds.add(listingId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final connectivity = ref.watch(connectivityProvider);
    final authState = ref.watch(authProvider);
    final themeMode = ref.watch(themeModeProvider);
    final profile = authState.profile;
    final featuredPrimary = _selectedBreed == 'Sahiwal'
        ? _previewBreedingListing
        : _previewDairyListing;
    final featuredSecondary = _selectedBreed == 'Sahiwal'
        ? _previewDairyListing
        : _previewBreedingListing;

    return Scaffold(
      appBar: PasuAppBar(
        title: 'Pasu',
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
          padding: const EdgeInsets.only(bottom: PasuSpacing.xl),
          children: [
            const SizedBox(height: PasuSpacing.md),
            Padding(
              padding: PasuSpacing.horizontalPadding,
              child: PasuSearchBarButton(
                onTap: () => context.push(AppRoutes.search),
                onFilterTap: () => context.go(AppRoutes.explore),
              ),
            ),
            const SizedBox(height: PasuSpacing.sm),
            CattleBreedChipStrip(
              items: _breedCategories,
              selectedLabel: _selectedBreed,
              onSelected: (label) => setState(() => _selectedBreed = label),
            ),
            const SizedBox(height: PasuSpacing.lg),
            Padding(
              padding: PasuSpacing.horizontalPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PasuSectionHeader(
                    title: 'Featured Cattle',
                    actionLabel: 'See all',
                    onAction: () => context.go(AppRoutes.explore),
                  ),
                  const SizedBox(height: PasuSpacing.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: CattleListingCard(
                          listing: featuredPrimary,
                          layout: CattleCardLayout.grid,
                          isSaved: _savedIds.contains(featuredPrimary.id),
                          onToggleSave: () => _toggleSaved(featuredPrimary.id),
                          onTap: () => context.push(
                            AppRoutes.listingDetailPath(featuredPrimary.id),
                          ),
                        ),
                      ),
                      const SizedBox(width: PasuSpacing.sm),
                      Expanded(
                        child: CattleListingCard(
                          listing: featuredSecondary,
                          layout: CattleCardLayout.grid,
                          isSaved: _savedIds.contains(featuredSecondary.id),
                          onToggleSave: () =>
                              _toggleSaved(featuredSecondary.id),
                          onTap: () => context.push(
                            AppRoutes.listingDetailPath(featuredSecondary.id),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: PasuSpacing.lg),
                  PasuSectionHeader(
                    title: 'Recent Listings',
                    actionLabel: 'Explore',
                    onAction: () => context.go(AppRoutes.explore),
                  ),
                  const SizedBox(height: PasuSpacing.sm),
                  CattleListingCard(
                    listing: featuredPrimary,
                    layout: CattleCardLayout.horizontal,
                    showStatusBadge: true,
                    isSaved: _savedIds.contains(featuredPrimary.id),
                    onToggleSave: () => _toggleSaved(featuredPrimary.id),
                    onTap: () => context.push(
                      AppRoutes.listingDetailPath(featuredPrimary.id),
                    ),
                  ),
                  const SizedBox(height: PasuSpacing.lg),
                  _CompactSellerCard(
                    isAuthenticated: authState.isAuthenticated,
                    isSellerReady: profile?.isSellerReady ?? false,
                    onPrimaryTap: () {
                      if (!authState.isAuthenticated) {
                        context.push(AppRoutes.login);
                      } else if (profile?.isSellerReady == true) {
                        context.push(AppRoutes.createListing);
                      } else {
                        context.push(AppRoutes.farmingProfile);
                      }
                    },
                    onSellerHubTap: () =>
                        context.push(AppRoutes.sellerDashboard),
                  ),
                  const SizedBox(height: PasuSpacing.md),
                  connectivity.when(
                    loading: () => const PasuCard(
                      padding: EdgeInsets.symmetric(
                        horizontal: PasuSpacing.md,
                        vertical: PasuSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: PasuSpacing.sm),
                          Text('Connecting to Supabase...'),
                        ],
                      ),
                    ),
                    error: (error, _) => PasuErrorView(
                      title: 'Connection unavailable',
                      message: error.toString(),
                      onRetry: () =>
                          ref.read(connectivityProvider.notifier).refresh(),
                    ),
                    data: (status) => _CompactConnectivityStrip(
                      status: status,
                      onRefresh: () =>
                          ref.read(connectivityProvider.notifier).refresh(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactSellerCard extends StatelessWidget {
  const _CompactSellerCard({
    required this.isAuthenticated,
    required this.isSellerReady,
    required this.onPrimaryTap,
    required this.onSellerHubTap,
  });

  final bool isAuthenticated;
  final bool isSellerReady;
  final VoidCallback onPrimaryTap;
  final VoidCallback onSellerHubTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ctaLabel = !isAuthenticated
        ? 'Sign in'
        : isSellerReady
        ? 'List cattle'
        : 'Farm setup';

    return PasuCard(
      onTap: onSellerHubTap,
      padding: const EdgeInsets.symmetric(
        horizontal: PasuSpacing.md,
        vertical: PasuSpacing.sm,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(PasuSpacing.radiusSm + 2),
            ),
            child: Icon(
              Icons.storefront_outlined,
              size: 20,
              color: scheme.primary,
            ),
          ),
          const SizedBox(width: PasuSpacing.sm),
          Expanded(
            child: Text(
              'Sell on Pasu',
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          PasuButton(label: ctaLabel, onPressed: onPrimaryTap),
        ],
      ),
    );
  }
}

class _CompactConnectivityStrip extends StatelessWidget {
  const _CompactConnectivityStrip({
    required this.status,
    required this.onRefresh,
  });

  final SupabaseHealthStatus status;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final badge = !status.isConfigured
        ? const PasuBadge(
            label: 'Not configured',
            tone: PasuBadgeTone.warning,
            compact: true,
          )
        : status.isReachable
        ? const PasuBadge(
            label: 'Live connected',
            tone: PasuBadgeTone.success,
            compact: true,
          )
        : const PasuBadge(
            label: 'Unreachable',
            tone: PasuBadgeTone.error,
            compact: true,
          );

    return PasuCard(
      padding: const EdgeInsets.symmetric(
        horizontal: PasuSpacing.md,
        vertical: PasuSpacing.xs,
      ),
      child: Row(
        children: [
          badge,
          const SizedBox(width: PasuSpacing.xs),
          Expanded(
            child: Text(
              status.approvedListingCount != null
                  ? '${status.approvedListingCount} listings · ${status.host}'
                  : status.host,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          IconButton(
            tooltip: 'Verify connection',
            icon: const Icon(Icons.sync_rounded, size: 18),
            onPressed: onRefresh,
          ),
        ],
      ),
    );
  }
}
