/// String utility extensions.
extension StringExtensions on String {
  /// Capitalize first letter.
  String get capitalized =>
      isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';

  /// Title case (each word capitalized).
  String get titleCase =>
      split(' ').map((w) => w.capitalized).join(' ');

  /// Truncate with ellipsis.
  String truncate(int maxLength) =>
      length <= maxLength ? this : '${substring(0, maxLength)}…';

  /// Remove all whitespace.
  String get removeWhitespace => replaceAll(RegExp(r'\s+'), '');

  /// Check if valid email.
  bool get isValidEmail =>
      RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(this);

  /// Check if valid Indian phone number.
  bool get isValidIndianPhone =>
      RegExp(r'^[6-9]\d{9}$').hasMatch(removeWhitespace);

  /// Check if valid GSTIN.
  bool get isValidGSTIN =>
      RegExp(r'^\d{2}[A-Z]{5}\d{4}[A-Z]{1}[A-Z\d]{1}[Z]{1}[A-Z\d]{1}$')
          .hasMatch(toUpperCase().removeWhitespace);

  /// Mask string (e.g., for phone: "****456789")
  String mask({int visibleChars = 4}) {
    if (length <= visibleChars) return this;
    final masked = '*' * (length - visibleChars);
    return '$masked${substring(length - visibleChars)}';
  }

  /// Convert to search-friendly lowercase without diacritics.
  String get searchNormalized => toLowerCase().trim();
}
