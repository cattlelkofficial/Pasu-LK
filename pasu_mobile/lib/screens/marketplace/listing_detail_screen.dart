import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/cattle_chat_helper.dart';
import '../../components/cattle_enquiry_sheet.dart';
import '../../components/cattle_health_specs_card.dart';
import '../../components/cattle_image_gallery.dart';
import '../../components/cattle_listing_removal_helper.dart';
import '../../components/cattle_quick_preview_sheet.dart';
import '../../components/cattle_seller_card.dart';
import '../../components/cattle_status_badge.dart';
import '../../models/app_error.dart';
import '../../models/cattle_listing.dart';
import '../../providers/auth_provider.dart';
import '../../providers/marketplace_provider.dart';
import '../../providers/seller_provider.dart';
import '../../routing/app_routes.dart';
import '../../services/formatting_service.dart';
import '../../theme/pasu_colors.dart';
import '../../theme/pasu_spacing.dart';
import '../../theme/pasu_typography.dart';
import '../../widgets/pasu_app_bar.dart';
import '../../widgets/pasu_badge.dart';
import '../../widgets/pasu_button.dart';
import '../../widgets/pasu_card.dart';
import '../../widgets/pasu_motion.dart';
import '../../widgets/pasu_state_views.dart';

/// Full livestock listing details screen for `/cattle/:id`.
class CattleListingDetailScreen extends ConsumerStatefulWidget {
  const CattleListingDetailScreen({super.key, required this.listingId});

  final String listingId;

  @override
  ConsumerState<CattleListingDetailScreen> createState() =>
      _CattleListingDetailScreenState();
}

