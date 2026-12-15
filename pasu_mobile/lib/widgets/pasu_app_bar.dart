import 'package:material_ui/material_ui.dart';

import '../theme/pasu_colors.dart';
import '../theme/pasu_spacing.dart';
import '../theme/pasu_typography.dart';

/// Crisp Material 3 top app bar with Pasu's brand mark and refined typography.
class PasuAppBar extends StatelessWidget implements PreferredSizeWidget {
  const PasuAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.showBrandMark = true,
    this.actions,
    this.leading,
    this.bottom,
  });

  final String title;
  final String? subtitle;
  final bool showBrandMark;
  final List<Widget>? actions;
  final Widget? leading;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize => Size.fromHeight(
    (kToolbarHeight + 4) + (bottom?.preferredSize.height ?? 1),
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasBackButton =
        leading != null || (ModalRoute.of(context)?.canPop ?? false);

    return AppBar(
      toolbarHeight: kToolbarHeight + 4,
      leading: leading,
      titleSpacing: hasBackButton ? 4 : PasuSpacing.md,
      title: Row(
        children: [
          if (showBrandMark) ...[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? const [PasuColors.darkPrimary, PasuColors.secondary]
                      : const [PasuColors.primary, PasuColors.secondary],
                ),
                borderRadius: BorderRadius.circular(11),
                boxShadow: PasuShadows.soft,
              ),
              child: Icon(
                Icons.eco_rounded,
                size: 19,
                color: isDark ? PasuColors.darkBackground : PasuColors.surface,
              ),
            ),
            const SizedBox(width: 11),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontFamily: PasuTypography.displayFontFamily,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.25,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: actions,
      bottom:
          bottom ??
          PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Divider(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
    );
  }
}
