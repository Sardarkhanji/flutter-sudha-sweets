/// Form validation utilities.
class Validators {
  const Validators._();

  /// Required field.
  static String? required(String? value, {String fieldName = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  /// Minimum length.
  static String? minLength(String? value, int min, {String fieldName = 'This field'}) {
    if (value != null && value.length < min) {
      return '$fieldName must be at least $min characters';
    }
    return null;
  }

  /// Valid email.
  static String? email(String? value) {
    if (value == null || value.isEmpty) return null;
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  /// Valid Indian phone number (10 digits, starts with 6-9).
  static String? phone(String? value) {
    if (value == null || value.isEmpty) return null;
    final cleaned = value.replaceAll(RegExp(r'[^\d]'), '');
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(cleaned)) {
      return 'Enter a valid 10-digit phone number';
    }
    return null;
  }

  /// Valid GSTIN.
  static String? gstin(String? value) {
    if (value == null || value.isEmpty) return null;
    if (!RegExp(r'^\d{2}[A-Z]{5}\d{4}[A-Z]{1}[A-Z\d]{1}[Z]{1}[A-Z\d]{1}$')
        .hasMatch(value.toUpperCase())) {
      return 'Enter a valid GSTIN (e.g., 22AAAAA0000A1Z5)';
    }
    return null;
  }

  /// Positive number.
  static String? positiveNumber(String? value, {String fieldName = 'Value'}) {
    if (value == null || value.isEmpty) return null;
    final num? parsed = num.tryParse(value);
    if (parsed == null || parsed <= 0) {
      return '$fieldName must be a positive number';
    }
    return null;
  }

  /// Non-negative number.
  static String? nonNegativeNumber(String? value, {String fieldName = 'Value'}) {
    if (value == null || value.isEmpty) return null;
    final num? parsed = num.tryParse(value);
    if (parsed == null || parsed < 0) {
      return '$fieldName must be zero or greater';
    }
    return null;
  }

  /// Valid percentage (0-100).
  static String? percentage(String? value) {
    if (value == null || value.isEmpty) return null;
    final num? parsed = num.tryParse(value);
    if (parsed == null || parsed < 0 || parsed > 100) {
      return 'Percentage must be between 0 and 100';
    }
    return null;
  }

  /// PIN validation (digits only, specific length).
  static String? pin(String? value, {int length = 4}) {
    if (value == null || value.isEmpty) {
      return 'PIN is required';
    }
    if (value.length != length || !RegExp(r'^\d+$').hasMatch(value)) {
      return 'PIN must be $length digits';
    }
    return null;
  }

  /// Combine multiple validators.
  static String? Function(String?) combine(
    List<String? Function(String?)> validators,
  ) {
    return (String? value) {
      for (final validator in validators) {
        final error = validator(value);
        if (error != null) return error;
      }
      return null;
    };
  }
}
