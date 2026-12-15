import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/cattle_listing_card.dart';
import '../../components/cattle_quick_preview_sheet.dart';
import '../../models/app_error.dart';
import '../../models/cattle_listing.dart';
import '../../providers/auth_provider.dart';
import '../../providers/marketplace_provider.dart';
import '../../routing/app_routes.dart';
import '../../theme/pasu_spacing.dart';
import '../../widgets/pasu_app_bar.dart';
import '../../widgets/pasu_badge.dart';
import '../../widgets/pasu_motion.dart';
import '../../widgets/pasu_state_views.dart';

/// Saved livestock listings tab synchronized with `public.favourites`.
class SavedScreen extends ConsumerWidget {
  const SavedScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(savedIdsProvider);
    ref.invalidate(savedListingsProvider);
    await ref
        .read(savedListingsProvider.future)
        .catchError((_) => <CattleListing>[]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      appBar: PasuAppBar(
        title: 'Saved',
        showBrandMark: false,
        actions: [
          IconButton(
            tooltip: 'Explore cattle',
            icon: const Icon(Icons.explore_outlined),
            onPressed: () => context.go(AppRoutes.explore),
          ),
        ],
      ),
      body: !authState.isAuthenticated
          ? LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: PasuSpacing.screenPadding,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - PasuSpacing.xxl).clamp(
                      0,
                      double.infinity,
                    ),
                  ),
                  child: Center(
                    child: PasuEmptyView(
                      icon: Icons.bookmark_border_rounded,
                      title: 'Sign in to view saved cattle',
                      description: 'Shortlist cattle from Home or Explore to compare them across devices.',
                      actionLabel: 'Sign in',
                      onAction: () => context.push(AppRoutes.login),
                    ),
                  ),
                ),
              ),
            )
          : _AuthenticatedSavedList(onRefresh: () => _refresh(ref)),
    );
  }
}

class _AuthenticatedSavedList extends ConsumerWidget {
  const _AuthenticatedSavedList({required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final savedAsync = ref.watch(savedListingsProvider);

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: savedAsync.when(
        loading: () => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: PasuSpacing.screenPadding,
          children: const [
            PasuSkeletonCard(),
            SizedBox(height: PasuSpacing.sm),
            PasuSkeletonCard(),
          ],
        ),
        error: (error, _) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: PasuSpacing.screenPadding,
          children: [
            PasuErrorView(
              title: 'Saved listings unavailable',
              message: AppError.userMessage(error),
              onRetry: onRefresh,
            ),
          ],
        ),
        data: (listings) {
          if (listings.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: PasuSpacing.screenPadding,
              children: [
                PasuEmptyView(
                  icon: Icons.bookmark_border_rounded,
                  title: 'No saved cattle yet',
                  description: 'Tap the bookmark icon on any cattle card to save it here.',
                  actionLabel: 'Explore cattle',
                  onAction: () => context.go(AppRoutes.explore),
                ),
              ],
            );
          }

          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: PasuSpacing.screenPadding,
            itemCount: listings.length + 1,
            separatorBuilder: (context, index) =>
                const SizedBox(height: PasuSpacing.sm),
            itemBuilder: (context, index) {
              if (index == 0) {
                return Align(
                  alignment: Alignment.centerLeft,
                  child: PasuBadge(
                    label: '${listings.length} shortlisted',
                    tone: PasuBadgeTone.primary,
                    icon: Icons.collections_bookmark_outlined,
                  ),
                );
              }
              final listing = listings[index - 1];
              return PasuFadeSlideIn(
                index: index - 1,
                child: CattleListingCard(
                  listing: listing,
                  layout: CattleCardLayout.horizontal,
                  showStatusBadge: true,
                  isSaved: true,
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
