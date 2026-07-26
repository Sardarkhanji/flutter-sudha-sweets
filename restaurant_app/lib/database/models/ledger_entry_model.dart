import 'package:isar/isar.dart';

part 'ledger_entry_model.g.dart';

@collection
class LedgerEntryModel {
  Id id = Isar.autoIncrement;

  /// Unique ledger entry identifier (UUID).
  @Index(unique: true)
  late String entryId;

  /// Client reference.
  @Index()
  late String clientId;
  late String clientName; // Denormalized.

  /// Entry type: 'debit' or 'credit'.
  @Enumerated(EnumType.name)
  late LedgerEntryTypeEnum entryType;

  /// Transaction source: 'invoice', 'payment', 'creditNote', 'adjustment'.
  @Enumerated(EnumType.name)
  late TransactionSourceEnum transactionSource;

  /// Reference to source document (invoice ID or payment ID).
  late String sourceId;

  /// Human-readable reference (invoice number or payment reference).
  late String sourceReference;

  /// Amount.
  late double amount;

  /// Running balance after this entry.
  late double runningBalance;

  /// Description / narration.
  late String description;

  /// Entry date.
  @Index()
  late DateTime entryDate;

  /// Notes.
  String? notes;

  /// Created by (user ID).
  late String createdBy;

  /// Timestamps.
  late DateTime createdAt;

  /// Sync metadata.
  @Index()
  @Enumerated(EnumType.name)
  late SyncStatusEnum syncStatus;
  String? firestoreId;
}

enum LedgerEntryTypeEnum { debit, credit }
enum TransactionSourceEnum { invoice, payment, creditNote, adjustment }
enum SyncStatusEnum { synced, pendingSync, syncFailed, conflicted }
