import 'package:material_ui/material_ui.dart';

import '../theme/pasu_colors.dart';
import '../theme/pasu_spacing.dart';

/// Surface card with Pasu's bordered Material 3 styling and optional lime accent.
class PasuCard extends StatelessWidget {
  const PasuCard({
    super.key,
    required this.child,
    this.padding = PasuSpacing.cardPadding,
    this.onTap,
    this.showLimeAccent = false,
    this.backgroundColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool showLimeAccent;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final borderColor = Theme.of(context).dividerTheme.color ?? scheme.outline;

    Widget content = Padding(padding: padding, child: child);
    if (showLimeAccent) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(height: 3, color: PasuColors.meadowLime),
          content,
        ],
      );
    }

    return Material(
      color: backgroundColor ?? scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(PasuSpacing.radiusLg),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap != null
          ? InkWell(onTap: onTap, child: content)
          : content,
    );
  }
}
