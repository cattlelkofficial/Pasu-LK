import 'package:material_ui/material_ui.dart';

import '../theme/pasu_colors.dart';
import '../theme/pasu_spacing.dart';

enum PasuBadgeTone { success, warning, error, primary, accent, neutral }

/// Semantic status pill aligned with Pasu's agricultural marketplace palette.
class PasuBadge extends StatelessWidget {
  const PasuBadge({
    super.key,
    required this.label,
    this.tone = PasuBadgeTone.neutral,
    this.icon,
    this.compact = false,
  });

  final String label;
  final PasuBadgeTone tone;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = _resolveColors(context, isDark);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 11,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(PasuSpacing.radiusPill),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 12.5 : 14, color: colors.foreground),
            SizedBox(width: compact ? 4 : 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: compact ? 10.5 : 11,
                color: colors.foreground,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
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
        background: isDark ? const Color(0xFF1F382B) : PasuColors.successBg,
        foreground: isDark ? PasuColors.darkPrimary : PasuColors.successText,
        border: isDark ? const Color(0xFF335945) : PasuColors.successBorder,
      ),
      PasuBadgeTone.warning => (
        background: isDark ? const Color(0xFF3C2F1C) : PasuColors.warningBg,
        foreground: isDark ? PasuColors.darkAccent : PasuColors.warningText,
        border: isDark ? const Color(0xFF5D482B) : PasuColors.warningBorder,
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
      PasuBadgeTone.accent => (
        background: isDark ? const Color(0xFF382D1B) : PasuColors.accentSoft,
        foreground: isDark ? PasuColors.darkAccent : const Color(0xFF6B4B19),
        border: isDark ? PasuColors.darkBorder : PasuColors.borderLight,
      ),
      PasuBadgeTone.neutral => (
        background: scheme.surfaceContainerLow,
        foreground: scheme.onSurfaceVariant,
        border: scheme.outlineVariant,
      ),
    };
  }
}
