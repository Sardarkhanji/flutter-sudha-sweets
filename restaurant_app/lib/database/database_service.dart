import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/user_model.dart';
import 'models/client_model.dart';
import 'models/menu_item_model.dart';
import 'models/invoice_model.dart';
import 'models/invoice_item_model.dart';
import 'models/payment_model.dart';
import 'models/ledger_entry_model.dart';
import 'models/sync_queue_model.dart';

/// Provides the singleton Isar database instance.
final databaseProvider = Provider<DatabaseService>((ref) {
  throw UnimplementedError('DatabaseService must be initialized before use');
});

/// Manages the local Isar database — single source of truth for offline-first.
class DatabaseService {
  DatabaseService._(this._isar);

  final Isar _isar;

  /// Initialize the database. Call once at app startup.
  static Future<DatabaseService> initialize() async {
    final dir = await getApplicationDocumentsDirectory();

    final isar = await Isar.open(
      [
        UserModelSchema,
        ClientModelSchema,
        MenuItemModelSchema,
        InvoiceModelSchema,
        InvoiceItemModelSchema,
        PaymentModelSchema,
        LedgerEntryModelSchema,
        SyncQueueModelSchema,
      ],
      directory: dir.path,
      name: 'restaurant_billing_db',
      inspector: true,
    );

    return DatabaseService._(isar);
  }

  /// Raw Isar instance (use sparingly — prefer typed accessors).
  Isar get isar => _isar;

  // ── Collection Accessors ────────────────────────────────────────────

  IsarCollection<UserModel> get users => _isar.userModels;
  IsarCollection<ClientModel> get clients => _isar.clientModels;
  IsarCollection<MenuItemModel> get menuItems => _isar.menuItemModels;
  IsarCollection<InvoiceModel> get invoices => _isar.invoiceModels;
  IsarCollection<InvoiceItemModel> get invoiceItems => _isar.invoiceItemModels;
  IsarCollection<PaymentModel> get payments => _isar.paymentModels;
  IsarCollection<LedgerEntryModel> get ledgerEntries => _isar.ledgerEntryModels;
  IsarCollection<SyncQueueModel> get syncQueue => _isar.syncQueueModels;

  // ── Transaction Helpers ─────────────────────────────────────────────

  /// Execute a write transaction.
  Future<T> writeTxn<T>(Future<T> Function() callback) =>
      _isar.writeTxn(callback);

  /// Execute a read transaction.
  Future<T> txn<T>(Future<T> Function() callback) =>
      _isar.txn(callback);

  // ── Lifecycle ───────────────────────────────────────────────────────

  /// Close the database.
  Future<void> close() async {
    await _isar.close();
  }

  /// Clear all data (for testing/reset).
  Future<void> clearAll() async {
    await _isar.writeTxn(() async {
      await _isar.clear();
    });
  }
}
