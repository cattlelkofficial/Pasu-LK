import 'package:material_ui/material_ui.dart';

import '../models/cattle_listing.dart';
import '../services/formatting_service.dart';
import '../theme/pasu_colors.dart';
import '../theme/pasu_spacing.dart';
import '../theme/pasu_typography.dart';
import '../widgets/pasu_card.dart';
import '../widgets/pasu_motion.dart';
import '../widgets/pasu_state_views.dart';
import 'cattle_status_badge.dart';

enum CattleCardLayout { grid, horizontal }

/// Reusable livestock marketplace card with refined elevation, clean hierarchy,
/// tactile press animation, and animated bookmark transitions.
class CattleListingCard extends StatelessWidget {
  const CattleListingCard({
    super.key,
    required this.listing,
    this.layout = CattleCardLayout.grid,
    this.isSaved = false,
    this.showStatusBadge = false,
    this.onTap,
    this.onToggleSave,
  });

  final CattleListing listing;
  final CattleCardLayout layout;
  final bool isSaved;
  final bool showStatusBadge;
  final VoidCallback? onTap;
  final VoidCallback? onToggleSave;

  @override
  Widget build(BuildContext context) {
    return switch (layout) {
      CattleCardLayout.grid => _GridCattleCard(
        listing: listing,
        isSaved: isSaved,
        showStatusBadge: showStatusBadge,
        onTap: onTap,
        onToggleSave: onToggleSave,
      ),
      CattleCardLayout.horizontal => _HorizontalCattleCard(
        listing: listing,
        isSaved: isSaved,
        showStatusBadge: showStatusBadge,
        onTap: onTap,
        onToggleSave: onToggleSave,
      ),
    };
  }
}

class _GridCattleCard extends StatelessWidget {
  const _GridCattleCard({
    required this.listing,
    required this.isSaved,
    required this.showStatusBadge,
    this.onTap,
    this.onToggleSave,
  });

  final CattleListing listing;
  final bool isSaved;
  final bool showStatusBadge;
  final VoidCallback? onTap;
  final VoidCallback? onToggleSave;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ageText = FormattingService.formatAge(
      ageMonths: listing.estimatedAgeMonths,
    );

    return PasuCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1.24,
            child: _CattlePhotoHeader(
              imageUrl: listing.primaryImageUrl,
              breed: listing.breed,
              listingStatus: listing.listingStatus,
              showStatusBadge: showStatusBadge,
              isSaved: isSaved,
              onToggleSave: onToggleSave,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              PasuSpacing.sm,
              PasuSpacing.sm,
              PasuSpacing.sm,
              PasuSpacing.sm + 2,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontFamily: PasuTypography.displayFontFamily,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${listing.breed} · ${listing.gender} · $ageText',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: PasuSpacing.xs + 2),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 24),
                  child: SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          FormattingService.formatLkr(listing.askingPriceLkr),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PasuTypography.priceStyle(
                            context,
                            fontSize: 15,
                          ),
                        ),
                        if (listing.dailyYieldLiters > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: PasuColors.primarySoft,
                              borderRadius: BorderRadius.circular(
                                PasuSpacing.radiusPill,
                              ),
                              border: Border.all(
                                color: PasuColors.successBorder,
                              ),
                            ),
                            child: Text(
                              FormattingService.formatMilkYield(
                                listing.dailyYieldLiters,
                              ),
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: PasuColors.primary,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: PasuSpacing.xs),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: scheme.secondary,
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        '${listing.city}, ${listing.district}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HorizontalCattleCard extends StatelessWidget {
  const _HorizontalCattleCard({
    required this.listing,
    required this.isSaved,
    required this.showStatusBadge,
    this.onTap,
    this.onToggleSave,
  });

  final CattleListing listing;
  final bool isSaved;
  final bool showStatusBadge;
  final VoidCallback? onTap;
  final VoidCallback? onToggleSave;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ageText = FormattingService.formatAge(
      ageMonths: listing.estimatedAgeMonths,
    );