class _CattleListingDetailScreenState
    extends ConsumerState<CattleListingDetailScreen> {
  bool _notesExpanded = true;
  bool _removing = false;

  Future<void> _removeOwnedListing(CattleListing listing) async {
    if (_removing) return;
    setState(() => _removing = true);
    try {
      await confirmAndRemoveCattleListing(
        context: context,
        listing: listing,
        popOnSuccess: true,
      );
    } finally {
      if (mounted) setState(() => _removing = false);
    }
  }

  Future<void> _copyListingSummary(
    BuildContext context,
    CattleListing listing,
  ) async {
    final summary =
        '${listing.title} (${listing.breed}) — '
        '${FormattingService.formatLkr(listing.askingPriceLkr)} in '
        '${listing.city}, ${listing.district} on Pasu';
    await Clipboard.setData(ClipboardData(text: summary));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Listing summary copied to clipboard.')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final listingAsync = ref.watch(listingDetailProvider(widget.listingId));
    final savedIds = ref.watch(savedIdsProvider).asData?.value ?? const {};
    final currentUserId = ref.watch(authProvider.select((s) => s.user?.id));
    final sellerContactAsync = ref.watch(
      sellerContactProvider(widget.listingId),
    );

    return listingAsync.when(
      loading: () => const Scaffold(
        appBar: PasuAppBar(title: 'Cattle Details', showBrandMark: false),
        body: PasuLoadingView(message: 'Loading cattle listing...'),
      ),
      error: (error, _) => Scaffold(
        appBar: const PasuAppBar(title: 'Cattle Details', showBrandMark: false),
        body: Center(
          child: SingleChildScrollView(
            padding: PasuSpacing.screenPadding,
            child: PasuErrorView(
              title: 'Listing unavailable',
              message: AppError.userMessage(error),
              onRetry: () =>
                  ref.invalidate(listingDetailProvider(widget.listingId)),
            ),
          ),
        ),
      ),
      data: (listing) {
        if (listing == null) {
          return Scaffold(
            appBar: const PasuAppBar(
              title: 'Cattle Details',
              showBrandMark: false,
            ),
            body: Center(
              child: SingleChildScrollView(
                padding: PasuSpacing.screenPadding,
                child: PasuEmptyView(
                  icon: Icons.pets_outlined,
                  title: 'Listing not found',
                  description: 'This listing may no longer be approved or available in the marketplace.',
                  actionLabel: 'Browse cattle',
                  onAction: () => context.go(AppRoutes.explore),
                ),
              ),
            ),
          );
        }

        final isSaved = savedIds.contains(listing.id);
        final isOwner =
            currentUserId != null && currentUserId == listing.sellerId;
        final contact = sellerContactAsync.asData?.value;
        final scheme = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: PasuAppBar(
            title: listing.breed,
            showBrandMark: false,
            actions: [
              IconButton(
                tooltip: isSaved ? 'Remove bookmark' : 'Save listing',
                icon: AnimatedSwitcher(
                  duration: PasuMotion.fast,
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: Icon(
                    isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    key: ValueKey(isSaved),
                    color: isSaved ? scheme.primary : null,
                  ),
                ),
                onPressed: () => toggleCattleBookmarkWithFeedback(
                  context: context,
                  ref: ref,
                  listing: listing,
                ),
              ),
              IconButton(
                tooltip: 'Copy listing summary',
                icon: const Icon(Icons.share_outlined),
                onPressed: () => _copyListingSummary(context, listing),
              ),
              if (isOwner)
                IconButton(
                  tooltip: 'Remove listing',
                  icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
                  onPressed: _removing
                      ? null
                      : () => _removeOwnedListing(listing),
                ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(listingDetailProvider(widget.listingId));
              await ref
                  .read(listingDetailProvider(widget.listingId).future)
                  .catchError((_) => null);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: PasuSpacing.md),
              children: [
                CattleImageGallery(
                  images: listing.images,
                  height: 305,
                  fallbackBreed: listing.breed,
                  enableFullscreen: listing.images.isNotEmpty,
                ),
                Padding(
                  padding: PasuSpacing.screenPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!listing.isApproved || isOwner) ...[
                        Wrap(
                          spacing: PasuSpacing.sm,
                          runSpacing: PasuSpacing.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            CattleListingStatusBadge(
                              status: listing.listingStatus,
                              compact: false,
                            ),
                            if (listing.createdAt != null)
                              Text(
                                'Listed ${DateFormat.yMMMd().format(listing.createdAt!)}',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: scheme.onSurfaceVariant),
                              ),
                          ],
                        ),
                        const SizedBox(height: PasuSpacing.sm),
                      ],
                      if (isOwner &&
                          listing.isRejected &&
                          (listing.rejectionReason?.trim().isNotEmpty ??
                              false)) ...[
                        PasuCard(
                          backgroundColor: scheme.errorContainer.withValues(
                            alpha: 0.4,
                          ),
                          borderColor: scheme.error.withValues(alpha: 0.25),
                          elevated: false,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                color: PasuColors.errorLight,
                              ),
                              const SizedBox(width: PasuSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Review feedback',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                            color: PasuColors.errorLight,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      listing.rejectionReason!,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: PasuSpacing.md),
                      ],
                      PasuFadeSlideIn(
                        index: 0,
                        child: PasuCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                listing.title,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium,
                              ),
                              const SizedBox(height: PasuSpacing.xs),
                              Text(
                                FormattingService.formatLkr(
                                  listing.askingPriceLkr,
                                ),
                                style: PasuTypography.priceStyle(
                                  context,
                                  fontSize: 24,
                                ),
                              ),
                              const SizedBox(height: PasuSpacing.sm + 2),
                              Wrap(
                                spacing: PasuSpacing.xs,
                                runSpacing: PasuSpacing.xs,
                                children: [
                                  PasuBadge(
                                    label:
                                        '${listing.city}, ${listing.district}',
                                    tone: PasuBadgeTone.neutral,
                                    icon: Icons.location_on_outlined,
                                  ),
                                  PasuBadge(
                                    label: listing.breed,
                                    tone: PasuBadgeTone.primary,
                                    icon: Icons.pets_outlined,
                                  ),
                                  if (listing.dailyYieldLiters > 0)
                                    PasuBadge(
                                      label: FormattingService.formatMilkYield(
                                        listing.dailyYieldLiters,
                                      ),
                                      tone: PasuBadgeTone.success,
                                      icon: Icons.water_drop_outlined,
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
                        child: CattleHealthSpecsCard(listing: listing),
                      ),
                      const SizedBox(height: PasuSpacing.md),
                      PasuFadeSlideIn(
                        index: 2,
                        child: PasuCard(
                          child: PasuExpandableSection(
                            expanded: _notesExpanded,
                            onToggle: () => setState(
                              () => _notesExpanded = !_notesExpanded,
                            ),
                            header: Text(
                              'Description & Farm Notes',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.only(
                                top: PasuSpacing.xs,
                              ),
                              child: Text(
                                listing.description.trim().isEmpty
                                    ? 'No additional farm notes were provided by the seller.'
                                    : listing.description.trim(),
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (contact != null) ...[
                        const SizedBox(height: PasuSpacing.md),
                        PasuFadeSlideIn(
                          index: 3,
                          child: PasuCard(
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: scheme.primaryContainer,
                                    borderRadius: BorderRadius.circular(
                                      PasuSpacing.radiusMd,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.phone_outlined,
                                    color: scheme.primary,
                                  ),
                                ),
                                const SizedBox(width: PasuSpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Seller phone on record',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelMedium,
                                      ),
                                      Text(
                                        contact.phone,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: PasuSpacing.md),
                      PasuFadeSlideIn(
                        index: 4,
                        child: CattleSellerCard(
                          sellerName: listing.sellerName,
                          locationLabel: '${listing.city}, ${listing.district}',
                          isVerified: listing.sellerVerified,
                          farmSummary: isOwner
                              ? 'This is your listing. Manage edits and review status from Seller Hub.'
                              : 'Connect directly with the farmer for cattle inspection or milking records.',
                          onSendEnquiry: isOwner
                              ? null
                              : () => showSendEnquirySheet(
                                  context: context,
                                  listing: listing,
                                ),
                          onMessageSeller: isOwner
                              ? null
                              : () => openCattleConversation(
                                  context: context,
                                  ref: ref,
                                  listing: listing,
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surface,
                boxShadow: PasuShadows.dock,
                border: Border(top: BorderSide(color: scheme.outlineVariant)),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  PasuSpacing.md,
                  PasuSpacing.sm,
                  PasuSpacing.md,
                  PasuSpacing.sm,
                ),
                child: isOwner
                    ? Row(
                        children: [
                          if (listing.canSellerEdit) ...[
                            Expanded(
                              child: PasuButton(
                                label: 'Edit Listing',
                                icon: Icons.edit_outlined,
                                onPressed: () => context.push(
                                  AppRoutes.editListingPath(listing.id),
                                ),
                              ),
                            ),
                            const SizedBox(width: PasuSpacing.sm),
                          ],
                          Expanded(
                            child: PasuButton(
                              label: 'Seller Hub',
                              icon: Icons.storefront_outlined,
                              compact: true,
                              variant: listing.canSellerEdit
                                  ? PasuButtonVariant.outlined
                                  : PasuButtonVariant.primary,
                              onPressed: () =>
                                  context.push(AppRoutes.sellerDashboard),
                            ),
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: PasuButton(
                              label: 'Message',
                              icon: Icons.chat_bubble_outline_rounded,
                              compact: true,
                              variant: PasuButtonVariant.outlined,
                              onPressed: () => openCattleConversation(
                                context: context,
                                ref: ref,
                                listing: listing,
                              ),
                            ),
                          ),
                          const SizedBox(width: PasuSpacing.sm),
                          Expanded(
                            flex: 3,
                            child: PasuButton(
                              label: 'Send Enquiry',
                              icon: Icons.assignment_outlined,
                              compact: true,
                              onPressed: () => showSendEnquirySheet(
                                context: context,
                                listing: listing,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}
