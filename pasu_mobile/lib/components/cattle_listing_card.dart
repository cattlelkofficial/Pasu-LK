import 'package:material_ui/material_ui.dart';

import '../models/cattle_listing.dart';
import '../services/formatting_service.dart';
import '../theme/pasu_colors.dart';
import '../theme/pasu_spacing.dart';
import '../theme/pasu_typography.dart';
import '../widgets/pasu_card.dart';
import 'cattle_status_badge.dart';

enum CattleCardLayout { grid, horizontal }

/// Reusable livestock marketplace card adapting MarketKy's clean card rhythm
/// strictly for cattle domain metrics (breed, age, gender, yield, LKR, location).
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
              sellerVerified: listing.sellerVerified,
              showStatusBadge: showStatusBadge,
              isSaved: isSaved,
              onToggleSave: onToggleSave,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(PasuSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontFamily: PasuTypography.displayFontFamily),
                ),
                const SizedBox(height: 3),
                Text(
                  '${listing.breed} · ${listing.gender} · $ageText',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: PasuSpacing.xs),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        FormattingService.formatLkr(listing.askingPriceLkr),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PasuTypography.priceStyle(context, fontSize: 15),
                      ),
                    ),
                    if (listing.dailyYieldLiters > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: PasuColors.accentSoft,
                          borderRadius: BorderRadius.circular(
                            PasuSpacing.radiusPill,
                          ),
                        ),
                        child: Text(
                          FormattingService.formatMilkYield(
                            listing.dailyYieldLiters,
                          ),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: const Color(0xFF6B4B19),
                                fontSize: 10.5,
                              ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: PasuSpacing.xs),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: scheme.onSurfaceVariant,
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            height: 112,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
              child: _CattlePhotoHeader(
                imageUrl: listing.primaryImageUrl,
                breed: listing.breed,
                listingStatus: listing.listingStatus,
                sellerVerified: listing.sellerVerified,
                showStatusBadge: false,
                isSaved: isSaved,
                onToggleSave: onToggleSave,
              ),
            ),
          ),
          const SizedBox(width: PasuSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showStatusBadge) ...[
                  CattleListingStatusBadge(status: listing.listingStatus),
                  const SizedBox(height: 4),
                ],
                Text(
                  listing.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontFamily: PasuTypography.displayFontFamily),
                ),
                const SizedBox(height: 2),
                Text(
                  '${listing.breed} · ${listing.gender} · $ageText',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 6),
                Text(
                  FormattingService.formatLkr(listing.askingPriceLkr),
                  style: PasuTypography.priceStyle(context, fontSize: 16),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: scheme.onSurfaceVariant,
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
                    if (listing.dailyYieldLiters > 0)
                      Text(
                        FormattingService.formatMilkYield(
                          listing.dailyYieldLiters,
                        ),
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: scheme.secondary),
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

class _CattlePhotoHeader extends StatelessWidget {
  const _CattlePhotoHeader({
    required this.imageUrl,
    required this.breed,
    required this.listingStatus,
    required this.sellerVerified,
    required this.showStatusBadge,
    required this.isSaved,
    this.onToggleSave,
  });

  final String? imageUrl;
  final String breed;
  final String listingStatus;
  final bool sellerVerified;
  final bool showStatusBadge;
  final bool isSaved;
  final VoidCallback? onToggleSave;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (imageUrl != null && imageUrl!.isNotEmpty)
          Image.network(
            imageUrl!,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return Container(color: scheme.surfaceContainer);
            },
            errorBuilder: (context, error, stackTrace) =>
                _PhotoPlaceholder(breed: breed),
          )
        else
          _PhotoPlaceholder(breed: breed),
        if (showStatusBadge)
          Positioned(
            top: 8,
            left: 8,
            child: CattleListingStatusBadge(status: listingStatus),
          )
        else if (sellerVerified)
          Positioned(
            top: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: PasuColors.primary.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(PasuSpacing.radiusPill),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.verified_rounded,
                    size: 12,
                    color: PasuColors.accent,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Verified',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (onToggleSave != null)
          Positioned(
            top: 8,
            right: 8,
            child: Material(
              color: Colors.white.withValues(alpha: 0.92),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onToggleSave,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    size: 18,
                    color: isSaved
                        ? PasuColors.primary
                        : PasuColors.textPrimary,
                  ),
                ),
              ),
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
    return Container(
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
            const Icon(Icons.pets_rounded, size: 28, color: PasuColors.primary),
            const SizedBox(height: 4),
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
