import 'package:intl/intl.dart';

/// Number utility extensions.
extension NumberExtensions on num {
  /// Format as Indian currency: ₹1,23,456.78
  String get toCurrency {
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );
    return formatter.format(this);
  }

  /// Format as currency without symbol.
  String get toCurrencyValue {
    final formatter = NumberFormat('#,##,##0.00', 'en_IN');
    return formatter.format(this);
  }

  /// Format as percentage: "5.00%"
  String get toPercent => '${toStringAsFixed(2)}%';

  /// Format large numbers: 1.2K, 1.5M, etc.
  String get toCompact {
    final formatter = NumberFormat.compact(locale: 'en_IN');
    return formatter.format(this);
  }

  /// Round to N decimal places.
  double roundTo(int places) {
    final mod = 1.0 * (10 * places);
    return (this * mod).round() / mod;
  }
}
