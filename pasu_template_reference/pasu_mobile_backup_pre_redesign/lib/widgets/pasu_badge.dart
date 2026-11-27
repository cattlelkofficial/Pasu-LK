import 'package:material_ui/material_ui.dart';

import '../theme/pasu_colors.dart';
import '../theme/pasu_spacing.dart';

enum PasuBadgeTone { success, warning, error, primary, neutral }

/// Semantic status pill aligned with Pasu's marketplace badge palette.
class PasuBadge extends StatelessWidget {
  const PasuBadge({
    super.key,
    required this.label,
    this.tone = PasuBadgeTone.neutral,
    this.icon,
  });

  final String label;
  final PasuBadgeTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = _resolveColors(context, isDark);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(PasuSpacing.radiusPill),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: colors.foreground),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colors.foreground,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }

  ({Color background, Color foreground, Color border}) _resolveColors(
    BuildContext context,
    bool isDark,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return switch (tone) {
      PasuBadgeTone.success => (
        background: isDark ? const Color(0xFF213A2A) : PasuColors.successBg,
        foreground: isDark ? PasuColors.meadowLime : PasuColors.successText,
        border: isDark ? const Color(0xFF355C43) : PasuColors.successBorder,
      ),
      PasuBadgeTone.warning => (
        background: isDark ? const Color(0xFF3E301B) : PasuColors.warningBg,
        foreground: isDark ? const Color(0xFFF3C677) : PasuColors.warningText,
        border: isDark ? const Color(0xFF5C4727) : PasuColors.warningBorder,
      ),
      PasuBadgeTone.error => (
        background: isDark ? const Color(0xFF47251C) : PasuColors.errorBg,
        foreground: isDark ? PasuColors.errorDark : PasuColors.errorLight,
        border: isDark ? const Color(0xFF6B3629) : PasuColors.errorBorder,
      ),
      PasuBadgeTone.primary => (
        background: scheme.primary,
        foreground: scheme.onPrimary,
        border: scheme.primary,
      ),
      PasuBadgeTone.neutral => (
        background: scheme.surfaceContainer,
        foreground: scheme.onSurfaceVariant,
        border: scheme.outlineVariant,
      ),
    };
  }
}
