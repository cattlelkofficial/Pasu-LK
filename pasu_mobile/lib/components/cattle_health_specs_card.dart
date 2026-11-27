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
      showAccentBar: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Livestock & Health Profile',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              PasuBadge(
                label: 'Vet: ${listing.veterinaryInspectionStatus}',
                tone: vetApproved
                    ? PasuBadgeTone.success
                    : PasuBadgeTone.accent,
                icon: vetApproved
                    ? Icons.verified_outlined
                    : Icons.medical_information_outlined,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: PasuSpacing.sm),
          const Divider(),
          const SizedBox(height: PasuSpacing.sm),
          LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = (constraints.maxWidth - PasuSpacing.sm) / 2;
              return Wrap(
                spacing: PasuSpacing.sm,
                runSpacing: PasuSpacing.sm,
                children: [
                  for (final spec in specs)
                    SizedBox(
                      width: tileWidth,
                      child: _SpecTile(
                        icon: spec.icon,
                        label: spec.label,
                        value: spec.value,
                      ),
                    ),
                ],
              );
            },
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
          Icon(icon, size: 17, color: scheme.primary),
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
