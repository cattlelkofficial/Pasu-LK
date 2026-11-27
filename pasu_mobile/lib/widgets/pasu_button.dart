import 'package:material_ui/material_ui.dart';

import '../theme/pasu_colors.dart';

enum PasuButtonVariant { primary, secondary, tonal, outlined, accent }

/// Reusable Material 3 button supporting loading state and Pasu brand variants.
class PasuButton extends StatelessWidget {
  const PasuButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = PasuButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.fullWidth = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final PasuButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final effectiveOnPressed = isLoading ? null : onPressed;

    final spinnerColor = switch (variant) {
      PasuButtonVariant.primary => scheme.onPrimary,
      PasuButtonVariant.secondary => scheme.onSecondary,
      PasuButtonVariant.accent => PasuColors.textPrimary,
      PasuButtonVariant.tonal || PasuButtonVariant.outlined => scheme.primary,
    };

    final child = Row(
      mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: spinnerColor,
            ),
          ),
          const SizedBox(width: 10),
        ] else if (icon != null) ...[
          Icon(icon, size: 18),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );

    final button = switch (variant) {
      PasuButtonVariant.primary => FilledButton(
        onPressed: effectiveOnPressed,
        child: child,
      ),
      PasuButtonVariant.secondary => FilledButton(
        onPressed: effectiveOnPressed,
        style: FilledButton.styleFrom(
          backgroundColor: scheme.secondary,
          foregroundColor: scheme.onSecondary,
        ),
        child: child,
      ),
      PasuButtonVariant.tonal => FilledButton.tonal(
        onPressed: effectiveOnPressed,
        child: child,
      ),
      PasuButtonVariant.outlined => OutlinedButton(
        onPressed: effectiveOnPressed,
        child: child,
      ),
      PasuButtonVariant.accent => FilledButton(
        onPressed: effectiveOnPressed,
        style: FilledButton.styleFrom(
          backgroundColor: PasuColors.accent,
          foregroundColor: PasuColors.textPrimary,
        ),
        child: child,
      ),
    };

    if (fullWidth) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }
}
