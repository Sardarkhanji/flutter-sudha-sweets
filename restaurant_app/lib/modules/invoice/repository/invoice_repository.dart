import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/failure.dart';
import '../../../core/utils/formatters.dart';
import '../../../database/database_service.dart';
import '../../../database/models/invoice_model.dart';
import '../../../database/models/invoice_item_model.dart';
import '../../../database/models/client_model.dart';
import '../../ledger/repository/ledger_repository.dart';

final invoiceRepositoryProvider = Provider<InvoiceRepository>((ref) {
  final db = ref.watch(databaseProvider);
  final ledgerRepo = ref.watch(ledgerRepositoryProvider);
  return InvoiceRepository(database: db, ledgerRepo: ledgerRepo);
});

class InvoiceRepository {
  InvoiceRepository({required this.database, required this.ledgerRepo});

  final DatabaseService database;
  final LedgerRepository ledgerRepo;
  final _uuid = const Uuid();

  /// Get all invoices, most recent first.
  Future<List<InvoiceModel>> getAll({int? limit}) async {
    var query = database.invoices
        .filter()
        .statusNotEqualTo(InvoiceStatusEnum.cancelled)
        .sortByInvoiceDateDesc();

    if (limit != null) {
      return query.limit(limit).findAll();
    }
    return query.findAll();
  }

  /// Get invoices for a specific client.
  Future<List<InvoiceModel>> getByClient(String clientId) async {
    return database.invoices
        .filter()
        .clientIdEqualTo(clientId)
        .sortByInvoiceDateDesc()
        .findAll();
  }

  /// Get invoice by ID.
  Future<InvoiceModel?> getById(String invoiceId) async {
    return database.invoices.filter().invoiceIdEqualTo(invoiceId).findFirst();
  }

  /// Get invoice line items.
  Future<List<InvoiceItemModel>> getInvoiceItems(String invoiceId) async {
    return database.invoiceItems
        .filter()
        .invoiceIdEqualTo(invoiceId)
        .sortBySortOrder()
        .findAll();
  }

  /// Get invoices by status.
  Future<List<InvoiceModel>> getByStatus(InvoiceStatusEnum status) async {
    return database.invoices
        .filter()
        .statusEqualTo(status)
        .sortByInvoiceDateDesc()
        .findAll();
  }

  /// Get overdue invoices.
  Future<List<InvoiceModel>> getOverdue() async {
    return database.invoices
        .filter()
        .statusEqualTo(InvoiceStatusEnum.issued)
        .or()
        .statusEqualTo(InvoiceStatusEnum.partiallyPaid)
        .dueDateLessThan(DateTime.now())
        .sortByDueDate()
        .findAll();
  }

  /// Get next invoice number sequence.
  Future<int> _getNextSequence() async {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month);
    final monthEnd = DateTime(now.year, now.month + 1);

    final count = await database.invoices
        .filter()
        .invoiceDateBetween(monthStart, monthEnd)
        .count();

