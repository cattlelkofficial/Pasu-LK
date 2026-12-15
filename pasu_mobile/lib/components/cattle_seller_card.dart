import 'package:material_ui/material_ui.dart';

import '../theme/pasu_colors.dart';
import '../theme/pasu_spacing.dart';
import '../widgets/pasu_button.dart';
import '../widgets/pasu_card.dart';

/// Displays seller contact details and quick communication triggers.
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
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: PasuColors.primarySoft,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: PasuColors.successBorder,
                    width: 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  _initials,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: PasuColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: PasuSpacing.sm + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sellerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: scheme.secondary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            locationLabel,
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
          if (farmSummary != null && farmSummary!.isNotEmpty) ...[
            const SizedBox(height: PasuSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(PasuSpacing.sm),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Text(
                farmSummary!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
          if (onSendEnquiry != null || onMessageSeller != null) ...[
            const SizedBox(height: PasuSpacing.md),
            Row(
              children: [
                if (onSendEnquiry != null)
                  Expanded(
                    flex: 2,
                    child: PasuButton(
                      label: 'Enquire',
                      icon: Icons.assignment_outlined,
                      variant: PasuButtonVariant.outlined,
                      compact: true,
                      onPressed: onSendEnquiry,
                    ),
                  ),
                if (onSendEnquiry != null && onMessageSeller != null)
                  const SizedBox(width: PasuSpacing.xs),
                if (onMessageSeller != null)
                  Expanded(
                    flex: 3,
                    child: PasuButton(
                      label: 'Message Seller',
                      icon: Icons.chat_bubble_outline_rounded,
                      compact: true,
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
