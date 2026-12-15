import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/cattle_listing_removal_helper.dart';
import '../../components/cattle_status_badge.dart';
import '../../components/seller_workspace_banner.dart';
import '../../models/app_error.dart';
import '../../models/cattle_listing.dart';
import '../../models/seller_verification.dart';
import '../../providers/auth_provider.dart';
import '../../providers/seller_provider.dart';
import '../../providers/service_providers.dart';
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
import '../../widgets/pasu_overlays.dart';
import '../../widgets/pasu_state_views.dart';

/// Seller workspace for managing livestock listings, verification status, and buyer enquiries.
class SellerHubScreen extends ConsumerStatefulWidget {
  const SellerHubScreen({super.key});

  @override
  ConsumerState<SellerHubScreen> createState() => _SellerHubScreenState();
}

class _SellerHubScreenState extends ConsumerState<SellerHubScreen> {
  String _selectedStatus = 'all';
  String _searchQuery = '';
  String _busyListingId = '';

  static const List<(String value, String label)> _statusTabs = [
    ('all', 'All'),
    ('approved', 'Approved'),
    ('pending', 'Pending'),
    ('draft', 'Draft'),
    ('rejected', 'Needs edits'),
    ('inactive', 'Hidden'),
    ('sold', 'Sold'),
  ];

  Future<void> _refreshAll() async {
    ref.invalidate(myListingsProvider);
    ref.invalidate(myEnquiriesProvider);
    ref.invalidate(verificationStateProvider);
    await Future.wait([
      ref.read(myListingsProvider.future).catchError((_) => <CattleListing>[]),
      ref
          .read(verificationStateProvider.future)
          .catchError((_) => const SellerVerificationState(isVerified: false)),
    ]);
  }

