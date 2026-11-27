import 'package:material_ui/material_ui.dart';

import '../theme/pasu_colors.dart';
import '../theme/pasu_spacing.dart';

/// Restrained bordered surface card with optional brass top accent bar.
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
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool showAccentBar;
  final bool showLimeAccent;
  final Color? backgroundColor;
  final double borderRadius;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final resolvedBorderColor =
        borderColor ?? Theme.of(context).dividerTheme.color ?? scheme.outline;
    final hasAccentBar = showAccentBar || showLimeAccent;

    Widget content = Padding(padding: padding, child: child);
    if (hasAccentBar) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(height: 3, color: PasuColors.accent),
          content,
        ],
      );
    }

    return Material(
      color: backgroundColor ?? scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        side: BorderSide(color: resolvedBorderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap != null ? InkWell(onTap: onTap, child: content) : content,
    );
  }
}
