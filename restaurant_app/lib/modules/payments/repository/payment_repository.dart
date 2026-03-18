import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/failure.dart';
import '../../../core/utils/formatters.dart';
import '../../../database/database_service.dart';
import '../../../database/models/payment_model.dart';
import '../../invoice/repository/invoice_repository.dart';
import '../../ledger/repository/ledger_repository.dart';

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  final db = ref.watch(databaseProvider);
  final invoiceRepo = ref.watch(invoiceRepositoryProvider);
  final ledgerRepo = ref.watch(ledgerRepositoryProvider);
  return PaymentRepository(
    database: db,
    invoiceRepo: invoiceRepo,
    ledgerRepo: ledgerRepo,
  );
});

class PaymentRepository {
  PaymentRepository({
    required this.database,
    required this.invoiceRepo,
    required this.ledgerRepo,
  });

  final DatabaseService database;
  final InvoiceRepository invoiceRepo;
  final LedgerRepository ledgerRepo;
  final _uuid = const Uuid();

  /// Get all payments.
  Future<List<PaymentModel>> getAll({int? limit}) async {
    var query = database.payments
        .filter()
        .statusEqualTo(PaymentStatusEnum.completed)
        .sortByPaymentDateDesc();

    return limit != null ? query.limit(limit).findAll() : query.findAll();
  }

  /// Get payments for a client.
  Future<List<PaymentModel>> getByClient(String clientId) async {
    return database.payments
        .filter()
        .clientIdEqualTo(clientId)
        .sortByPaymentDateDesc()
        .findAll();
  }

  /// Get payments for an invoice.
  Future<List<PaymentModel>> getByInvoice(String invoiceId) async {
    return database.payments
        .filter()
        .invoiceIdEqualTo(invoiceId)
        .sortByPaymentDateDesc()
        .findAll();
  }

  /// Get total paid for an invoice.
  Future<double> getTotalPaidForInvoice(String invoiceId) async {
    final payments = await database.payments
        .filter()
        .invoiceIdEqualTo(invoiceId)
        .statusEqualTo(PaymentStatusEnum.completed)
        .findAll();

    return payments.fold(0.0, (sum, p) => sum + p.amount);
  }

  /// Next payment sequence.
  Future<int> _getNextSequence() async {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month);
    final monthEnd = DateTime(now.year, now.month + 1);

    final count = await database.payments
        .filter()
        .paymentDateBetween(monthStart, monthEnd)
        .count();

    return count + 1;
  }

  /// Record a payment — this is the critical operation that:
  /// 1. Creates the payment record
  /// 2. Updates invoice paid amount
  /// 3. Creates a CREDIT ledger entry
  Future<Result<PaymentModel>> recordPayment({
    required String invoiceId,
    required String invoiceNumber,
    required String clientId,
    required String clientName,
    required double amount,
    required PaymentMethodEnum paymentMethod,
    required String recordedBy,
    DateTime? paymentDate,
    String? transactionReference,
    String? notes,
  }) async {
    try {
      // Validate amount against invoice balance
      final invoice = await invoiceRepo.getById(invoiceId);
      if (invoice == null) {
        return const Error(PaymentFailure('Invoice not found'));
      }

      if (amount > invoice.balanceDue) {
        return Error(PaymentFailure(
          'Payment amount (₹${amount.toStringAsFixed(2)}) exceeds balance due (₹${invoice.balanceDue.toStringAsFixed(2)})',
        ));
      }

      final paymentId = _uuid.v4();
      final sequence = await _getNextSequence();
      final paymentRef = Formatters.paymentReference(sequence);

      final payment = PaymentModel()
        ..paymentId = paymentId
        ..paymentReference = paymentRef
        ..invoiceId = invoiceId
        ..invoiceNumber = invoiceNumber
        ..clientId = clientId
        ..clientName = clientName
        ..amount = amount
        ..paymentMethod = paymentMethod
        ..status = PaymentStatusEnum.completed
        ..transactionReference = transactionReference
        ..paymentDate = paymentDate ?? DateTime.now()
        ..notes = notes
        ..recordedBy = recordedBy
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now()
        ..syncStatus = SyncStatusEnum.pendingSync;

      // 1. Save payment
      await database.writeTxn(() async {
        await database.payments.put(payment);
      });

      // 2. Update invoice paid amount
      final totalPaid = await getTotalPaidForInvoice(invoiceId);
      await invoiceRepo.updatePaidAmount(invoiceId, totalPaid);

      // 3. Create CREDIT ledger entry
      await ledgerRepo.createFromPayment(
        clientId: clientId,
        clientName: clientName,
        paymentId: paymentId,
        paymentReference: paymentRef,
        amount: amount,
        createdBy: recordedBy,
      );

      return Success(payment);
    } catch (e) {
      return Error(PaymentFailure('Failed to record payment: $e'));
    }
  }

  /// Get payment summary for date range.
  Future<Map<PaymentMethodEnum, double>> getPaymentSummary(
    DateTime from,
    DateTime to,
  ) async {
    final payments = await database.payments
        .filter()
        .paymentDateBetween(from, to)
        .statusEqualTo(PaymentStatusEnum.completed)
        .findAll();

    final summary = <PaymentMethodEnum, double>{};
    for (final method in PaymentMethodEnum.values) {
      summary[method] = 0;
    }

    for (final payment in payments) {
      summary[payment.paymentMethod] =
          (summary[payment.paymentMethod] ?? 0) + payment.amount;
    }

    return summary;
  }
}
