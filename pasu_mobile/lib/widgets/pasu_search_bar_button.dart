import 'package:material_ui/material_ui.dart';

import '../theme/pasu_spacing.dart';

/// MarketKy-inspired interactive search bar button tailored for livestock search
/// and quick filter sheet entry.
class PasuSearchBarButton extends StatelessWidget {
  const PasuSearchBarButton({
    super.key,
    this.hintText = 'Search breed, district, or listing...',
    required this.onTap,
    this.onFilterTap,
    this.onDarkBackground = false,
  });

  final String hintText;
  final VoidCallback onTap;
  final VoidCallback? onFilterTap;
  final bool onDarkBackground;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = onDarkBackground
        ? Colors.white.withValues(alpha: 0.14)
        : scheme.surface;
    final foreground = onDarkBackground
        ? Colors.white.withValues(alpha: 0.88)
        : scheme.onSurfaceVariant;
    final borderColor = onDarkBackground
        ? Colors.white.withValues(alpha: 0.22)
        : scheme.outline;

    return Row(
      children: [
        Expanded(
          child: Material(
            color: background,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
              side: BorderSide(color: borderColor),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                height: 46,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: PasuSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.search_rounded, size: 20, color: foreground),
                      const SizedBox(width: PasuSpacing.xs),
                      Expanded(
                        child: Text(
                          hintText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: foreground),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (onFilterTap != null) ...[
          const SizedBox(width: PasuSpacing.xs),
          Material(
            color: background,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
              side: BorderSide(color: borderColor),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onFilterTap,
              child: SizedBox(
                width: 46,
                height: 46,
                child: Tooltip(
                  message: 'Filters',
                  child: Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: onDarkBackground ? Colors.white : scheme.primary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
