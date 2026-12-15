import 'package:material_ui/material_ui.dart';

import '../theme/pasu_colors.dart';
import '../theme/pasu_spacing.dart';
import '../widgets/pasu_motion.dart';

/// Category/breed chip item for horizontal livestock browsing.
class CattleCategoryChipData {
  const CattleCategoryChipData({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

/// Horizontal selectable livestock breed/category strip with animated pill transitions.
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

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: PasuSpacing.md),
      child: Row(
        children: [
          for (var index = 0; index < items.length; index++) ...[
            Builder(
              builder: (context) {
                final item = items[index];
                final selected = item.label == selectedLabel;

                final Color bg;
                final Color fg;
                final Color border;

                if (onDarkBackground) {
                  bg = selected
                      ? PasuColors.secondary
                      : Colors.white.withValues(alpha: 0.12);
                  fg = Colors.white;
                  border = selected
                      ? PasuColors.secondary
                      : Colors.white.withValues(alpha: 0.22);
                } else {
                  bg = selected ? scheme.primary : scheme.surface;
                  fg = selected ? scheme.onPrimary : scheme.onSurface;
                  border = selected ? scheme.primary : scheme.outlineVariant;
                }

                return PasuPressable(
                  pressedScale: 0.96,
                  child: AnimatedContainer(
                    duration: PasuMotion.fast,
                    curve: PasuMotion.standardCurve,
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(
                        PasuSpacing.radiusPill,
                      ),
                      border: Border.all(color: border),
                      boxShadow: selected && !onDarkBackground
                          ? PasuShadows.soft
                          : null,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(
                          PasuSpacing.radiusPill,
                        ),
                        onTap: () => onSelected(item.label),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: PasuSpacing.sm + 2,
                            vertical: 9,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                item.icon,
                                size: 16,
                                color: selected
                                    ? fg
                                    : (onDarkBackground ? fg : scheme.primary),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                item.label,
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: fg,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            if (index != items.length - 1)
              const SizedBox(width: PasuSpacing.xs),
          ],
        ],
      ),
    );
  }
}
