import 'package:intl/intl.dart';

/// Date/time utility extensions.
extension DateExtensions on DateTime {
  /// Format as dd/MM/yyyy
  String get formatted => DateFormat('dd/MM/yyyy').format(this);

  /// Format as dd MMM yyyy
  String get invoiceFormatted => DateFormat('dd MMM yyyy').format(this);

  /// Format as dd/MM/yyyy HH:mm
  String get dateTimeFormatted => DateFormat('dd/MM/yyyy HH:mm').format(this);

  /// Format as MMMM yyyy
  String get monthYear => DateFormat('MMMM yyyy').format(this);

  /// Start of day (00:00:00)
  DateTime get startOfDay => DateTime(year, month, day);

  /// End of day (23:59:59.999)
  DateTime get endOfDay => DateTime(year, month, day, 23, 59, 59, 999);

  /// Start of month
  DateTime get startOfMonth => DateTime(year, month);

  /// End of month
  DateTime get endOfMonth => DateTime(year, month + 1, 0, 23, 59, 59, 999);

  /// Is same day as another date
  bool isSameDay(DateTime other) =>
      year == other.year && month == other.month && day == other.day;

  /// Indian fiscal year string (e.g., "2025-26")
  String get fiscalYear {
    final fy = month >= 4 ? year : year - 1;
    return '$fy-${(fy + 1).toString().substring(2)}';
  }

  /// Indian fiscal quarter (Q1 = Apr-Jun, Q2 = Jul-Sep, etc.)
  int get fiscalQuarter {
    const mapping = {
      4: 1, 5: 1, 6: 1,
      7: 2, 8: 2, 9: 2,
      10: 3, 11: 3, 12: 3,
      1: 4, 2: 4, 3: 4,
    };
    return mapping[month]!;
  }
}
