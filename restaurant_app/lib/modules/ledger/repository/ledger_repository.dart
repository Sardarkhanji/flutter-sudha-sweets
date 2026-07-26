import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/failure.dart';
import '../../../database/database_service.dart';
import '../../../database/models/ledger_entry_model.dart';
import '../../clients/repository/client_repository.dart';

final ledgerRepositoryProvider = Provider<LedgerRepository>((ref) {
  final db = ref.watch(databaseProvider);
  final clientRepo = ref.watch(clientRepositoryProvider);
  return LedgerRepository(database: db, clientRepo: clientRepo);
});

class LedgerRepository {
  LedgerRepository({required this.database, required this.clientRepo});

  final DatabaseService database;
  final ClientRepository clientRepo;
  final _uuid = const Uuid();

  /// Get all ledger entries for a client, newest first.
  Future<List<LedgerEntryModel>> getByClient(String clientId) async {
    return database.ledgerEntries
        .filter()
        .clientIdEqualTo(clientId)
        .sortByEntryDateDesc()
        .findAll();
  }

  /// Get all ledger entries in a date range.
  Future<List<LedgerEntryModel>> getByDateRange(
    DateTime from,
    DateTime to, {
    String? clientId,
  }) async {
    var query = database.ledgerEntries
        .filter()
        .entryDateBetween(from, to);

    if (clientId != null) {
      query = query.clientIdEqualTo(clientId);
    }

    return query.sortByEntryDate().findAll();
  }

  /// Get running balance for a client.
  Future<double> getRunningBalance(String clientId) async {
    final entries = await database.ledgerEntries
        .filter()
        .clientIdEqualTo(clientId)
        .sortByEntryDate()
        .findAll();

    if (entries.isEmpty) return 0;
    return entries.last.runningBalance;
  }

  /// Create DEBIT entry from an invoice (client owes money).
  /// Called automatically when an invoice is created.
  Future<Result<LedgerEntryModel>> createFromInvoice({
    required String clientId,
    required String clientName,
    required String invoiceId,
    required String invoiceNumber,
    required double amount,
    required String createdBy,
  }) async {
    try {
      final currentBalance = await getRunningBalance(clientId);
      final newBalance = currentBalance + amount; // Debit increases balance owed

      final entry = LedgerEntryModel()
        ..entryId = _uuid.v4()
        ..clientId = clientId
        ..clientName = clientName
        ..entryType = LedgerEntryTypeEnum.debit
        ..transactionSource = TransactionSourceEnum.invoice
        ..sourceId = invoiceId
        ..sourceReference = invoiceNumber
        ..amount = amount
        ..runningBalance = newBalance
        ..description = 'Invoice $invoiceNumber'
        ..entryDate = DateTime.now()
        ..createdBy = createdBy
        ..createdAt = DateTime.now()
        ..syncStatus = SyncStatusEnum.pendingSync;

      await database.writeTxn(() async {
        await database.ledgerEntries.put(entry);
      });

      // Update client financials
      await _updateClientFinancials(clientId);

      return Success(entry);
    } catch (e) {
      return Error(DatabaseFailure('Failed to create ledger entry: $e'));
    }
  }

  /// Create CREDIT entry from a payment (client paid money).
  /// Called automatically when a payment is recorded.
  Future<Result<LedgerEntryModel>> createFromPayment({
    required String clientId,
    required String clientName,
    required String paymentId,
    required String paymentReference,
    required double amount,
    required String createdBy,
  }) async {
    try {
      final currentBalance = await getRunningBalance(clientId);
      final newBalance = currentBalance - amount; // Credit decreases balance owed

      final entry = LedgerEntryModel()
        ..entryId = _uuid.v4()
        ..clientId = clientId
        ..clientName = clientName
        ..entryType = LedgerEntryTypeEnum.credit
        ..transactionSource = TransactionSourceEnum.payment
        ..sourceId = paymentId
        ..sourceReference = paymentReference
        ..amount = amount
        ..runningBalance = newBalance
        ..description = 'Payment $paymentReference'
        ..entryDate = DateTime.now()
        ..createdBy = createdBy
        ..createdAt = DateTime.now()
        ..syncStatus = SyncStatusEnum.pendingSync;

      await database.writeTxn(() async {
        await database.ledgerEntries.put(entry);
      });

      // Update client financials
      await _updateClientFinancials(clientId);

      return Success(entry);
    } catch (e) {
      return Error(DatabaseFailure('Failed to create ledger entry: $e'));
    }
  }

