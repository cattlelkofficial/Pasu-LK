import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'pasu_colors.dart';
import 'pasu_spacing.dart';
import 'pasu_typography.dart';

/// Material 3 light and dark themes built around Pasu's agricultural palette.
class PasuTheme {
  const PasuTheme._();

  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: PasuColors.primary,
      onPrimary: Colors.white,
      primaryContainer: PasuColors.primarySoft,
      onPrimaryContainer: PasuColors.primary,
      secondary: PasuColors.secondary,
      onSecondary: Colors.white,
      secondaryContainer: PasuColors.secondarySoft,
      onSecondaryContainer: PasuColors.primary,
      tertiary: PasuColors.accent,
      onTertiary: PasuColors.textPrimary,
      tertiaryContainer: PasuColors.accentSoft,
      onTertiaryContainer: Color(0xFF6B4B19),
      error: PasuColors.errorLight,
      onError: Colors.white,
      errorContainer: PasuColors.errorBg,
      onErrorContainer: PasuColors.errorLight,
      surface: PasuColors.surface,
      onSurface: PasuColors.textPrimary,
      surfaceContainerLowest: PasuColors.surface,
      surfaceContainerLow: PasuColors.background,
      surfaceContainer: PasuColors.surfaceMuted,
      surfaceContainerHigh: PasuColors.surfaceHigh,
      surfaceContainerHighest: Color(0xFFDCE0D6),
      onSurfaceVariant: PasuColors.textSecondary,
      outline: PasuColors.borderLight,
      outlineVariant: PasuColors.borderSubtle,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: PasuColors.textPrimary,
      onInverseSurface: PasuColors.background,
      inversePrimary: PasuColors.accent,
    );

    return _buildTheme(
      scheme: scheme,
      scaffoldBackground: PasuColors.background,
      isDark: false,
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: PasuColors.darkPrimary,
      onPrimary: PasuColors.darkBackground,
      primaryContainer: PasuColors.secondary,
      onPrimaryContainer: PasuColors.darkInkPrimary,
      secondary: PasuColors.primarySoft,
      onSecondary: PasuColors.primary,
      secondaryContainer: PasuColors.darkSurfaceVariant,
      onSecondaryContainer: PasuColors.darkInkPrimary,
      tertiary: PasuColors.darkAccent,
      onTertiary: PasuColors.darkBackground,
      tertiaryContainer: Color(0xFF42331C),
      onTertiaryContainer: Color(0xFFF3DFBA),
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
      surfaceContainerHighest: Color(0xFF33493E),
      onSurfaceVariant: PasuColors.darkInkMuted,
      outline: Color(0x33FFFFFF),
      outlineVariant: PasuColors.darkBorder,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: PasuColors.background,
      onInverseSurface: PasuColors.textPrimary,
      inversePrimary: PasuColors.primary,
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
    final outlineColor = isDark
        ? PasuColors.darkBorder
        : PasuColors.borderLight;

    return ThemeData(
      useMaterial3: true,
      fontFamily: PasuTypography.bodyFontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBackground,
      textTheme: textTheme,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : const SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.dark,
                statusBarBrightness: Brightness.light,
              ),
        backgroundColor: isDark
            ? PasuColors.darkBackground
            : PasuColors.surface,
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
          side: BorderSide(color: outlineColor.withValues(alpha: 0.85)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PasuSpacing.radiusXl + 2),
          side: BorderSide(color: outlineColor.withValues(alpha: 0.7)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: outlineColor,
        dragHandleSize: const Size(38, 4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(PasuSpacing.radiusXl + 4),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: isDark ? PasuColors.secondary : PasuColors.primarySoft,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PasuSpacing.radiusPill),
        ),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            fontFamily: PasuTypography.displayFontFamily,
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            letterSpacing: 0.1,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: selected ? 23 : 22,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
      ),
      tabBarTheme: TabBarThemeData(
        indicatorColor: scheme.primary,
        indicatorSize: TabBarIndicatorSize.label,
        labelColor: scheme.primary,
        unselectedLabelColor: scheme.onSurfaceVariant,
        labelStyle: textTheme.titleSmall,
        unselectedLabelStyle: textTheme.bodyMedium,
        dividerColor: outlineColor,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 50),
          elevation: 0,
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
          minimumSize: const Size(0, 50),
          backgroundColor: scheme.surface,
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
          minimumSize: const Size(0, 42),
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
          vertical: 15,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.78),
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        floatingLabelStyle: textTheme.labelLarge?.copyWith(
          color: scheme.primary,
          fontSize: 13,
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
          borderSide: BorderSide(color: scheme.primary, width: 1.7),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
          borderSide: BorderSide(color: scheme.error, width: 1.7),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surface,
        selectedColor: scheme.primaryContainer,
        side: BorderSide(color: outlineColor),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PasuSpacing.radiusPill),
        ),
        labelStyle: textTheme.labelMedium,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 2,
        highlightElevation: 4,
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PasuSpacing.radiusPill),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: outlineColor.withValues(alpha: 0.75),
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark
            ? PasuColors.darkAccentSurface
            : PasuColors.primary,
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
