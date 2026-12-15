import 'package:material_ui/material_ui.dart';

import '../theme/pasu_colors.dart';
import '../theme/pasu_spacing.dart';
import 'pasu_motion.dart';

enum PasuButtonVariant { primary, secondary, tonal, outlined, accent }

/// Reusable Material 3 button supporting tactile press animation, loading state,
/// and Pasu brand variants.
class PasuButton extends StatelessWidget {
  const PasuButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = PasuButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.fullWidth = false,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final PasuButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool fullWidth;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isEnabled = !isLoading && onPressed != null;
    final effectiveOnPressed = isLoading ? null : onPressed;

    final spinnerColor = switch (variant) {
      PasuButtonVariant.primary => scheme.onPrimary,
      PasuButtonVariant.secondary => scheme.onSecondary,
      PasuButtonVariant.accent => PasuColors.textPrimary,
      PasuButtonVariant.tonal || PasuButtonVariant.outlined => scheme.primary,
    };

    final Widget leadingIcon = AnimatedSwitcher(
      duration: PasuMotion.fast,
      switchInCurve: PasuMotion.standardCurve,
      switchOutCurve: Curves.easeIn,
      child: isLoading
          ? SizedBox(
              key: const ValueKey('spinner'),
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: spinnerColor,
              ),
            )
          : icon != null
          ? Icon(icon, key: ValueKey(icon), size: 18)
          : const SizedBox.shrink(key: ValueKey('empty')),
    );

    final horizontalPad = compact ? 12.0 : PasuSpacing.md;
    final buttonPadding = EdgeInsets.symmetric(
      horizontal: horizontalPad,
      vertical: PasuSpacing.sm,
    );

    final child = Row(
      mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading || icon != null) ...[
          leadingIcon,
          SizedBox(width: compact ? 6 : 9),
        ],
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );

    final button = switch (variant) {
      PasuButtonVariant.primary => FilledButton(
        onPressed: effectiveOnPressed,
        style: FilledButton.styleFrom(padding: buttonPadding),
        child: child,
      ),
      PasuButtonVariant.secondary => FilledButton(
        onPressed: effectiveOnPressed,
        style: FilledButton.styleFrom(
          backgroundColor: scheme.secondary,
          foregroundColor: scheme.onSecondary,
          padding: buttonPadding,
        ),
        child: child,
      ),
      PasuButtonVariant.tonal => FilledButton.tonal(
        onPressed: effectiveOnPressed,
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primaryContainer,
          foregroundColor: scheme.primary,
          padding: buttonPadding,
        ),
        child: child,
      ),
      PasuButtonVariant.outlined => OutlinedButton(
        onPressed: effectiveOnPressed,
        style: OutlinedButton.styleFrom(padding: buttonPadding),
        child: child,
      ),
      PasuButtonVariant.accent => FilledButton(
        onPressed: effectiveOnPressed,
        style: FilledButton.styleFrom(
          backgroundColor: PasuColors.accent,
          foregroundColor: PasuColors.textPrimary,
          padding: buttonPadding,
        ),
        child: child,
      ),
    };

    final wrapped = PasuPressable(
      enabled: isEnabled,
      pressedScale: 0.97,
      child: Container(
        decoration: isEnabled && variant == PasuButtonVariant.primary
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
                boxShadow: PasuShadows.soft,
              )
            : null,
        child: button,
      ),
    );

    if (fullWidth) {
      return SizedBox(width: double.infinity, child: wrapped);
    }
    return wrapped;
  }
}
