import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../routing/app_routes.dart';
import '../theme/pasu_spacing.dart';
import '../widgets/pasu_app_bar.dart';
import '../widgets/pasu_badge.dart';
import '../widgets/pasu_button.dart';
import '../widgets/pasu_card.dart';
import '../widgets/pasu_state_views.dart';

/// Clean foundation placeholder screen for routes implemented in Phases 3–6.
class PlaceholderDestinationScreen extends StatelessWidget {
  const PlaceholderDestinationScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.phaseLabel,
    required this.icon,
    required this.plannedCapabilities,
    this.showBrandMark = true,
    this.primaryActionLabel,
    this.primaryActionRoute,
    this.secondaryActionLabel,
    this.secondaryActionRoute,
  });

  final String title;
  final String subtitle;
  final String phaseLabel;
  final IconData icon;
  final List<String> plannedCapabilities;
  final bool showBrandMark;
  final String? primaryActionLabel;
  final String? primaryActionRoute;
  final String? secondaryActionLabel;
  final String? secondaryActionRoute;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: PasuAppBar(
        title: title,
        subtitle: subtitle,
        showBrandMark: showBrandMark,
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.push(AppRoutes.notifications),
          ),
        ],
      ),
      body: ListView(
        padding: PasuSpacing.screenPadding,
        children: [
          PasuEmptyView(
            icon: icon,
            title: '$title — $phaseLabel',
            description:
                'Navigation, theme tokens, and backend service contracts are ready. '
                'This screen will be connected to live Supabase flows in $phaseLabel.',
            actionLabel: primaryActionLabel,
            onAction: primaryActionRoute != null
                ? () => context.push(primaryActionRoute!)
                : null,
          ),
          const SizedBox(height: PasuSpacing.md),
          PasuCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Planned capabilities',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const Spacer(),
                    PasuBadge(
                      label: phaseLabel,
                      tone: PasuBadgeTone.success,
                    ),
                  ],
                ),
                const SizedBox(height: PasuSpacing.sm),
                for (final item in plannedCapabilities) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: PasuSpacing.xs),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: 18,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: PasuSpacing.xs),
                        Expanded(
                          child: Text(
                            item,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (secondaryActionLabel != null &&
                    secondaryActionRoute != null) ...[
                  const SizedBox(height: PasuSpacing.sm),
                  PasuButton(
                    label: secondaryActionLabel!,
                    variant: PasuButtonVariant.outlined,
                    fullWidth: true,
                    onPressed: () => context.push(secondaryActionRoute!),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
