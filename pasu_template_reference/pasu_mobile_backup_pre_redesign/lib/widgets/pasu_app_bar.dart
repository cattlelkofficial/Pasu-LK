import 'package:material_ui/material_ui.dart';

import '../theme/pasu_colors.dart';
import '../theme/pasu_spacing.dart';

/// Native Android Material 3 top app bar featuring the Pasu brand mark.
class PasuAppBar extends StatelessWidget implements PreferredSizeWidget {
  const PasuAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.showBrandMark = true,
    this.actions,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final bool showBrandMark;
  final List<Widget>? actions;
  final Widget? leading;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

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
                color: isDark
                    ? PasuColors.meadowLime
                    : PasuColors.forestGreen,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.eco_rounded,
                size: 19,
                color: isDark ? PasuColors.inkPrimary : Colors.white,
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
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: actions,
    );
  }
}