  /// Create manual adjustment entry.
  Future<Result<LedgerEntryModel>> createAdjustment({
    required String clientId,
    required String clientName,
    required LedgerEntryTypeEnum type,
    required double amount,
    required String description,
    required String createdBy,
    String? notes,
  }) async {
    try {
      final currentBalance = await getRunningBalance(clientId);
      final newBalance = type == LedgerEntryTypeEnum.debit
          ? currentBalance + amount
          : currentBalance - amount;

      final entry = LedgerEntryModel()
        ..entryId = _uuid.v4()
        ..clientId = clientId
        ..clientName = clientName
        ..entryType = type
        ..transactionSource = TransactionSourceEnum.adjustment
        ..sourceId = _uuid.v4()
        ..sourceReference = 'ADJ-${DateTime.now().millisecondsSinceEpoch}'
        ..amount = amount
        ..runningBalance = newBalance
        ..description = description
        ..notes = notes
        ..entryDate = DateTime.now()
        ..createdBy = createdBy
        ..createdAt = DateTime.now()
        ..syncStatus = SyncStatusEnum.pendingSync;

      await database.writeTxn(() async {
        await database.ledgerEntries.put(entry);
      });

      await _updateClientFinancials(clientId);

      return Success(entry);
    } catch (e) {
      return Error(DatabaseFailure('Failed to create adjustment: $e'));
    }
  }

  /// Recalculate and update client financial summary.
  Future<void> _updateClientFinancials(String clientId) async {
    final entries = await database.ledgerEntries
        .filter()
        .clientIdEqualTo(clientId)
        .findAll();

    double totalDebits = 0;
    double totalCredits = 0;

    for (final entry in entries) {
      if (entry.entryType == LedgerEntryTypeEnum.debit) {
        totalDebits += entry.amount;
      } else {
        totalCredits += entry.amount;
      }
    }

    await clientRepo.updateFinancials(
      clientId: clientId,
      totalBilled: totalDebits,
      totalPaid: totalCredits,
    );
  }

  /// Get ledger summary per client.
  Future<List<ClientLedgerSummary>> getLedgerSummary() async {
    final allEntries = await database.ledgerEntries.where().findAll();

    final map = <String, ClientLedgerSummary>{};

    for (final entry in allEntries) {
      final existing = map[entry.clientId];
      if (existing == null) {
        map[entry.clientId] = ClientLedgerSummary(
          clientId: entry.clientId,
          clientName: entry.clientName,
          totalDebits: entry.entryType == LedgerEntryTypeEnum.debit ? entry.amount : 0,
          totalCredits: entry.entryType == LedgerEntryTypeEnum.credit ? entry.amount : 0,
          balance: entry.runningBalance,
          lastEntryDate: entry.entryDate,
        );
      } else {
        map[entry.clientId] = ClientLedgerSummary(
          clientId: entry.clientId,
          clientName: entry.clientName,
          totalDebits: existing.totalDebits +
              (entry.entryType == LedgerEntryTypeEnum.debit ? entry.amount : 0),
          totalCredits: existing.totalCredits +
              (entry.entryType == LedgerEntryTypeEnum.credit ? entry.amount : 0),
          balance: entry.runningBalance,
          lastEntryDate: entry.entryDate,
        );
      }
    }

    return map.values.toList()..sort((a, b) => b.balance.compareTo(a.balance));
  }
}

/// Summary model for ledger overview.
class ClientLedgerSummary {
  const ClientLedgerSummary({
    required this.clientId,
    required this.clientName,
    required this.totalDebits,
    required this.totalCredits,
    required this.balance,
    required this.lastEntryDate,
  });

  final String clientId;
  final String clientName;
  final double totalDebits;
  final double totalCredits;
  final double balance;
  final DateTime lastEntryDate;
}
