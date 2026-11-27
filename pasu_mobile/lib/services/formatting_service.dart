import 'package:intl/intl.dart';

import '../config/sri_lanka_constants.dart';

/// Formatting and normalization helpers for Sri Lankan marketplace inputs.
class FormattingService {
  const FormattingService._();

  static final NumberFormat _lkrFormatter = NumberFormat.currency(
    locale: SriLankaConstants.locale,
    symbol: SriLankaConstants.currencySymbol,
    decimalDigits: 0,
  );

  /// Formats an amount in Sri Lankan Rupees, e.g. `LKR 385,000`.
  static String formatLkr(num amount) {
    return _lkrFormatter.format(amount.round());
  }

  /// Formats cattle age from months (matching Pasu web `formatAge`).
  static String formatAge({int? ageMonths, int? ageYears}) {
    if (ageMonths != null && ageMonths > 0 && ageMonths < 12) {
      return '$ageMonths mo';
    }
    if (ageMonths != null && ageMonths >= 12) {
      final years = ageMonths ~/ 12;
      final rem = ageMonths % 12;
      if (rem >= 6) {
        return '$years.5 yrs';
      }
      return '$years ${years == 1 ? 'yr' : 'yrs'}';
    }
    final fallback = ageYears ?? 0;
    return '$fallback ${fallback == 1 ? 'yr' : 'yrs'}';
  }

  /// Formats daily milk yield in litres, omitting `.0` for whole numbers.
  static String formatMilkYield(double liters) {
    final display = liters == liters.roundToDouble()
        ? liters.toInt().toString()
        : liters.toStringAsFixed(1);
    return '$display L/day';
  }

  /// Normalizes Sri Lankan phone input (e.g. `0771234567`, `77 123 4567`) to `+94771234567`.
  static String normalizeSriLankanPhone(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('94')) {
      return '+$digits';
    }
    final stripped = digits.startsWith('0') ? digits.substring(1) : digits;
    return '${SriLankaConstants.countryDialCode}$stripped';
  }

  /// Validates that normalized phone carries `+94` and 9 local digits.
  static bool isValidSriLankanPhone(String value) {
    final normalized = normalizeSriLankanPhone(value);
    return RegExp(r'^\+94\d{9}$').hasMatch(normalized);
  }
}
