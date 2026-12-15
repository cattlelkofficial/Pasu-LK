import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/cattle_advanced_filter_sheet.dart';
import '../../components/cattle_breed_catalog.dart';
import '../../components/cattle_filter_chip_strip.dart';
import '../../components/cattle_listing_card.dart';
import '../../components/cattle_quick_preview_sheet.dart';
import '../../components/notification_bell_button.dart';
import '../../models/app_error.dart';
import '../../models/cattle_listing.dart';
import '../../models/supabase_health_status.dart';
import '../../providers/auth_provider.dart';
import '../../providers/connectivity_provider.dart';
import '../../providers/marketplace_provider.dart';
import '../../routing/app_routes.dart';
import '../../theme/pasu_colors.dart';
import '../../theme/pasu_spacing.dart';
import '../../widgets/pasu_app_bar.dart';
import '../../widgets/pasu_badge.dart';
import '../../widgets/pasu_button.dart';
import '../../widgets/pasu_card.dart';
import '../../widgets/pasu_motion.dart';
import '../../widgets/pasu_section_header.dart';
import '../../widgets/pasu_state_views.dart';

/// Live Customer Home Dashboard backed by Supabase `public.cow_listings` and
/// synchronized `public.favourites` bookmarks.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    ref.invalidate(homeListingsProvider);
    await Future.wait([
      ref.read(connectivityProvider.notifier).refresh(),
      ref
          .read(homeListingsProvider.future)
          .catchError((_) => <CattleListing>[]),
    ]);
  }

  Future<void> _pickDistrict(String current) async {
    final chosen = await showSriLankanDistrictSheet(
      context: context,
      selectedDistrict: current,
    );
    if (chosen != null && mounted) {
      ref.read(homeFilterProvider.notifier).setDistrict(chosen);
    }
  }

  Future<void> _openFilters() async {
    final current = ref.read(homeFilterProvider);
    final updated = await showCattleAdvancedFilterSheet(
      context: context,
      initialFilter: current,
    );
    if (updated != null && mounted) {
      ref.read(homeFilterProvider.notifier).setFilter(updated);
    }
  }

  void _openExploreWithFilter() {
    final current = ref.read(homeFilterProvider);
    ref.read(exploreFilterProvider.notifier).setFilter(current);
    context.go(AppRoutes.explore);
  }

  void _resetAll() {
    _searchController.clear();
    ref.read(homeFilterProvider.notifier).resetAll();
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(homeFilterProvider);
    final listingsAsync = ref.watch(homeListingsProvider);
    final savedIds = ref.watch(savedIdsProvider).asData?.value ?? const {};
    final connectivity = ref.watch(connectivityProvider);
    final authState = ref.watch(authProvider);
    final profile = authState.profile;
    final scheme = Theme.of(context).colorScheme;
    final isFiltering = !filter.isEmpty;

    if (_searchController.text != filter.query) {
      _searchController.value = TextEditingValue(
        text: filter.query,
        selection: TextSelection.collapsed(offset: filter.query.length),
      );
    }

    return Scaffold(
      appBar: PasuAppBar(
        title: 'Pasu',
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: ActionChip(
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              backgroundColor: PasuColors.primarySoft,
              side: const BorderSide(color: PasuColors.successBorder),
              avatar: Icon(
                Icons.location_on_outlined,
                size: 16,
                color: scheme.primary,
              ),
              label: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 112),
                child: Text(
                  filter.hasDistrictFilter ? filter.district : 'All LK',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              onPressed: () => _pickDistrict(filter.district),
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(right: PasuSpacing.xs),
            child: NotificationBellButton(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.only(bottom: PasuSpacing.xxl),
          children: [
            const SizedBox(height: PasuSpacing.md),
            Padding(
              padding: PasuSpacing.horizontalPadding,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(
                            PasuSpacing.radiusMd,
                          ),
                          boxShadow: PasuShadows.soft,
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (value) => ref
                              .read(homeFilterProvider.notifier)
                              .setQuery(value),
                          onSubmitted: (value) {
                            if (value.trim().isNotEmpty) {
                              ref
                                  .read(recentSearchesProvider.notifier)
                                  .addSearch(value);
                            }
                          },
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: 'Search breed or district',
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: PasuSpacing.md,
                              vertical: 14,
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 20,
                              color: scheme.primary,
                            ),
                            suffixIcon: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (filter.hasQuery)
                                  IconButton(
                                    tooltip: 'Clear search',
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      ref
                                          .read(homeFilterProvider.notifier)
                                          .setQuery('');
                                    },
                                  )
                                else
                                  IconButton(
                                    tooltip: 'Full search',
                                    icon: const Icon(
                                      Icons.north_east_rounded,
                                      size: 18,
                                    ),
                                    onPressed: () =>
                                        context.push(AppRoutes.search),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: PasuSpacing.xs),
                    PasuPressable(
                      pressedScale: 0.94,
                      child: Badge(
                        isLabelVisible: filter.activeFilterCount > 0,
                        label: Text('${filter.activeFilterCount}'),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              PasuSpacing.radiusMd,
                            ),
                            boxShadow: PasuShadows.soft,
                          ),
                          child: AnimatedContainer(
                            duration: PasuMotion.fast,
                            decoration: BoxDecoration(
                              color: filter.activeFilterCount > 0
                                  ? scheme.primary
                                  : scheme.surface,
                              borderRadius: BorderRadius.circular(
                                PasuSpacing.radiusMd,
                              ),
                              border: Border.all(
                                color: filter.activeFilterCount > 0
                                    ? scheme.primary
                                    : scheme.outline,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: _openFilters,
                                child: SizedBox(
                                  width: 52,
                                  child: Tooltip(
                                    message: 'Filters',
                                    child: Center(
                                      child: Icon(
                                        Icons.tune_rounded,
                                        size: 20,
                                        color: filter.activeFilterCount > 0
                                            ? Colors.white
                                            : scheme.primary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: PasuSpacing.md),
            CattleBreedChipStrip(
              items: CattleBreedCatalog.items,
              selectedLabel: filter.breed,
              onSelected: (label) =>
                  ref.read(homeFilterProvider.notifier).setBreed(label),
            ),
            const SizedBox(height: PasuSpacing.xl),
            listingsAsync.when(
              loading: () => const _HomeLoadingSection(),
              error: (error, _) => Padding(
                padding: PasuSpacing.horizontalPadding,
                child: PasuErrorView(
                  title: 'Could not load listings',
                  message: AppError.userMessage(error),
                  onRetry: () => ref.invalidate(homeListingsProvider),
                ),
              ),
              data: (listings) {
                if (listings.isEmpty) {
                  return Padding(
                    padding: PasuSpacing.horizontalPadding,
                    child: PasuEmptyView(
                      icon: isFiltering
                          ? Icons.search_off_rounded
                          : Icons.pets_outlined,
                      title: isFiltering
                          ? 'No matching cattle'
                          : 'No live listings yet',
                      description: isFiltering
                          ? 'No listings match the current filters.'
                          : 'Approved cattle listings will appear here once published.',
                      actionLabel: isFiltering ? 'Reset filters' : 'Explore',
                      onAction: isFiltering
                          ? _resetAll
                          : () => context.go(AppRoutes.explore),
                    ),
                  );
                }

                final featuredListings = isFiltering
                    ? listings
                    : listings.take(4).toList();
                final recentListings = isFiltering
                    ? const <CattleListing>[]
                    : listings.skip(4).take(6).toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: PasuSpacing.horizontalPadding,
                      child: PasuSectionHeader(
                        title: isFiltering
                            ? 'Matching Cattle (${listings.length})'
                            : 'Featured Cattle',
                        actionLabel: isFiltering ? 'Clear' : 'See all',
                        onAction: isFiltering
                            ? _resetAll
                            : _openExploreWithFilter,
                      ),
                    ),
                    const SizedBox(height: PasuSpacing.md),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: PasuSpacing.horizontalPadding,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var i = 0; i < featuredListings.length; i++) ...[
                            PasuFadeSlideIn(
                              index: i,
                              offset: const Offset(0.05, 0),
                              child: SizedBox(
                                width: 188,
                                child: CattleListingCard(
                                  listing: featuredListings[i],
                                  layout: CattleCardLayout.grid,
                                  isSaved: savedIds.contains(
                                    featuredListings[i].id,
                                  ),
                                  onToggleSave: () =>
                                      toggleCattleBookmarkWithFeedback(
                                        context: context,
                                        ref: ref,
                                        listing: featuredListings[i],
                                      ),
                                  onTap: () => showCattleQuickPreviewSheet(
                                    context: context,
                                    listing: featuredListings[i],
                                  ),
                                ),
                              ),
                            ),
                            if (i != featuredListings.length - 1)
                              const SizedBox(width: PasuSpacing.sm),
                          ],
                        ],
                      ),
                    ),
                    if (recentListings.isNotEmpty) ...[
                      const SizedBox(height: PasuSpacing.xl),
                      Padding(
                        padding: PasuSpacing.horizontalPadding,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            PasuSectionHeader(
                              title: 'Recent Listings',
                              actionLabel: 'Explore',
                              onAction: _openExploreWithFilter,
                            ),
                            const SizedBox(height: PasuSpacing.md),
                            for (var i = 0; i < recentListings.length; i++) ...[
                              PasuFadeSlideIn(
                                index: i,
                                child: CattleListingCard(
                                  listing: recentListings[i],
                                  layout: CattleCardLayout.horizontal,
                                  showStatusBadge: true,
                                  isSaved: savedIds.contains(
                                    recentListings[i].id,
                                  ),
                                  onToggleSave: () =>
                                      toggleCattleBookmarkWithFeedback(
                                        context: context,
                                        ref: ref,
                                        listing: recentListings[i],
                                      ),
                                  onTap: () => showCattleQuickPreviewSheet(
                                    context: context,
                                    listing: recentListings[i],
                                  ),
                                ),
                              ),
                              if (i != recentListings.length - 1)
                                const SizedBox(height: PasuSpacing.sm),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: PasuSpacing.xl),
            Padding(
              padding: PasuSpacing.horizontalPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                          Expanded(child: Text('Connecting to Pasu...')),
                        ],
                      ),
                    ),
                    error: (error, _) => PasuErrorView(
                      title: 'Connection unavailable',
                      message: AppError.userMessage(error),
                      onRetry: () =>
                          ref.read(connectivityProvider.notifier).refresh(),
                    ),
                    data: (status) => _CompactConnectivityStrip(
                      status: status,
                      onRefresh: _refreshAll,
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

class _HomeLoadingSection extends StatelessWidget {
  const _HomeLoadingSection();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: PasuSpacing.horizontalPadding,
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PasuSectionHeader(title: 'Featured Cattle'),
          SizedBox(height: PasuSpacing.md),
          Row(
            children: [
              Expanded(child: PasuSkeletonCard()),
              SizedBox(width: PasuSpacing.sm),
              Expanded(child: PasuSkeletonCard()),
            ],
          ),
        ],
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
    final ctaLabel = !isAuthenticated
        ? 'Sign in'
        : isSellerReady
        ? 'List cattle'
        : 'Farm setup';

    return PasuPressable(
      pressedScale: 0.985,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [PasuColors.primary, PasuColors.secondary],
          ),
          borderRadius: BorderRadius.circular(PasuSpacing.radiusLg),
          boxShadow: PasuShadows.card,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(PasuSpacing.radiusLg),
            onTap: onSellerHubTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: PasuSpacing.md,
                vertical: PasuSpacing.md,
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
                    ),
                    child: const Icon(
                      Icons.storefront_outlined,
                      size: 22,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: PasuSpacing.sm),
                  Expanded(
                    child: Text(
                      'Sell on Pasu',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: PasuSpacing.sm),
                  PasuButton(
                    label: ctaLabel,
                    variant: PasuButtonVariant.accent,
                    onPressed: onPrimaryTap,
                  ),
                ],
              ),
            ),
          ),
        ),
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

    final summaryText = !status.isConfigured
        ? 'Marketplace sync offline'
        : status.approvedListingCount != null
        ? '${status.approvedListingCount} cattle listings live'
        : status.isReachable
        ? 'Marketplace online'
        : 'Unable to reach Pasu';

    return PasuCard(
      elevated: false,
      backgroundColor: scheme.surfaceContainerLow,
      padding: const EdgeInsets.fromLTRB(
        PasuSpacing.md,
        PasuSpacing.xs,
        PasuSpacing.xs,
        PasuSpacing.xs,
      ),
      child: Row(
        children: [
          badge,
          const SizedBox(width: PasuSpacing.xs),
          Expanded(
            child: Text(
              summaryText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          IconButton(
            tooltip: 'Verify connection',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 40, height: 40),
            icon: const Icon(Icons.sync_rounded, size: 18),
            onPressed: onRefresh,
          ),
        ],
      ),
    );
  }
}
