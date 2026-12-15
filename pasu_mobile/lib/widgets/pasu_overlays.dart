import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/pasu_colors.dart';
import '../theme/pasu_spacing.dart';
import 'pasu_motion.dart';

/// Builds a smooth slide-and-fade route transition page for GoRouter push screens.
CustomTransitionPage<T> buildPasuTransitionPage<T>({
  required LocalKey key,
  required Widget child,
  bool fromBottom = false,
}) {
  return CustomTransitionPage<T>(
    key: key,
    child: child,
    transitionDuration: PasuMotion.normal,
    reverseTransitionDuration: const Duration(milliseconds: 200),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final disableAnimations =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (disableAnimations) return child;

      final curved = CurvedAnimation(
        parent: animation,
        curve: PasuMotion.emphasizedCurve,
        reverseCurve: Curves.easeInCubic,
      );
      final beginOffset = fromBottom
          ? const Offset(0, 0.05)
          : const Offset(0.04, 0);

      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: beginOffset,
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Consistent animated modal bottom sheet styling across the marketplace.
Future<T?> showPasuBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool useSafeArea = true,
  bool showDragHandle = true,
}) {
  final scheme = Theme.of(context).colorScheme;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: useSafeArea,
    showDragHandle: showDragHandle,
    backgroundColor: scheme.surface,
    barrierColor: PasuColors.primary.withValues(alpha: 0.36),
    sheetAnimationStyle: AnimationStyle(
      duration: const Duration(milliseconds: 280),
      reverseDuration: const Duration(milliseconds: 200),
    ),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(PasuSpacing.radiusXl + 4),
      ),
    ),
    builder: builder,
  );
}

/// Smooth scale-and-fade dialog transition wrapper matching Pasu motion tokens.
Future<T?> showPasuDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: PasuColors.primary.withValues(alpha: 0.36),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dialogContext, _, _) => builder(dialogContext),
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final disableAnimations =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (disableAnimations) return child;

      final curved = CurvedAnimation(
        parent: animation,
        curve: PasuMotion.standardCurve,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}
