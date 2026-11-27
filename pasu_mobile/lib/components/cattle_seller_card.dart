import 'package:material_ui/material_ui.dart';

import '../theme/pasu_colors.dart';
import '../theme/pasu_spacing.dart';
import '../widgets/pasu_badge.dart';
import '../widgets/pasu_button.dart';
import '../widgets/pasu_card.dart';

/// Displays seller verification details and quick communication triggers.
class CattleSellerCard extends StatelessWidget {
  const CattleSellerCard({
    super.key,
    required this.sellerName,
    required this.locationLabel,
    this.isVerified = false,
    this.farmSummary,
    this.onMessageSeller,
    this.onSendEnquiry,
  });

  final String sellerName;
  final String locationLabel;
  final bool isVerified;
  final String? farmSummary;
  final VoidCallback? onMessageSeller;
  final VoidCallback? onSendEnquiry;

  String get _initials {
    final parts = sellerName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'P';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return PasuCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: PasuColors.primarySoft,
                child: Text(
                  _initials,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: PasuColors.primary,
                    fontWeight: FontWeight.w700,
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
                        Flexible(
                          child: Text(
                            sellerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        if (isVerified) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.verified_rounded,
                            size: 16,
                            color: PasuColors.secondary,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      locationLabel,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (isVerified)
                const PasuBadge(
                  label: 'Verified',
                  tone: PasuBadgeTone.success,
                  compact: true,
                ),
            ],
          ),
          if (farmSummary != null && farmSummary!.isNotEmpty) ...[
            const SizedBox(height: PasuSpacing.sm),
            Text(farmSummary!, style: Theme.of(context).textTheme.bodySmall),
          ],
          if (onSendEnquiry != null || onMessageSeller != null) ...[
            const SizedBox(height: PasuSpacing.md),
            Row(
              children: [
                if (onSendEnquiry != null)
                  Expanded(
                    child: PasuButton(
                      label: 'Enquire',
                      icon: Icons.assignment_outlined,
                      variant: PasuButtonVariant.outlined,
                      onPressed: onSendEnquiry,
                    ),
                  ),
                if (onSendEnquiry != null && onMessageSeller != null)
                  const SizedBox(width: PasuSpacing.xs),
                if (onMessageSeller != null)
                  Expanded(
                    child: PasuButton(
                      label: 'Message Seller',
                      icon: Icons.chat_bubble_outline_rounded,
                      onPressed: onMessageSeller,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