    return PasuCard(
      padding: const EdgeInsets.all(PasuSpacing.sm),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 112,
            height: showStatusBadge ? 124 : 112,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
              child: _CattlePhotoHeader(
                imageUrl: listing.primaryImageUrl,
                breed: listing.breed,
                listingStatus: listing.listingStatus,
                showStatusBadge: false,
                isSaved: isSaved,
                onToggleSave: onToggleSave,
              ),
            ),
          ),
          const SizedBox(width: PasuSpacing.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showStatusBadge) ...[
                  CattleListingStatusBadge(status: listing.listingStatus),
                  const SizedBox(height: 5),
                ],
                Text(
                  listing.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontFamily: PasuTypography.displayFontFamily,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${listing.breed} · ${listing.gender} · $ageText',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 7),
                Text(
                  FormattingService.formatLkr(listing.askingPriceLkr),
                  style: PasuTypography.priceStyle(context, fontSize: 16),
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: scheme.secondary,
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        '${listing.city}, ${listing.district}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    if (listing.dailyYieldLiters > 0) ...[
                      const SizedBox(width: PasuSpacing.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: PasuColors.primarySoft,
                          borderRadius: BorderRadius.circular(
                            PasuSpacing.radiusPill,
                          ),
                          border: Border.all(color: PasuColors.successBorder),
                        ),
                        child: Text(
                          FormattingService.formatMilkYield(
                            listing.dailyYieldLiters,
                          ),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: PasuColors.primary,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CattlePhotoHeader extends StatelessWidget {
  const _CattlePhotoHeader({
    required this.imageUrl,
    required this.breed,
    required this.listingStatus,
    required this.showStatusBadge,
    required this.isSaved,
    this.onToggleSave,
  });

  final String? imageUrl;
  final String breed;
  final String listingStatus;
  final bool showStatusBadge;
  final bool isSaved;
  final VoidCallback? onToggleSave;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (imageUrl != null && imageUrl!.isNotEmpty)
          Image.network(
            imageUrl!,
            fit: BoxFit.cover,
            cacheWidth: 800,
            gaplessPlayback: true,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return const PasuSkeletonBox(
                width: double.infinity,
                height: double.infinity,
                borderRadius: 0,
              );
            },
            errorBuilder: (context, error, stackTrace) =>
                _PhotoPlaceholder(breed: breed),
          )
        else
          _PhotoPlaceholder(breed: breed),
        if (imageUrl != null && imageUrl!.isNotEmpty)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 44,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.16),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (showStatusBadge || onToggleSave != null)
          Positioned(
            top: 8,
            left: 8,
            right: 8,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showStatusBadge)
                  Expanded(
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: CattleListingStatusBadge(status: listingStatus),
                    ),
                  )
                else
                  const Spacer(),
                if (showStatusBadge && onToggleSave != null)
                  const SizedBox(width: 6),
                if (onToggleSave != null)
                  Semantics(
                    button: true,
                    toggled: isSaved,
                    label: isSaved ? 'Remove bookmark' : 'Save listing',
                    child: PasuPressable(
                      pressedScale: 0.9,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: PasuShadows.soft,
                        ),
                        child: Material(
                          color: Colors.white.withValues(alpha: 0.94),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: onToggleSave,
                            child: Padding(
                              padding: const EdgeInsets.all(6.5),
                              child: AnimatedSwitcher(
                                duration: PasuMotion.fast,
                                transitionBuilder: (child, anim) =>
                                    ScaleTransition(scale: anim, child: child),
                                child: Icon(
                                  isSaved
                                      ? Icons.bookmark_rounded
                                      : Icons.bookmark_border_rounded,
                                  key: ValueKey(isSaved),
                                  size: 18,
                                  color: isSaved
                                      ? PasuColors.primary
                                      : PasuColors.textPrimary,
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
      ],
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder({required this.breed});

  final String breed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [PasuColors.primarySoft, PasuColors.surfaceMuted],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: PasuColors.surface.withValues(alpha: 0.8),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.pets_rounded,
                size: 22,
                color: PasuColors.primary,
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                breed,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: PasuColors.secondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
