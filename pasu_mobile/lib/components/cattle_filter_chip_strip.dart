import 'package:material_ui/material_ui.dart';

import '../theme/pasu_colors.dart';
import '../theme/pasu_spacing.dart';

/// Category/breed chip item modeled on MarketKy's compact horizontal strip.
class CattleCategoryChipData {
  const CattleCategoryChipData({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

/// Horizontal selectable livestock breed/category strip supporting both dark
/// forest hero containers and light marketplace surfaces.
class CattleBreedChipStrip extends StatelessWidget {
  const CattleBreedChipStrip({
    super.key,
    required this.items,
    required this.selectedLabel,
    required this.onSelected,
    this.onDarkBackground = false,
  });

  final List<CattleCategoryChipData> items;
  final String? selectedLabel;
  final ValueChanged<String> onSelected;
  final bool onDarkBackground;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: PasuSpacing.md),
        itemCount: items.length,
        separatorBuilder: (context, index) =>
            const SizedBox(width: PasuSpacing.xs),
        itemBuilder: (context, index) {
          final item = items[index];
          final selected = item.label == selectedLabel;

          final Color bg;
          final Color fg;
          final Color border;

          if (onDarkBackground) {
            bg = selected
                ? PasuColors.accent
                : Colors.white.withValues(alpha: 0.12);
            fg = selected ? PasuColors.textPrimary : Colors.white;
            border = selected
                ? PasuColors.accent
                : Colors.white.withValues(alpha: 0.22);
          } else {
            bg = selected ? scheme.primary : scheme.surface;
            fg = selected ? scheme.onPrimary : scheme.onSurface;
            border = selected ? scheme.primary : scheme.outline;
          }

          return Material(
            color: bg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
              side: BorderSide(color: border),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onSelected(item.label),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PasuSpacing.sm,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(item.icon, size: 16, color: fg),
                    const SizedBox(width: 6),
                    Text(
                      item.label,
                      style: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(color: fg, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
