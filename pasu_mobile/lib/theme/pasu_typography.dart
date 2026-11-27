import 'package:material_ui/material_ui.dart';

import 'pasu_colors.dart';

/// Typography scale pairing Poppins headings/metrics with Nunito body copy.
class PasuTypography {
  const PasuTypography._();

  static const String displayFontFamily = 'Poppins';
  static const String bodyFontFamily = 'Nunito';

  static TextTheme textTheme({required bool isDark}) {
    final primary = isDark ? PasuColors.darkInkPrimary : PasuColors.textPrimary;
    final muted = isDark ? PasuColors.darkInkMuted : PasuColors.textSecondary;

    return TextTheme(
      displaySmall: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.5,
        color: primary,
      ),
      headlineMedium: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 23,
        fontWeight: FontWeight.w700,
        height: 1.24,
        letterSpacing: -0.35,
        color: primary,
      ),
      headlineSmall: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 19,
        fontWeight: FontWeight.w600,
        height: 1.28,
        letterSpacing: -0.2,
        color: primary,
      ),
      titleLarge: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: primary,
      ),
      titleMedium: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: primary,
      ),
      titleSmall: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: primary,
      ),
      bodyLarge: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 15.5,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: primary,
      ),
      bodyMedium: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: primary,
      ),
      bodySmall: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: muted,
      ),
      labelLarge: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.2,
        letterSpacing: 0.1,
        color: primary,
      ),
      labelMedium: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: 0.2,
        color: muted,
      ),
      labelSmall: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: 0.35,
        color: muted,
      ),
    );
  }

  /// Tabular numeric emphasis style for LKR prices.
  static TextStyle priceStyle(
    BuildContext context, {
    Color? color,
    double? fontSize,
  }) {
    final base = Theme.of(context).textTheme.titleMedium;
    return (base ?? const TextStyle()).copyWith(
      fontFamily: displayFontFamily,
      fontSize: fontSize ?? base?.fontSize ?? 16,
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
      color: color ?? Theme.of(context).colorScheme.primary,
    );
  }

  /// Tabular numeric style for herd size, milk yield, and age metrics.
  static TextStyle metricStyle(
    BuildContext context, {
    Color? color,
    double? fontSize,
  }) {
    final base = Theme.of(context).textTheme.titleSmall;
    return (base ?? const TextStyle()).copyWith(
      fontFamily: displayFontFamily,
      fontSize: fontSize ?? 14,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
      color: color ?? Theme.of(context).colorScheme.onSurface,
    );
  }
}
