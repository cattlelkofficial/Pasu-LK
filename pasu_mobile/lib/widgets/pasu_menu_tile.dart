import 'package:material_ui/material_ui.dart';

import '../theme/pasu_spacing.dart';
import 'pasu_badge.dart';

/// Clean navigation & settings row inside grouped surface cards.
class PasuMenuTile extends StatelessWidget {
  const PasuMenuTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.badgeLabel,
    this.badgeTone = PasuBadgeTone.accent,
    this.onTap,
    this.showDivider = true,
    this.isDestructive = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? badgeLabel;
  final PasuBadgeTone badgeTone;
  final VoidCallback? onTap;
  final bool showDivider;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final iconBg = isDestructive
        ? scheme.errorContainer
        : scheme.primaryContainer;
    final iconFg = isDestructive ? scheme.error : scheme.onPrimaryContainer;
    final titleColor = isDestructive ? scheme.error : scheme.onSurface;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: PasuSpacing.md,
              vertical: PasuSpacing.sm + 2,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
                  ),
                  child: Icon(icon, size: 20, color: iconFg),
                ),
                const SizedBox(width: PasuSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(color: titleColor),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                ),
                if (badgeLabel != null && badgeLabel!.isNotEmpty) ...[
                  const SizedBox(width: PasuSpacing.xs),
                  Flexible(
                    flex: 0,
                    child: PasuBadge(
                      label: badgeLabel!,
                      tone: badgeTone,
                      compact: true,
                    ),
                  ),
                ],
                if (onTap != null) ...[
                  const SizedBox(width: PasuSpacing.xs),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (showDivider) Divider(indent: 70, color: scheme.outlineVariant),
      ],
    );
  }
}
