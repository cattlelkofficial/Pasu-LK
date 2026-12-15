import 'package:material_ui/material_ui.dart';

import '../theme/pasu_spacing.dart';
import 'pasu_motion.dart';

/// Refined elevated surface card with crisp hairline border and subtle press feedback.
class PasuCard extends StatelessWidget {
  const PasuCard({
    super.key,
    required this.child,
    this.padding = PasuSpacing.cardPadding,
    this.onTap,
    this.showAccentBar = false,
    this.showLimeAccent = false,
    this.backgroundColor,
    this.borderRadius = PasuSpacing.radiusLg,
    this.borderColor,
    this.elevated = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool showAccentBar;
  final bool showLimeAccent;
  final Color? backgroundColor;
  final double borderRadius;
  final Color? borderColor;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final resolvedBorderColor =
        borderColor ??
        Theme.of(context).dividerTheme.color ??
        scheme.outlineVariant;

    final Widget content = Padding(padding: padding, child: child);

    final Widget card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: elevated ? PasuShadows.card : null,
      ),
      child: Material(
        color: backgroundColor ?? scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          side: BorderSide(color: resolvedBorderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                splashColor: scheme.primary.withValues(alpha: 0.06),
                highlightColor: scheme.primary.withValues(alpha: 0.03),
                child: content,
              )
            : content,
      ),
    );

    if (onTap != null) {
      return PasuPressable(pressedScale: 0.985, child: card);
    }
    return card;
  }
}
