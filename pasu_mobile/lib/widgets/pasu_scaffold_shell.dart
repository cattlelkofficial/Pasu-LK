import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../routing/app_routes.dart';
import '../theme/pasu_colors.dart';
import '../theme/pasu_spacing.dart';
import '../theme/pasu_typography.dart';
import 'pasu_motion.dart';

/// Consistent 5-slot bottom navigation dock:
/// Home, Explore, elevated center List Cattle (+), Messages, Profile.
class PasuScaffoldShell extends StatelessWidget {
  const PasuScaffoldShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _selectBranch(int branchIndex) {
    navigationShell.goBranch(
      branchIndex,
      initialLocation: branchIndex == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dividerColor =
        Theme.of(context).dividerTheme.color ?? scheme.outlineVariant;
    final currentBranch = navigationShell.currentIndex;

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: SafeArea(
          key: const ValueKey('pasuBottomNavBar'),
          top: false,
          child: SizedBox(
            height: 84,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 70,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      boxShadow: PasuShadows.dock,
                      border: Border(top: BorderSide(color: dividerColor)),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: PasuSpacing.xs,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _NavTabItem(
                            label: 'Home',
                            icon: Icons.home_outlined,
                            selectedIcon: Icons.home_rounded,
                            selected: currentBranch == 0,
                            onTap: () => _selectBranch(0),
                          ),
                        ),
                        Expanded(
                          child: _NavTabItem(
                            label: 'Explore',
                            icon: Icons.explore_outlined,
                            selectedIcon: Icons.explore_rounded,
                            selected: currentBranch == 1,
                            onTap: () => _selectBranch(1),
                          ),
                        ),
                        Expanded(
                          child: _CenterListCattleButton(
                            onTap: () =>
                                GoRouter.maybeOf(context)
                                    ?.push(AppRoutes.createListing),
                          ),
                        ),
                        Expanded(
                          child: _NavTabItem(
                            label: 'Messages',
                            icon: Icons.chat_bubble_outline_rounded,
                            selectedIcon: Icons.chat_bubble_rounded,
                            selected: currentBranch == 2,
                            onTap: () => _selectBranch(2),
                          ),
                        ),
                        Expanded(
                          child: _NavTabItem(
                            label: 'Profile',
                            icon: Icons.person_outline_rounded,
                            selectedIcon: Icons.person_rounded,
                            selected: currentBranch == 3,
                            onTap: () => _selectBranch(3),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? scheme.primary : scheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
        child: Padding(
          padding: const EdgeInsets.only(top: 22, bottom: 8),
          child: Column(
            mainAxisSize: MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              AnimatedContainer(
                duration: PasuMotion.fast,
                curve: PasuMotion.standardCurve,
                width: selected ? 48 : 36,
                height: 30,
                decoration: BoxDecoration(
                  color: selected ? PasuColors.primarySoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(PasuSpacing.radiusPill),
                ),
                child: Icon(
                  selected ? selectedIcon : icon,
                  size: selected ? 22 : 21,
                  color: fg,
                ),
              ),
              const SizedBox(height: 5),
              SizedBox(
                height: 16,
                child: Center(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    strutStyle: const StrutStyle(
                      fontFamily: PasuTypography.displayFontFamily,
                      fontSize: 11,
                      height: 1.2,
                      forceStrutHeight: true,
                    ),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontFamily: PasuTypography.displayFontFamily,
                      fontSize: 11,
                      height: 1.2,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      letterSpacing: 0.1,
                      color: fg,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CenterListCattleButton extends StatelessWidget {
  const _CenterListCattleButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: 'List Cattle',
      child: PasuPressable(
        pressedScale: 0.93,
        child: Tooltip(
          message: 'List Cattle',
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(PasuSpacing.radiusLg),
            child: Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: Column(
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [PasuColors.primary, PasuColors.secondary],
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(color: scheme.surface, width: 2.5),
                      boxShadow: PasuShadows.card,
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      size: 26,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 16,
                    child: Center(
                      child: Text(
                        'List Cattle',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        strutStyle: const StrutStyle(
                          fontFamily: PasuTypography.displayFontFamily,
                          fontSize: 11,
                          height: 1.2,
                          forceStrutHeight: true,
                        ),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontFamily: PasuTypography.displayFontFamily,
                          fontSize: 11,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.05,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
