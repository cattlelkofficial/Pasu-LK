import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_error.dart';
import '../../models/seller_enquiry.dart';
import '../../providers/seller_provider.dart';
import '../../providers/service_providers.dart';
import '../../routing/app_routes.dart';
import '../../services/formatting_service.dart';
import '../../theme/pasu_spacing.dart';
import '../../theme/pasu_typography.dart';
import '../../widgets/pasu_app_bar.dart';
import '../../widgets/pasu_badge.dart';
import '../../widgets/pasu_card.dart';
import '../../widgets/pasu_motion.dart';
import '../../widgets/pasu_state_views.dart';

/// Buyer & seller enquiries feed backed by `public.enquiries`.
class SellerEnquiriesScreen extends ConsumerStatefulWidget {
  const SellerEnquiriesScreen({super.key});

  @override
  ConsumerState<SellerEnquiriesScreen> createState() =>
      _SellerEnquiriesScreenState();
}

class _SellerEnquiriesScreenState extends ConsumerState<SellerEnquiriesScreen> {
  String _filter = 'all';
  String _busyId = '';

  Future<void> _updateStatus(SellerEnquiry enquiry, String nextStatus) async {
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() => _busyId = enquiry.id);
    try {
      await container
          .read(enquiriesRepositoryProvider)
          .updateEnquiryStatus(enquiryId: enquiry.id, status: nextStatus);
      container.invalidate(myEnquiriesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Enquiry marked as $nextStatus.')),
        );
    } on AppError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to update enquiry status.')),
      );
    } finally {
      if (mounted) setState(() => _busyId = '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final enquiriesAsync = ref.watch(myEnquiriesProvider);

    return Scaffold(
      appBar: const PasuAppBar(title: 'Enquiries', showBrandMark: false),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myEnquiriesProvider);
          await ref
              .read(myEnquiriesProvider.future)
              .catchError((_) => <SellerEnquiry>[]);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: PasuSpacing.screenPadding,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var index = 0; index < 4; index++) ...[
                    Builder(
                      builder: (context) {
                        const options = [
                          ('all', 'All'),
                          ('received', 'Received'),
                          ('sent', 'Sent'),
                          ('open', 'Open'),
                        ];
                        final option = options[index];
                        return ChoiceChip(
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          label: Text(option.$2),
                          selected: _filter == option.$1,
                          onSelected: (_) =>
                              setState(() => _filter = option.$1),
                        );
                      },
                    ),
                    if (index != 3) const SizedBox(width: PasuSpacing.xs),
                  ],
                ],
              ),
            ),
            const SizedBox(height: PasuSpacing.md),
            enquiriesAsync.when(
              loading: () => const Column(
                children: [
                  PasuSkeletonCard(),
                  SizedBox(height: PasuSpacing.sm),
                  PasuSkeletonCard(),
                ],
              ),
              error: (error, _) => PasuErrorView(
                title: 'Enquiries unavailable',
                message: AppError.userMessage(error),
                onRetry: () => ref.invalidate(myEnquiriesProvider),
              ),
              data: (items) {
                final filtered = items.where((item) {
                  return switch (_filter) {
                    'received' => item.isReceived,
                    'sent' => !item.isReceived,
                    'open' => item.isOpen,
                    _ => true,
                  };
                }).toList();

                if (filtered.isEmpty) {
                  return PasuEmptyView(
                    icon: Icons.question_answer_outlined,
                    title: items.isEmpty
                        ? 'No enquiries yet'
                        : 'No matching enquiries',
                    description: items.isEmpty
                        ? 'Enquiries you send to sellers or receive on your cattle listings will appear here.'
                        : 'Switch filter tabs to view other enquiries.',
                    actionLabel: items.isEmpty ? 'Explore Cattle' : 'Show all',
                    onAction: () {
                      if (items.isEmpty) {
                        context.go(AppRoutes.explore);
                      } else {
                        setState(() => _filter = 'all');
                      }
                    },
                  );
                }

                return Column(
                  children: [
                    for (var i = 0; i < filtered.length; i++) ...[
                      PasuFadeSlideIn(
                        index: i,
                        child: _EnquiryCard(
                          enquiry: filtered[i],
                          isBusy: _busyId == filtered[i].id,
                          onOpenListing: () => context.push(
                            AppRoutes.listingDetailPath(filtered[i].listingId),
                          ),
                          onMarkReplied:
                              filtered[i].isReceived && filtered[i].isOpen
                              ? () => _updateStatus(filtered[i], 'replied')
                              : null,
                          onClose:
                              filtered[i].isReceived &&
                                  filtered[i].enquiryStatus != 'closed'
                              ? () => _updateStatus(filtered[i], 'closed')
                              : null,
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

class _EnquiryCard extends StatelessWidget {
  const _EnquiryCard({
    required this.enquiry,
    required this.isBusy,
    required this.onOpenListing,
    this.onMarkReplied,
    this.onClose,
  });

  final SellerEnquiry enquiry;
  final bool isBusy;
  final VoidCallback onOpenListing;
  final VoidCallback? onMarkReplied;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final statusTone = switch (enquiry.enquiryStatus.toLowerCase()) {
      'replied' => PasuBadgeTone.success,
      'closed' => PasuBadgeTone.neutral,
      _ => PasuBadgeTone.warning,
    };

    return PasuCard(
      onTap: onOpenListing,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Wrap(
                  spacing: PasuSpacing.xs,
                  runSpacing: PasuSpacing.xs,
                  children: [
                    PasuBadge(
                      label: enquiry.isReceived ? 'Received' : 'Sent',
                      tone: enquiry.isReceived
                          ? PasuBadgeTone.primary
                          : PasuBadgeTone.neutral,
                      compact: true,
                    ),
                    PasuBadge(
                      label: enquiry.enquiryStatus.toUpperCase(),
                      tone: statusTone,
                      compact: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: PasuSpacing.sm),
              Flexible(
                flex: 0,
                child: Text(
                  DateFormat.yMMMd().format(enquiry.createdAt),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
          const SizedBox(height: PasuSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  enquiry.listingTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              if (enquiry.listingPriceLkr != null) ...[
                const SizedBox(width: PasuSpacing.sm),
                Text(
                  FormattingService.formatLkr(enquiry.listingPriceLkr!),
                  style: PasuTypography.priceStyle(context, fontSize: 14),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(
            enquiry.counterpartName,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: PasuSpacing.xs + 2),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(PasuSpacing.sm),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Text(
              enquiry.message,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          if (onMarkReplied != null || onClose != null) ...[
            const SizedBox(height: PasuSpacing.sm),
            Wrap(
              spacing: PasuSpacing.xs,
              runSpacing: PasuSpacing.xs,
              children: [
                if (onMarkReplied != null)
                  FilledButton.tonal(
                    onPressed: isBusy ? null : onMarkReplied,
                    child: const Text('Mark replied'),
                  ),
                if (onClose != null)
                  OutlinedButton(
                    onPressed: isBusy ? null : onClose,
                    child: const Text('Close'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