  Future<void> _updateStatus(CattleListing listing, String nextStatus) async {
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() => _busyListingId = listing.id);
    try {
      await container
          .read(cattleRepositoryProvider)
          .updateOwnListingStatus(
            listingId: listing.id,
            nextStatus: nextStatus,
          );
      invalidateListingMutationProvidersFromContainer(
        container,
        listingId: listing.id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              nextStatus == 'pending'
                  ? '${listing.title} submitted for review.'
                  : '${listing.title} updated to $nextStatus.',
            ),
          ),
        );
    } on AppError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to update listing status.')),
      );
    } finally {
      if (mounted) setState(() => _busyListingId = '');
    }
  }

  Future<void> _removeListing(CattleListing listing) async {
    setState(() => _busyListingId = listing.id);
    try {
      await confirmAndRemoveCattleListing(context: context, listing: listing);
    } finally {
      if (mounted) setState(() => _busyListingId = '');
    }
  }

  Future<void> _openVerificationSheet() async {
    final submitted = await showPasuBottomSheet<bool>(
      context: context,
      builder: (_) => const _VerificationRequestSheet(),
    );
    if (submitted == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verification request submitted for review.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final profile = authState.profile;
    final listingsAsync = ref.watch(myListingsProvider);
    final enquiriesAsync = ref.watch(myEnquiriesProvider);
    final verificationAsync = ref.watch(verificationStateProvider);

    final openEnquiries =
        enquiriesAsync.asData?.value
            .where((e) => e.isOpen && e.isReceived)
            .length ??
        0;

    return Scaffold(
      appBar: PasuAppBar(
        title: 'Seller Hub',
        showBrandMark: false,
        actions: [
          if (authState.isAuthenticated)
            Padding(
              padding: const EdgeInsets.only(right: PasuSpacing.xs),
              child: Badge(
                isLabelVisible: openEnquiries > 0,
                label: Text('$openEnquiries'),
                child: IconButton(
                  tooltip: 'Enquiries',
                  icon: const Icon(Icons.question_answer_outlined),
                  onPressed: () => context.push(AppRoutes.sellerEnquiries),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: authState.isAuthenticated
          ? FloatingActionButton.extended(
              onPressed: () {
                if (profile != null && !profile.isProfileComplete) {
                  context.push(AppRoutes.editProfile);
                } else {
                  context.push(AppRoutes.createListing);
                }
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text('List Cattle'),
            )
          : null,
      body: !authState.isAuthenticated
          ? ListView(
              padding: PasuSpacing.screenPadding,
              children: [
                SellerWorkspaceBanner(
                  isAuthenticated: false,
                  profile: null,
                  onPrimaryAction: () => context.push(AppRoutes.login),
                ),
              ],
            )
          : RefreshIndicator(
              onRefresh: _refreshAll,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(
                  PasuSpacing.md,
                  PasuSpacing.md,
                  PasuSpacing.md,
                  96,
                ),
                children: [
                  if (profile != null && !profile.isSellerReady) ...[
                    PasuFadeSlideIn(
                      index: 0,
                      child: _SellerSetupNotice(
                        profileComplete: profile.isProfileComplete,
                        farmingComplete: profile.farmingProfile.isComplete,
                        onEditPersonal: () =>
                            context.push(AppRoutes.editProfile),
                        onEditFarming: () =>
                            context.push(AppRoutes.farmingProfile),
                      ),
                    ),
                    const SizedBox(height: PasuSpacing.md),
                  ],
                  PasuFadeSlideIn(
                    index: 0,
                    child: _SellerSummaryStrip(
                      listings: listingsAsync.asData?.value ?? const [],
                      openEnquiries: openEnquiries,
                      onTapEnquiries: () =>
                          context.push(AppRoutes.sellerEnquiries),
                    ),
                  ),
                  const SizedBox(height: PasuSpacing.md),
                  verificationAsync.when(
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                    data: (state) => PasuFadeSlideIn(
                      index: 1,
                      child: _VerificationStatusCard(
                        state: state,
                        onRequestVerification: _openVerificationSheet,
                      ),
                    ),
                  ),
                  const SizedBox(height: PasuSpacing.md),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
                      boxShadow: PasuShadows.soft,
                    ),
                    child: TextField(
                      onChanged: (value) => setState(
                        () => _searchQuery = value.trim().toLowerCase(),
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Search your cattle listings',
                        prefixIcon: Icon(Icons.search_rounded, size: 20),
                      ),
                    ),
                  ),
                  const SizedBox(height: PasuSpacing.sm),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (
                          var index = 0;
                          index < _statusTabs.length;
                          index++
                        ) ...[
                          ChoiceChip(
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            label: Text(_statusTabs[index].$2),
                            selected: _selectedStatus == _statusTabs[index].$1,
                            onSelected: (_) => setState(
                              () => _selectedStatus = _statusTabs[index].$1,
                            ),
                          ),
                          if (index != _statusTabs.length - 1)
                            const SizedBox(width: PasuSpacing.xs),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: PasuSpacing.md),
                  listingsAsync.when(
                    loading: () => const Column(
                      children: [
                        PasuSkeletonCard(),
                        SizedBox(height: PasuSpacing.sm),
                        PasuSkeletonCard(),
                      ],
                    ),
                    error: (error, _) => PasuErrorView(
                      title: 'Listings unavailable',
                      message: AppError.userMessage(error),
                      onRetry: () => ref.invalidate(myListingsProvider),
                    ),
                    data: (allListings) {
                      final filtered = allListings.where((item) {
                        final matchesStatus =
                            _selectedStatus == 'all' ||
                            item.listingStatus.toLowerCase() == _selectedStatus;
                        final matchesQuery =
                            _searchQuery.isEmpty ||
                            item.title.toLowerCase().contains(_searchQuery) ||
                            item.breed.toLowerCase().contains(_searchQuery) ||
                            item.district.toLowerCase().contains(_searchQuery);
                        return matchesStatus && matchesQuery;
                      }).toList();

                      if (filtered.isEmpty) {
                        return PasuEmptyView(
                          icon: Icons.storefront_outlined,
                          title: allListings.isEmpty
                              ? 'No cattle listings yet'
                              : 'No matching listings',
                          description: allListings.isEmpty
                              ? 'Create your first cattle listing with photos and milk yield details.'
                              : 'Clear status filters or search text to view your other listings.',
                          actionLabel: allListings.isEmpty
                              ? 'Create listing'
                              : 'Show all',
                          onAction: () {
                            if (allListings.isEmpty) {
                              context.push(AppRoutes.createListing);
                            } else {
                              setState(() {
                                _selectedStatus = 'all';
                                _searchQuery = '';
                              });
                            }
                          },
                        );
                      }

                      return Column(
                        children: [
                          for (var i = 0; i < filtered.length; i++) ...[
                            PasuFadeSlideIn(
                              index: i,
                              child: _SellerListingRowCard(
                                listing: filtered[i],
                                isBusy: _busyListingId == filtered[i].id,
                                onView: () => context.push(
                                  AppRoutes.listingDetailPath(filtered[i].id),
                                ),
                                onEdit: filtered[i].canSellerEdit
                                    ? () => context.push(
                                        AppRoutes.editListingPath(
                                          filtered[i].id,
                                        ),
                                      )
                                    : null,
                                onSubmitPending:
                                    (filtered[i].listingStatus == 'draft' ||
                                        filtered[i].isRejected)
                                    ? () =>
                                          _updateStatus(filtered[i], 'pending')
                                    : null,
                                onMoveDraft:
                                    (filtered[i].listingStatus == 'pending' ||
                                        filtered[i].listingStatus == 'inactive')
                                    ? () => _updateStatus(filtered[i], 'draft')
                                    : null,
                                onHide: filtered[i].isApproved
                                    ? () =>
                                          _updateStatus(filtered[i], 'inactive')
                                    : null,
                                onDelete: () => _removeListing(filtered[i]),
                              ),
                            ),
                            const SizedBox(height: PasuSpacing.sm),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
    );
  }
}

class _SellerSetupNotice extends StatelessWidget {
  const _SellerSetupNotice({
    required this.profileComplete,
    required this.farmingComplete,
    required this.onEditPersonal,
    required this.onEditFarming,
  });

  final bool profileComplete;
  final bool farmingComplete;
  final VoidCallback onEditPersonal;
  final VoidCallback onEditFarming;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PasuCard(
      backgroundColor: scheme.primaryContainer.withValues(alpha: 0.38),
      borderColor: PasuColors.successBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            profileComplete
                ? 'Complete your farming profile'
                : 'Complete contact details before publishing',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: PasuSpacing.xxs),
          Text(
            profileComplete
                ? 'Buyers trust listings with your farm details and herd experience.'
                : 'Name, email, phone number, district, and city are required by Pasu before listing submission.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: PasuSpacing.sm),
          Wrap(
            spacing: PasuSpacing.xs,
            runSpacing: PasuSpacing.xs,
            children: [
              if (!profileComplete)
                PasuButton(
                  label: 'Edit Personal Info',
                  variant: PasuButtonVariant.outlined,
                  onPressed: onEditPersonal,
                ),
              if (!farmingComplete)
                PasuButton(
                  label: 'Farming Profile',
                  variant: PasuButtonVariant.tonal,
                  onPressed: onEditFarming,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SellerSummaryStrip extends StatelessWidget {
  const _SellerSummaryStrip({
    required this.listings,
    required this.openEnquiries,
    required this.onTapEnquiries,
  });

  final List<CattleListing> listings;
  final int openEnquiries;
  final VoidCallback onTapEnquiries;

  @override
  Widget build(BuildContext context) {
    final pendingCount = listings
        .where((l) => l.listingStatus.toLowerCase() == 'pending')
        .length;
    final approvedCount = listings.where((l) => l.isApproved).length;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _MetricTile(
              label: 'Live',
              value: '$approvedCount',
              icon: Icons.check_circle_outline_rounded,
            ),
          ),
          const SizedBox(width: PasuSpacing.xs),
          Expanded(
            child: _MetricTile(
              label: 'Pending',
              value: '$pendingCount',
              icon: Icons.schedule_rounded,
            ),
          ),
          const SizedBox(width: PasuSpacing.xs),
          Expanded(
            child: _MetricTile(
              label: 'Enquiries',
              value: '$openEnquiries',
              icon: Icons.question_answer_outlined,
              onTap: onTapEnquiries,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PasuCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: PasuSpacing.sm,
        vertical: PasuSpacing.sm + 2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PasuTypography.priceStyle(context, fontSize: 20),
                ),
              ),
              const SizedBox(width: PasuSpacing.xxs),
              Icon(icon, size: 16, color: scheme.secondary),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerificationStatusCard extends StatelessWidget {
  const _VerificationStatusCard({
    required this.state,
    required this.onRequestVerification,
  });

  final SellerVerificationState state;
  final VoidCallback onRequestVerification;

  @override
  Widget build(BuildContext context) {
    final request = state.latestRequest;
    final (badgeLabel, tone, subtitle) = state.isVerified
        ? (
            'Verified Seller',
            PasuBadgeTone.success,
            'Your verified status appears on your seller account.',
          )
        : state.hasPendingRequest
        ? (
            'Verification Pending',
            PasuBadgeTone.warning,
            'Pasu administrators are reviewing your verification request.',
          )
        : (request != null && request.isRejected)
        ? (
            'Needs Resubmission',
            PasuBadgeTone.error,
            request.rejectionReason?.trim().isNotEmpty == true
                ? request.rejectionReason!
                : 'Previous verification request was declined. Submit updated farm details.',
          )
        : (
            'Unverified Seller',
            PasuBadgeTone.neutral,
            'Apply for seller verification to build extra trust with dairy buyers.',
          );

    return PasuCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PasuBadge(label: badgeLabel, tone: tone, compact: true),
                const SizedBox(height: PasuSpacing.xs),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          if (!state.isVerified && !state.hasPendingRequest) ...[
            const SizedBox(width: PasuSpacing.sm),
            PasuButton(
              label: 'Verify',
              variant: PasuButtonVariant.outlined,
              onPressed: onRequestVerification,
            ),
          ],
        ],
      ),
    );
  }
}

class _SellerListingRowCard extends StatelessWidget {
  const _SellerListingRowCard({
    required this.listing,
    required this.isBusy,
    required this.onView,
    this.onEdit,
    this.onSubmitPending,
    this.onMoveDraft,
    this.onHide,
    this.onDelete,
  });

  final CattleListing listing;
  final bool isBusy;
  final VoidCallback onView;
  final VoidCallback? onEdit;
  final VoidCallback? onSubmitPending;
  final VoidCallback? onMoveDraft;
  final VoidCallback? onHide;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final imageUrl = listing.primaryImageUrl;

    return PasuCard(
      onTap: onView,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
                child: SizedBox(
                  width: 76,
                  height: 76,
                  child: imageUrl != null && imageUrl.isNotEmpty
                      ? Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          cacheWidth: 300,
                          gaplessPlayback: true,
                          errorBuilder: (_, _, _) => Container(
                            color: PasuColors.primarySoft,
                            child: const Icon(
                              Icons.pets_rounded,
                              color: PasuColors.primary,
                            ),
                          ),
                        )
                      : Container(
                          color: PasuColors.primarySoft,
                          child: const Icon(
                            Icons.pets_rounded,
                            color: PasuColors.primary,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: PasuSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            listing.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                        const SizedBox(width: PasuSpacing.xs),
                        CattleListingStatusBadge(status: listing.listingStatus),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${listing.breed} · ${listing.city}, ${listing.district}',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      FormattingService.formatLkr(listing.askingPriceLkr),
                      style: PasuTypography.priceStyle(context, fontSize: 15),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (listing.isRejected &&
              (listing.rejectionReason?.trim().isNotEmpty ?? false)) ...[
            const SizedBox(height: PasuSpacing.xs),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(PasuSpacing.xs + 2),
              decoration: BoxDecoration(
                color: PasuColors.errorBg.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(PasuSpacing.radiusSm),
              ),
              child: Text(
                'Note: ${listing.rejectionReason!}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: PasuColors.errorLight,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: PasuSpacing.sm),
          Wrap(
            spacing: PasuSpacing.xs,
            runSpacing: PasuSpacing.xs,
            children: [
              if (onEdit != null)
                OutlinedButton.icon(
                  onPressed: isBusy ? null : onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                ),
              if (onSubmitPending != null)
                FilledButton.tonal(
                  onPressed: isBusy ? null : onSubmitPending,
                  child: const Text('Submit review'),
                ),
              if (onMoveDraft != null)
                OutlinedButton(
                  onPressed: isBusy ? null : onMoveDraft,
                  child: const Text('Move to draft'),
                ),
              if (onHide != null)
                OutlinedButton.icon(
                  onPressed: isBusy ? null : onHide,
                  icon: const Icon(Icons.visibility_off_outlined, size: 16),
                  label: const Text('Hide'),
                ),
              TextButton(
                onPressed: isBusy ? null : onView,
                child: const Text('Details'),
              ),
              if (onDelete != null)
                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: scheme.error),
                  onPressed: isBusy ? null : onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: const Text('Remove'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VerificationRequestSheet extends StatefulWidget {
  const _VerificationRequestSheet();

  @override
  State<_VerificationRequestSheet> createState() =>
      _VerificationRequestSheetState();
}

class _VerificationRequestSheetState extends State<_VerificationRequestSheet> {
  final TextEditingController _controller = TextEditingController();
  bool _submitting = false;
  String? _sheetError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _submitting = true;
      _sheetError = null;
    });
    try {
      await container
          .read(verificationRepositoryProvider)
          .requestVerification(note: _controller.text);
      container.invalidate(verificationStateProvider);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AppError catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _sheetError = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _sheetError = 'Unable to submit verification request.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        PasuSpacing.md,
        0,
        PasuSpacing.md,
        PasuSpacing.lg + bottomInset,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Request Seller Verification',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: PasuSpacing.xxs),
          Text(
            'Add farm registration details or veterinary contact notes for Pasu moderation review.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: PasuSpacing.md),
          TextField(
            controller: _controller,
            enabled: !_submitting,
            minLines: 3,
            maxLines: 5,
            decoration: InputDecoration(
              labelText: 'Farm & verification notes (optional)',
              hintText: 'Dairy board registration, vet references, or farm address notes',
              errorText: _sheetError,
            ),
          ),
          const SizedBox(height: PasuSpacing.md),
          PasuButton(
            label: 'Submit Verification Request',
            icon: Icons.verified_user_outlined,
            isLoading: _submitting,
            fullWidth: true,
            onPressed: _submitting ? null : _submit,
          ),
        ],
      ),
    );
  }
}
