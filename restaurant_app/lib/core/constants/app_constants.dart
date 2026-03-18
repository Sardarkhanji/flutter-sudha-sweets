/// Application-wide constants.
class AppConstants {
  const AppConstants._();

  // ── Collection Names (Firestore) ──────────────────────────────────────
  static const String usersCollection = 'users';
  static const String clientsCollection = 'clients';
  static const String menuItemsCollection = 'menu_items';
  static const String invoicesCollection = 'invoices';
  static const String invoiceItemsCollection = 'invoice_items';
  static const String paymentsCollection = 'payments';
  static const String ledgerEntriesCollection = 'ledger_entries';
  static const String syncQueueCollection = 'sync_queue';
  static const String settingsCollection = 'settings';

  // ── GST Constants ─────────────────────────────────────────────────────
  static const double gstRate5 = 5.0;
  static const double gstRate12 = 12.0;
  static const double gstRate18 = 18.0;
  static const double gstRate28 = 28.0;
  static const List<double> gstRates = [0, 5, 12, 18, 28];

  // ── Default Menu Items ────────────────────────────────────────────────
  static const List<Map<String, dynamic>> defaultMenuItems = [
    {'name': 'Paneer Curry', 'price': 180.0, 'gstPercent': 5.0, 'category': 'Main Course'},
    {'name': 'Rice', 'price': 60.0, 'gstPercent': 5.0, 'category': 'Rice'},
    {'name': 'Roti', 'price': 15.0, 'gstPercent': 5.0, 'category': 'Bread'},
    {'name': 'Thali', 'price': 250.0, 'gstPercent': 5.0, 'category': 'Combo'},
  ];

  // ── Date Formats ──────────────────────────────────────────────────────
  static const String dateFormat = 'dd/MM/yyyy';
  static const String dateTimeFormat = 'dd/MM/yyyy HH:mm';
  static const String invoiceDateFormat = 'dd MMM yyyy';
  static const String monthYearFormat = 'MMMM yyyy';

  // ── Invoice ───────────────────────────────────────────────────────────
  static const String invoiceNumberFormat = 'INV-{YYYY}{MM}-{SEQ}';
  static const int invoiceSequenceDigits = 4;
}
