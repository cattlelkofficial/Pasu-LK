import 'package:material_ui/material_ui.dart';

import '../models/cattle_listing.dart';
import '../services/formatting_service.dart';
import '../theme/pasu_spacing.dart';
import '../widgets/pasu_badge.dart';
import '../widgets/pasu_card.dart';

/// Structured livestock profile & veterinary health details card.
class CattleHealthSpecsCard extends StatelessWidget {
  const CattleHealthSpecsCard({super.key, required this.listing});

  final CattleListing listing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final specs = <({String label, String value, IconData icon})>[
      (label: 'Breed', value: listing.breed, icon: Icons.pets_outlined),
      (label: 'Gender', value: listing.gender, icon: Icons.wc_rounded),
      (
        label: 'Estimated age',
        value: FormattingService.formatAge(
          ageMonths: listing.estimatedAgeMonths,
        ),
        icon: Icons.calendar_today_outlined,
      ),
      (
        label: 'Daily milk yield',
        value: listing.dailyYieldLiters > 0
            ? FormattingService.formatMilkYield(listing.dailyYieldLiters)
            : 'N/A',
        icon: Icons.water_drop_outlined,
      ),
      if (listing.morningYieldLiters > 0 || listing.eveningYieldLiters > 0)
        (
          label: 'AM / PM yield',
          value:
              '${listing.morningYieldLiters.toStringAsFixed(1)} L / ${listing.eveningYieldLiters.toStringAsFixed(1)} L',
          icon: Icons.schedule_rounded,
        ),
      (
        label: 'Health condition',
        value: listing.healthCondition,
        icon: Icons.favorite_border_rounded,
      ),
      (
        label: 'Vaccination',
        value: listing.vaccinationStatus,
        icon: Icons.vaccines_outlined,
      ),
      if (listing.pregnancyStatus != null &&
          listing.pregnancyStatus!.trim().isNotEmpty)
        (
          label: 'Pregnancy status',
          value: listing.pregnancyStatus!,
          icon: Icons.health_and_safety_outlined,
        ),
    ];

    final vetApproved =
        listing.veterinaryInspectionStatus.toLowerCase() == 'approved' ||
        listing.veterinaryInspectionStatus.toLowerCase() == 'completed';

    return PasuCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(PasuSpacing.radiusSm),
                ),
                child: Icon(
                  Icons.fact_check_outlined,
                  size: 18,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: PasuSpacing.sm),
              Expanded(
                child: Text(
                  'Livestock & Health Profile',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: PasuSpacing.xs),
              Flexible(
                flex: 0,
                child: PasuBadge(
                  label: 'Vet: ${listing.veterinaryInspectionStatus}',
                  tone: vetApproved
                      ? PasuBadgeTone.success
                      : PasuBadgeTone.accent,
                  icon: vetApproved
                      ? Icons.verified_outlined
                      : Icons.medical_information_outlined,
                  compact: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: PasuSpacing.sm + 2),
          const Divider(),
          const SizedBox(height: PasuSpacing.sm + 2),
          Column(
            children: [
              for (var i = 0; i < specs.length; i += 2) ...[
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _SpecTile(
                          icon: specs[i].icon,
                          label: specs[i].label,
                          value: specs[i].value,
                        ),
                      ),
                      const SizedBox(width: PasuSpacing.sm),
                      Expanded(
                        child: i + 1 < specs.length
                            ? _SpecTile(
                                icon: specs[i + 1].icon,
                                label: specs[i + 1].label,
                                value: specs[i + 1].value,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
                if (i + 2 < specs.length)
                  const SizedBox(height: PasuSpacing.sm),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _SpecTile extends StatelessWidget {
  const _SpecTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(PasuSpacing.sm),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: scheme.primaryContainer.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: scheme.primary),
          ),
          const SizedBox(width: PasuSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
