/// Typed application exceptions for structured error handling.

/// Base application exception.
sealed class AppException implements Exception {
  const AppException(this.message, {this.code, this.stackTrace});

  final String message;
  final String? code;
  @override
  final StackTrace? stackTrace;

  @override
  String toString() => 'AppException($code): $message';
}

/// Authentication errors.
class AuthException extends AppException {
  const AuthException(super.message, {super.code, super.stackTrace});
}

/// Database errors.
class DatabaseException extends AppException {
  const DatabaseException(super.message, {super.code, super.stackTrace});
}

/// Network / API errors.
class NetworkException extends AppException {
  const NetworkException(super.message, {super.code, super.stackTrace});
}

/// Sync engine errors.
class SyncException extends AppException {
  const SyncException(super.message, {super.code, super.stackTrace});
}

/// Validation errors.
class ValidationException extends AppException {
  const ValidationException(super.message, {super.code, super.stackTrace});
  
  final Map<String, String> fieldErrors = const {};
}

/// Invoice errors.
class InvoiceException extends AppException {
  const InvoiceException(super.message, {super.code, super.stackTrace});
}

/// Payment errors.
class PaymentException extends AppException {
  const PaymentException(super.message, {super.code, super.stackTrace});
}

/// PDF generation errors.
class PdfException extends AppException {
  const PdfException(super.message, {super.code, super.stackTrace});
}

/// Permission / Authorization errors.
class PermissionException extends AppException {
  const PermissionException(super.message, {super.code, super.stackTrace});
}
