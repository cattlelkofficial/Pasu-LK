import 'package:material_ui/material_ui.dart';

import '../theme/pasu_colors.dart';
import '../theme/pasu_spacing.dart';
import '../theme/pasu_typography.dart';

/// Native Android Material 3 top app bar featuring the restrained Pasu brand mark.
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
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppBar(
      leading: leading,
      titleSpacing: leading == null ? PasuSpacing.md : 4,
      title: Row(
        children: [
          if (showBrandMark) ...[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: isDark ? PasuColors.darkPrimary : PasuColors.primary,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: PasuColors.accent.withValues(alpha: 0.45),
                ),
              ),
              child: Icon(
                Icons.eco_rounded,
                size: 18,
                color: isDark ? PasuColors.darkBackground : PasuColors.accent,
              ),
            ),
            const SizedBox(width: 10),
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
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontFamily: PasuTypography.displayFontFamily),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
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
              color:
                  Theme.of(context).dividerTheme.color ?? scheme.outlineVariant,
            ),
          ),
    );
  }
}
