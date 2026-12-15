import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/cattle_advanced_filter_sheet.dart';
import '../../components/cattle_breed_catalog.dart';
import '../../components/cattle_listing_card.dart';
import '../../components/cattle_quick_preview_sheet.dart';
import '../../models/app_error.dart';
import '../../providers/marketplace_provider.dart';
import '../../theme/pasu_spacing.dart';
import '../../widgets/pasu_card.dart';
import '../../widgets/pasu_motion.dart';
import '../../widgets/pasu_section_header.dart';
import '../../widgets/pasu_state_views.dart';

/// Full-screen Search & Advanced Filters with persisted recent searches.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();

  static const List<String> _popularDistricts = [
    'Kandy',
    'Kurunegala',
    'Nuwara Eliya',
    'Gampaha',
    'Anuradhapura',
    'Matale',
  ];

  @override
  void initState() {
    super.initState();
    _controller.text = ref.read(searchFilterProvider).query;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _runQuery(String term) {
    final trimmed = term.trim();
    _controller.value = TextEditingValue(
      text: trimmed,
      selection: TextSelection.collapsed(offset: trimmed.length),
    );
    ref.read(searchFilterProvider.notifier).setQuery(trimmed);
    if (trimmed.isNotEmpty) {
      ref.read(recentSearchesProvider.notifier).addSearch(trimmed);
    }
  }

  Future<void> _openFilters() async {
    final current = ref.read(searchFilterProvider);
    final updated = await showCattleAdvancedFilterSheet(
      context: context,
      initialFilter: current,
    );
    if (updated != null && mounted) {
      ref.read(searchFilterProvider.notifier).setFilter(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(searchFilterProvider);
    final recentAsync = ref.watch(recentSearchesProvider);
    final resultsAsync = ref.watch(searchListingsProvider);
    final savedIds = ref.watch(savedIdsProvider).asData?.value ?? const {};
    final scheme = Theme.of(context).colorScheme;
    final showIdleSuggestions = filter.isEmpty;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: kToolbarHeight + 8,
        titleSpacing: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
        title: Padding(
          padding: const EdgeInsets.only(right: PasuSpacing.xxs),
          child: TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: (value) =>
                ref.read(searchFilterProvider.notifier).setQuery(value),
            onSubmitted: _runQuery,
            decoration: InputDecoration(
              hintText: 'Search breed, district, or title...',
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 20,
                color: scheme.primary,
              ),
              suffixIcon: filter.query.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => _runQuery(''),
                    )
                  : null,
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: PasuSpacing.xs),
            child: Badge(
              isLabelVisible: filter.activeFilterCount > 0,
              label: Text('${filter.activeFilterCount}'),
              child: IconButton(
                tooltip: 'Advanced filters',
                icon: const Icon(Icons.tune_rounded),
                onPressed: _openFilters,
              ),
            ),
          ),
        ],
      ),
      body: showIdleSuggestions
          ? ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: PasuSpacing.screenPadding,
              children: [
                recentAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (error, stackTrace) => const SizedBox.shrink(),
                  data: (recent) {
                    if (recent.isEmpty) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PasuSectionHeader(
                          title: 'Recent Searches',
                          actionLabel: 'Clear',
                          onAction: () => ref
                              .read(recentSearchesProvider.notifier)
                              .clearAll(),
                        ),
                        const SizedBox(height: PasuSpacing.sm),
                        PasuCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (var i = 0; i < recent.length; i++) ...[
                                ListTile(
                                  leading: Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: scheme.surfaceContainerLow,
                                      borderRadius: BorderRadius.circular(
                                        PasuSpacing.radiusSm,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.history_rounded,
                                      size: 18,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  title: Text(recent[i]),
                                  trailing: IconButton(
                                    tooltip: 'Remove',
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                    ),
                                    onPressed: () => ref
                                        .read(recentSearchesProvider.notifier)
                                        .removeSearch(recent[i]),
                                  ),
                                  onTap: () => _runQuery(recent[i]),
                                ),
                                if (i != recent.length - 1) const Divider(),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: PasuSpacing.xl),
                      ],
                    );
                  },
                ),
                const PasuSectionHeader(title: 'Breeds'),
                const SizedBox(height: PasuSpacing.sm),
                Wrap(
                  spacing: PasuSpacing.xs,
                  runSpacing: PasuSpacing.xs,
                  children: [
                    for (final item in CattleBreedCatalog.items.skip(1))
                      ActionChip(
                        avatar: Icon(
                          item.icon,
                          size: 16,
                          color: scheme.primary,
                        ),
                        label: Text(item.label),
                        onPressed: () => ref
                            .read(searchFilterProvider.notifier)
                            .setBreed(item.label),
                      ),
                  ],
                ),
                const SizedBox(height: PasuSpacing.xl),
                const PasuSectionHeader(title: 'Dairy Districts'),
                const SizedBox(height: PasuSpacing.sm),
                Wrap(
                  spacing: PasuSpacing.xs,
                  runSpacing: PasuSpacing.xs,
                  children: [
                    for (final district in _popularDistricts)
                      ActionChip(
                        avatar: Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: scheme.primary,
                        ),
                        label: Text(district),
                        onPressed: () => ref
                            .read(searchFilterProvider.notifier)
                            .setDistrict(district),
                      ),
                  ],
                ),
              ],
            )
          : resultsAsync.when(
              loading: () => ListView(
                padding: PasuSpacing.screenPadding,
                children: const [
                  PasuSkeletonCard(),
                  SizedBox(height: PasuSpacing.sm),
                  PasuSkeletonCard(),
                ],
              ),
              error: (error, _) => Center(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: PasuSpacing.screenPadding,
                  child: PasuErrorView(
                    title: 'Search failed',
                    message: AppError.userMessage(error),
                    onRetry: () => ref.invalidate(searchListingsProvider),
                  ),
                ),
              ),
              data: (results) {
                if (results.isEmpty) {
                  return Center(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: PasuSpacing.screenPadding,
                      child: PasuEmptyView(
                        icon: Icons.search_off_rounded,
                        title: 'No matching cattle',
                        description:
                            'Try broader search terms or clear active filters.',
                        actionLabel: 'Clear all',
                        onAction: () {
                          _controller.clear();
                          ref.read(searchFilterProvider.notifier).resetAll();
                        },
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: PasuSpacing.screenPadding,
                  itemCount: results.length + 1,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: PasuSpacing.sm),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return PasuSectionHeader(
                        title: '${results.length} Results',
                        actionLabel: 'Clear',
                        onAction: () {
                          _controller.clear();
                          ref.read(searchFilterProvider.notifier).resetAll();
                        },
                      );
                    }
                    final listing = results[index - 1];
                    return PasuFadeSlideIn(
                      index: index - 1,
                      child: CattleListingCard(
                        listing: listing,
                        layout: CattleCardLayout.horizontal,
                        showStatusBadge: true,
                        isSaved: savedIds.contains(listing.id),
                        onToggleSave: () => toggleCattleBookmarkWithFeedback(
                          context: context,
                          ref: ref,
                          listing: listing,
                        ),
                        onTap: () => showCattleQuickPreviewSheet(
                          context: context,
                          listing: listing,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
