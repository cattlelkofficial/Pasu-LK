import 'package:material_ui/material_ui.dart';

import 'pasu_colors.dart';

/// Consistent spacing, radius, shadow, and layout tokens for Pasu Mobile.
class PasuSpacing {
  const PasuSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;

  static const double radiusSm = 10;
  static const double radiusMd = 14;
  static const double radiusLg = 18;
  static const double radiusXl = 22;
  static const double radiusPill = 999;

  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: md,
    vertical: md,
  );
  static const EdgeInsets horizontalPadding = EdgeInsets.symmetric(
    horizontal: md,
  );
  static const EdgeInsets cardPadding = EdgeInsets.all(md);
}

/// Subtle, soft elevation shadows tinted with Pasu's deep forest primary.
class PasuShadows {
  const PasuShadows._();

  static List<BoxShadow> get card => [
    BoxShadow(
      color: PasuColors.primary.withValues(alpha: 0.055),
      blurRadius: 18,
      offset: const Offset(0, 6),
    ),
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.025),
      blurRadius: 4,
      offset: const Offset(0, 1),
    ),
  ];

  static List<BoxShadow> get soft => [
    BoxShadow(
      color: PasuColors.primary.withValues(alpha: 0.04),
      blurRadius: 10,
      offset: const Offset(0, 3),
    ),
  ];

  static List<BoxShadow> get dock => [
    BoxShadow(
      color: PasuColors.primary.withValues(alpha: 0.07),
      blurRadius: 20,
      offset: const Offset(0, -4),
    ),
  ];
}
