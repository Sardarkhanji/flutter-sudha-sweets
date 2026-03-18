import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Centralized application configuration loaded from environment
/// and compile-time constants.
class AppConfig {
  const AppConfig._();

  // ── App Identity ──────────────────────────────────────────────────────
  static String get appName => dotenv.get('APP_NAME', fallback: 'Restaurant Billing');
  static String get appVersion => dotenv.get('APP_VERSION', fallback: '1.0.0');

  // ── GST Defaults ──────────────────────────────────────────────────────
  static double get defaultGstRate =>
      double.tryParse(dotenv.get('GST_DEFAULT_RATE', fallback: '5.0')) ?? 5.0;

  // ── Currency ──────────────────────────────────────────────────────────
  static String get currencySymbol => dotenv.get('CURRENCY_SYMBOL', fallback: '₹');
  static String get currencyCode => dotenv.get('CURRENCY_CODE', fallback: 'INR');

  // ── Invoice Numbering ─────────────────────────────────────────────────
  static const String invoicePrefix = 'INV';
  static const String paymentPrefix = 'PAY';
  static const String creditNotePrefix = 'CN';

  // ── Sync Configuration ────────────────────────────────────────────────
  static const Duration syncInterval = Duration(minutes: 5);
  static const int maxSyncRetries = 3;
  static const int syncBatchSize = 50;

  // ── Database ──────────────────────────────────────────────────────────
  static const String databaseName = 'restaurant_billing_db';
  static const int databaseVersion = 1;

  // ── Pagination ────────────────────────────────────────────────────────
  static const int defaultPageSize = 20;
  static const int reportPageSize = 50;

  // ── PIN ────────────────────────────────────────────────────────────────
  static const int pinLength = 4;
  static const int maxPinAttempts = 5;
  static const Duration pinLockoutDuration = Duration(minutes: 15);

  // ── Fiscal Year ───────────────────────────────────────────────────────
  /// April = 4 (Indian fiscal year)
  static const int fiscalYearStartMonth = 4;
}
