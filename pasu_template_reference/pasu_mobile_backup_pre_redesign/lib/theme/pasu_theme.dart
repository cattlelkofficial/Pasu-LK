import 'package:material_ui/material_ui.dart';

import 'pasu_colors.dart';
import 'pasu_spacing.dart';
import 'pasu_typography.dart';

/// Material 3 light and dark themes tailored to Pasu's brand identity and
/// native Android interaction patterns.
class PasuTheme {
  const PasuTheme._();

  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: PasuColors.forestGreen,
      onPrimary: Colors.white,
      primaryContainer: PasuColors.limeTint,
      onPrimaryContainer: PasuColors.forestGreen,
      secondary: PasuColors.meadowLime,
      onSecondary: PasuColors.inkPrimary,
      secondaryContainer: PasuColors.secondarySurface,
      onSecondaryContainer: PasuColors.inkPrimary,
      tertiary: PasuColors.terracotta,
      onTertiary: Colors.white,
      tertiaryContainer: Color(0xFFF8ECE6),
      onTertiaryContainer: Color(0xFF7B331D),
      error: PasuColors.errorLight,
      onError: Colors.white,
      errorContainer: PasuColors.errorBg,
      onErrorContainer: PasuColors.errorLight,
      surface: PasuColors.whiteCard,
      onSurface: PasuColors.inkPrimary,
      surfaceContainerLowest: PasuColors.whiteCard,
      surfaceContainerLow: PasuColors.creamBackground,
      surfaceContainer: PasuColors.softMutedSurface,
      surfaceContainerHigh: PasuColors.secondarySurface,
      surfaceContainerHighest: Color(0xFFE5E1D4),
      onSurfaceVariant: PasuColors.inkMuted,
      outline: PasuColors.borderLight,
      outlineVariant: Color(0xFFE7E4DA),
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: PasuColors.inkPrimary,
      onInverseSurface: PasuColors.creamBackground,
      inversePrimary: PasuColors.meadowLime,
    );

    return _buildTheme(
      scheme: scheme,
      scaffoldBackground: PasuColors.creamBackground,
      isDark: false,
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: PasuColors.meadowLime,
      onPrimary: PasuColors.inkPrimary,
      primaryContainer: PasuColors.forestGreenMid,
      onPrimaryContainer: PasuColors.limeTint,
      secondary: PasuColors.forestGreenMid,
      onSecondary: Colors.white,
      secondaryContainer: PasuColors.darkSurfaceVariant,
      onSecondaryContainer: PasuColors.darkInkPrimary,
      tertiary: PasuColors.terracotta,
      onTertiary: Colors.white,
      tertiaryContainer: Color(0xFF4C2B20),
      onTertiaryContainer: Color(0xFFF6D6C9),
      error: PasuColors.errorDark,
      onError: Colors.white,
      errorContainer: Color(0xFF4B251B),
      onErrorContainer: Color(0xFFF5D0C5),
      surface: PasuColors.darkCard,
      onSurface: PasuColors.darkInkPrimary,
      surfaceContainerLowest: PasuColors.darkBackground,
      surfaceContainerLow: PasuColors.darkCard,
      surfaceContainer: PasuColors.darkSurfaceVariant,
      surfaceContainerHigh: PasuColors.darkAccentSurface,
      surfaceContainerHighest: Color(0xFF33473C),
      onSurfaceVariant: PasuColors.darkInkMuted,
      outline: Color(0x33FFFFFF),
      outlineVariant: PasuColors.darkBorder,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: PasuColors.creamBackground,
      onInverseSurface: PasuColors.inkPrimary,
      inversePrimary: PasuColors.forestGreen,
    );

    return _buildTheme(
      scheme: scheme,
      scaffoldBackground: PasuColors.darkBackground,
      isDark: true,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme scheme,
    required Color scaffoldBackground,
    required bool isDark,
  }) {
    final textTheme = PasuTypography.textTheme(isDark: isDark);
    final outlineColor = isDark ? PasuColors.darkBorder : PasuColors.borderLight;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBackground,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        backgroundColor: scaffoldBackground,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PasuSpacing.radiusLg),
          side: BorderSide(color: outlineColor),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PasuSpacing.radiusXl),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: isDark
            ? PasuColors.forestGreenMid
            : PasuColors.limeTint,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? (isDark ? PasuColors.meadowLime : PasuColors.forestGreen)
                : scheme.onSurfaceVariant,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: PasuSpacing.lg,
            vertical: PasuSpacing.sm,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: PasuSpacing.lg,
            vertical: PasuSpacing.sm,
          ),
          side: BorderSide(color: outlineColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: PasuSpacing.md,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
          borderSide: BorderSide(color: outlineColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
          borderSide: BorderSide(color: outlineColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
          borderSide: BorderSide(color: scheme.error),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainer,
        selectedColor: scheme.primaryContainer,
        side: BorderSide(color: outlineColor),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PasuSpacing.radiusPill),
        ),
        labelStyle: textTheme.labelMedium,
      ),
      dividerTheme: DividerThemeData(
        color: outlineColor,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark
            ? PasuColors.darkAccentSurface
            : PasuColors.inkPrimary,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: isDark ? PasuColors.darkInkPrimary : Colors.white,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
        ),
      ),
    );
  }
}