    return count + 1;
  }

  /// Create a complete invoice with line items.
  Future<Result<InvoiceModel>> createInvoice({
    required String clientId,
    required String clientName,
    required InvoiceTypeEnum invoiceType,
    required GstTypeEnum gstType,
    required List<InvoiceLineItemInput> items,
    required String createdBy,
    DateTime? invoiceDate,
    DateTime? dueDate,
    String? notes,
    String? terms,
    double discountAmount = 0,
  }) async {
    try {
      final invoiceId = _uuid.v4();
      final sequence = await _getNextSequence();
      final invoiceNumber = Formatters.invoiceNumber(sequence, date: invoiceDate);
      final date = invoiceDate ?? DateTime.now();

      // Calculate totals
      double subtotal = 0;
      double totalCgst = 0;
      double totalSgst = 0;
      double totalIgst = 0;

      final lineItems = <InvoiceItemModel>[];

      for (int i = 0; i < items.length; i++) {
        final input = items[i];
        final lineTotal = input.quantity * input.unitPrice;
        final gstAmount = lineTotal * input.gstPercent / 100;

        double cgst = 0, sgst = 0, igst = 0;
        if (invoiceType == InvoiceTypeEnum.gst) {
          if (gstType == GstTypeEnum.intraState) {
            cgst = gstAmount / 2;
            sgst = gstAmount / 2;
          } else {
            igst = gstAmount;
          }
        }

        subtotal += lineTotal;
        totalCgst += cgst;
        totalSgst += sgst;
        totalIgst += igst;

        final lineItem = InvoiceItemModel()
          ..lineItemId = _uuid.v4()
          ..invoiceId = invoiceId
          ..menuItemId = input.menuItemId
          ..itemName = input.itemName
          ..hsnCode = input.hsnCode
          ..quantity = input.quantity
          ..unit = input.unit
          ..unitPrice = input.unitPrice
          ..lineTotal = lineTotal
          ..gstPercent = input.gstPercent
          ..gstAmount = gstAmount
          ..cgstAmount = cgst
          ..sgstAmount = sgst
          ..igstAmount = igst
          ..totalWithGst = lineTotal + gstAmount
          ..discountAmount = 0
          ..sortOrder = i
          ..createdAt = DateTime.now()
          ..syncStatus = SyncStatusEnum.pendingSync;

        lineItems.add(lineItem);
      }

      final totalGst = totalCgst + totalSgst + totalIgst;
      final totalAmount = subtotal + totalGst - discountAmount;

      final invoice = InvoiceModel()
        ..invoiceId = invoiceId
        ..invoiceNumber = invoiceNumber
        ..clientId = clientId
        ..clientName = clientName
        ..invoiceType = invoiceType
        ..gstType = gstType
        ..status = InvoiceStatusEnum.issued
        ..invoiceDate = date
        ..dueDate = dueDate
        ..subtotal = subtotal
        ..cgstAmount = totalCgst
        ..sgstAmount = totalSgst
        ..igstAmount = totalIgst
        ..discountAmount = discountAmount
        ..totalAmount = totalAmount
        ..paidAmount = 0
        ..balanceDue = totalAmount
        ..notes = notes
        ..termsAndConditions = terms
        ..createdBy = createdBy
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now()
        ..syncStatus = SyncStatusEnum.pendingSync;

      await database.writeTxn(() async {
        await database.invoices.put(invoice);
        await database.invoiceItems.putAll(lineItems);
      });

      // Create ledger entry (DEBIT — client owes money)
      await ledgerRepo.createFromInvoice(
        clientId: clientId,
        clientName: clientName,
        invoiceId: invoiceId,
        invoiceNumber: invoiceNumber,
        amount: totalAmount,
        createdBy: createdBy,
      );

      return Success(invoice);
    } catch (e) {
      return Error(InvoiceFailure('Failed to create invoice: $e'));
    }
  }

  /// Cancel an invoice.
  Future<Result<void>> cancelInvoice(String invoiceId) async {
    try {
      await database.writeTxn(() async {
        final invoice = await database.invoices
            .filter()
            .invoiceIdEqualTo(invoiceId)
            .findFirst();

        if (invoice != null) {
          invoice.status = InvoiceStatusEnum.cancelled;
          invoice.updatedAt = DateTime.now();
          invoice.syncStatus = SyncStatusEnum.pendingSync;
          await database.invoices.put(invoice);
        }
      });

      return const Success(null);
    } catch (e) {
      return Error(InvoiceFailure('Failed to cancel invoice: $e'));
    }
  }

  /// Update paid amount on invoice (called after payment recorded).
  Future<void> updatePaidAmount(String invoiceId, double newPaidAmount) async {
    await database.writeTxn(() async {
      final invoice = await database.invoices
          .filter()
          .invoiceIdEqualTo(invoiceId)
          .findFirst();

      if (invoice != null) {
        invoice.paidAmount = newPaidAmount;
        invoice.balanceDue = invoice.totalAmount - newPaidAmount;

        if (invoice.balanceDue <= 0) {
          invoice.status = InvoiceStatusEnum.paid;
        } else if (newPaidAmount > 0) {
          invoice.status = InvoiceStatusEnum.partiallyPaid;
        }

        invoice.updatedAt = DateTime.now();
        invoice.syncStatus = SyncStatusEnum.pendingSync;
        await database.invoices.put(invoice);
      }
    });
  }

  /// Get total revenue for a date range.
  Future<double> getTotalRevenue(DateTime from, DateTime to) async {
    final invoices = await database.invoices
        .filter()
        .invoiceDateBetween(from, to)
        .statusNotEqualTo(InvoiceStatusEnum.cancelled)
        .findAll();

    return invoices.fold(0.0, (sum, inv) => sum + inv.totalAmount);
  }

  /// Get monthly invoice count.
  Future<int> getMonthlyCount(int year, int month) async {
    final from = DateTime(year, month);
    final to = DateTime(year, month + 1);

    return database.invoices
        .filter()
        .invoiceDateBetween(from, to)
        .statusNotEqualTo(InvoiceStatusEnum.cancelled)
        .count();
  }
}

/// Input model for creating invoice line items.
class InvoiceLineItemInput {
  const InvoiceLineItemInput({
    required this.menuItemId,
    required this.itemName,
    required this.quantity,
    required this.unitPrice,
    required this.gstPercent,
    this.hsnCode,
    this.unit = 'plate',
  });

  final String menuItemId;
  final String itemName;
  final double quantity;
  final double unitPrice;
  final double gstPercent;
  final String? hsnCode;
  final String unit;
}
