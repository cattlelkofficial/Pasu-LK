import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/cattle_advanced_filter_sheet.dart';
import '../../components/cattle_breed_catalog.dart';
import '../../components/cattle_filter_chip_strip.dart';
import '../../components/cattle_listing_card.dart';
import '../../components/cattle_quick_preview_sheet.dart';
import '../../models/app_error.dart';
import '../../models/cattle_filter.dart';
import '../../models/cattle_listing.dart';
import '../../providers/marketplace_provider.dart';
import '../../routing/app_routes.dart';
import '../../theme/pasu_colors.dart';
import '../../theme/pasu_spacing.dart';
import '../../widgets/pasu_app_bar.dart';
import '../../widgets/pasu_badge.dart';
import '../../widgets/pasu_motion.dart';
import '../../widgets/pasu_state_views.dart';

/// Browse Livestock catalog backed by live Supabase `public.cow_listings`.
class ExploreScreen extends ConsumerWidget {
  const ExploreScreen({super.key});

  Future<void> _openFilterSheet(BuildContext context, WidgetRef ref) async {
    final current = ref.read(exploreFilterProvider);
    final updated = await showCattleAdvancedFilterSheet(
      context: context,
      initialFilter: current,
    );
    if (updated != null && context.mounted) {
      ref.read(exploreFilterProvider.notifier).setFilter(updated);
    }
  }

  Future<void> _pickDistrict(BuildContext context, WidgetRef ref) async {
    final current = ref.read(exploreFilterProvider);
    final chosen = await showSriLankanDistrictSheet(
      context: context,
      selectedDistrict: current.district,
    );
    if (chosen != null && context.mounted) {
      ref.read(exploreFilterProvider.notifier).setDistrict(chosen);
    }
  }

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(exploreListingsProvider);
    ref.invalidate(savedIdsProvider);
    await ref
        .read(exploreListingsProvider.future)
        .catchError((_) => <CattleListing>[]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(exploreFilterProvider);
    final listingsAsync = ref.watch(exploreListingsProvider);
    final savedIds = ref.watch(savedIdsProvider).asData?.value ?? const {};
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: PasuAppBar(
        title: 'Explore',
        actions: [
          IconButton(
            tooltip: 'Search cattle',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => context.push(AppRoutes.search),
          ),
          Padding(
            padding: const EdgeInsets.only(right: PasuSpacing.xs),
            child: Badge(
              isLabelVisible: filter.activeFilterCount > 0,
              label: Text('${filter.activeFilterCount}'),
              child: IconButton(
                tooltip: 'Filters',
                icon: const Icon(Icons.tune_rounded),
                onPressed: () => _openFilterSheet(context, ref),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: PasuSpacing.sm),
                  CattleBreedChipStrip(
                    items: CattleBreedCatalog.items,
                    selectedLabel: filter.breed,
                    onSelected: (breed) => ref
                        .read(exploreFilterProvider.notifier)
                        .setBreed(breed),
                  ),
                  const SizedBox(height: PasuSpacing.sm),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: PasuSpacing.horizontalPadding,
                    child: Row(
                      children: [
                        ActionChip(
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          backgroundColor: filter.hasDistrictFilter
                              ? PasuColors.primarySoft
                              : scheme.surface,
                          avatar: Icon(
                            Icons.location_on_outlined,
                            size: 16,
                            color: scheme.primary,
                          ),
                          label: Text(
                            filter.hasDistrictFilter
                                ? filter.district
                                : 'All Districts',
                          ),
                          onPressed: () => _pickDistrict(context, ref),
                        ),
                        for (final sortOption in CattleSortOption.values) ...[
                          const SizedBox(width: PasuSpacing.xs),
                          ChoiceChip(
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            label: Text(sortOption.label),
                            selected: filter.sort == sortOption,
                            onSelected: (_) => ref
                                .read(exploreFilterProvider.notifier)
                                .setSort(sortOption),
                          ),
                        ],
                        if (!filter.isEmpty) ...[
                          const SizedBox(width: PasuSpacing.xs),
                          ActionChip(
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            label: const Text('Reset'),
                            onPressed: () => ref
                                .read(exploreFilterProvider.notifier)
                                .resetAll(),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (listingsAsync.asData?.value case final items?)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        PasuSpacing.md,
                        PasuSpacing.sm,
                        PasuSpacing.md,
                        0,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${items.length} cattle available',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                          if (filter.activeFilterCount > 0) ...[
                            const SizedBox(width: PasuSpacing.xs),
                            Flexible(
                              flex: 0,
                              child: PasuBadge(
                                label: '${filter.activeFilterCount} active',
                                tone: PasuBadgeTone.success,
                                compact: true,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  const SizedBox(height: PasuSpacing.md),
                ],
              ),
            ),
            listingsAsync.when(
              loading: () => const SliverPadding(
                padding: PasuSpacing.horizontalPadding,
                sliver: SliverToBoxAdapter(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: PasuSkeletonCard()),
                          SizedBox(width: PasuSpacing.sm),
                          Expanded(child: PasuSkeletonCard()),
                        ],
                      ),
                      SizedBox(height: PasuSpacing.sm),
                      Row(
                        children: [
                          Expanded(child: PasuSkeletonCard()),
                          SizedBox(width: PasuSpacing.sm),
                          Expanded(child: PasuSkeletonCard()),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              error: (error, _) => SliverPadding(
                padding: PasuSpacing.screenPadding,
                sliver: SliverToBoxAdapter(
                  child: PasuErrorView(
                    title: 'Explore unavailable',
                    message: AppError.userMessage(error),
                    onRetry: () => ref.invalidate(exploreListingsProvider),
                  ),
                ),
              ),
              data: (listings) {
                if (listings.isEmpty) {
                  return SliverPadding(
                    padding: PasuSpacing.screenPadding,
                    sliver: SliverToBoxAdapter(
                      child: PasuEmptyView(
                        icon: Icons.explore_off_outlined,
                        title: 'No cattle found',
                        description: filter.isEmpty
                            ? 'Approved cattle listings will appear here.'
                            : 'Try adjusting breed, district, or price filters.',
                        actionLabel: filter.isEmpty
                            ? 'Refresh'
                            : 'Reset filters',
                        onAction: () {
                          if (filter.isEmpty) {
                            ref.invalidate(exploreListingsProvider);
                          } else {
                            ref.read(exploreFilterProvider.notifier).resetAll();
                          }
                        },
                      ),
                    ),
                  );
                }

                final rowCount = (listings.length / 2).ceil();
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    PasuSpacing.md,
                    0,
                    PasuSpacing.md,
                    PasuSpacing.xxl,
                  ),
                  sliver: SliverList.separated(
                    itemCount: rowCount,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: PasuSpacing.sm),
                    itemBuilder: (context, rowIndex) {
                      final left = listings[rowIndex * 2];
                      final rightIndex = rowIndex * 2 + 1;
                      final right = rightIndex < listings.length
                          ? listings[rightIndex]
                          : null;

                      return PasuFadeSlideIn(
                        index: rowIndex,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: CattleListingCard(
                                listing: left,
                                layout: CattleCardLayout.grid,
                                isSaved: savedIds.contains(left.id),
                                onToggleSave: () =>
                                    toggleCattleBookmarkWithFeedback(
                                      context: context,
                                      ref: ref,
                                      listing: left,
                                    ),
                                onTap: () => showCattleQuickPreviewSheet(
                                  context: context,
                                  listing: left,
                                ),
                              ),
                            ),
                            const SizedBox(width: PasuSpacing.sm),
                            Expanded(
                              child: right != null
                                  ? CattleListingCard(
                                      listing: right,
                                      layout: CattleCardLayout.grid,
                                      isSaved: savedIds.contains(right.id),
                                      onToggleSave: () =>
                                          toggleCattleBookmarkWithFeedback(
                                            context: context,
                                            ref: ref,
                                            listing: right,
                                          ),
                                      onTap: () => showCattleQuickPreviewSheet(
                                        context: context,
                                        listing: right,
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
