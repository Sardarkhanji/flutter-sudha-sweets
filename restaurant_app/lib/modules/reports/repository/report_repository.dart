import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';

import '../../../core/errors/failure.dart';
import '../../../database/database_service.dart';
import '../../../database/models/invoice_model.dart';
import '../../../database/models/invoice_item_model.dart';
import '../../../database/models/payment_model.dart';
import '../../../database/models/ledger_entry_model.dart';

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return ReportRepository(database: db);
});

class ReportRepository {
  ReportRepository({required this.database});

  final DatabaseService database;

  /// Monthly sales report.
  Future<MonthlySalesReport> getMonthlySales(int year, int month) async {
    final from = DateTime(year, month);
    final to = DateTime(year, month + 1);

    final invoices = await database.invoices
        .filter()
        .invoiceDateBetween(from, to)
        .statusNotEqualTo(InvoiceStatusEnum.cancelled)
        .findAll();

    final totalRevenue = invoices.fold(0.0, (s, i) => s + i.totalAmount);
    final totalGst = invoices.fold(0.0, (s, i) => s + i.cgstAmount + i.sgstAmount + i.igstAmount);
    final totalPaid = invoices.fold(0.0, (s, i) => s + i.paidAmount);
    final totalOutstanding = invoices.fold(0.0, (s, i) => s + i.balanceDue);

    return MonthlySalesReport(
      year: year,
      month: month,
      invoiceCount: invoices.length,
      totalRevenue: totalRevenue,
      totalGst: totalGst,
      totalPaid: totalPaid,
      totalOutstanding: totalOutstanding,
      invoices: invoices,
    );
  }

  /// GST summary report for a period.
  Future<GstSummaryReport> getGstSummary(DateTime from, DateTime to) async {
    final invoices = await database.invoices
        .filter()
        .invoiceDateBetween(from, to)
        .invoiceTypeEqualTo(InvoiceTypeEnum.gst)
        .statusNotEqualTo(InvoiceStatusEnum.cancelled)
        .findAll();

    final totalCgst = invoices.fold(0.0, (s, i) => s + i.cgstAmount);
    final totalSgst = invoices.fold(0.0, (s, i) => s + i.sgstAmount);
    final totalIgst = invoices.fold(0.0, (s, i) => s + i.igstAmount);
    final totalTaxable = invoices.fold(0.0, (s, i) => s + i.subtotal);

    // Group by GST rate (from invoice items)
    final rateWise = <double, double>{};
    for (final invoice in invoices) {
      final items = await database.invoiceItems
          .filter()
          .invoiceIdEqualTo(invoice.invoiceId)
          .findAll();
      for (final item in items) {
        rateWise[item.gstPercent] = (rateWise[item.gstPercent] ?? 0) + item.gstAmount;
      }
    }

    return GstSummaryReport(
      from: from,
      to: to,
      totalTaxableAmount: totalTaxable,
      totalCgst: totalCgst,
      totalSgst: totalSgst,
      totalIgst: totalIgst,
      totalTax: totalCgst + totalSgst + totalIgst,
      rateWiseBreakdown: rateWise,
      invoiceCount: invoices.length,
    );
  }

  /// Outstanding payments report.
  Future<List<InvoiceModel>> getOutstandingPayments() async {
    return database.invoices
        .filter()
        .balanceDueGreaterThan(0)
        .statusNotEqualTo(InvoiceStatusEnum.cancelled)
        .sortByBalanceDueDesc()
        .findAll();
  }

  /// Department-wise billing.
  Future<Map<String, double>> getDepartmentWiseBilling(DateTime from, DateTime to) async {
    final invoices = await database.invoices
        .filter()
        .invoiceDateBetween(from, to)
        .statusNotEqualTo(InvoiceStatusEnum.cancelled)
        .findAll();

    // This is simplified — in production, join with clients to get department
    final deptMap = <String, double>{};
    for (final inv in invoices) {
      deptMap[inv.clientName] = (deptMap[inv.clientName] ?? 0) + inv.totalAmount;
    }

    return deptMap;
  }

  /// Item-wise sales.
  Future<List<ItemSalesEntry>> getItemWiseSales(DateTime from, DateTime to) async {
    final invoices = await database.invoices
        .filter()
        .invoiceDateBetween(from, to)
        .statusNotEqualTo(InvoiceStatusEnum.cancelled)
        .findAll();

    final itemMap = <String, ItemSalesEntry>{};

    for (final invoice in invoices) {
      final items = await database.invoiceItems
          .filter()
          .invoiceIdEqualTo(invoice.invoiceId)
          .findAll();

      for (final item in items) {
        final existing = itemMap[item.itemName];
        if (existing != null) {
          itemMap[item.itemName] = ItemSalesEntry(
            itemName: item.itemName,
            totalQuantity: existing.totalQuantity + item.quantity,
            totalRevenue: existing.totalRevenue + item.totalWithGst,
          );
        } else {
          itemMap[item.itemName] = ItemSalesEntry(
            itemName: item.itemName,
            totalQuantity: item.quantity,
            totalRevenue: item.totalWithGst,
          );
        }
      }
    }

    final entries = itemMap.values.toList()
      ..sort((a, b) => b.totalRevenue.compareTo(a.totalRevenue));

    return entries;
  }
}

// ── Report Data Models ──────────────────────────────────────────────────

class MonthlySalesReport {
  const MonthlySalesReport({
    required this.year,
    required this.month,
    required this.invoiceCount,
    required this.totalRevenue,
    required this.totalGst,
    required this.totalPaid,
    required this.totalOutstanding,
    required this.invoices,
  });

  final int year;
  final int month;
  final int invoiceCount;
  final double totalRevenue;
  final double totalGst;
  final double totalPaid;
  final double totalOutstanding;
  final List<InvoiceModel> invoices;
}

class GstSummaryReport {
  const GstSummaryReport({
    required this.from,
    required this.to,
    required this.totalTaxableAmount,
    required this.totalCgst,
    required this.totalSgst,
    required this.totalIgst,
    required this.totalTax,
    required this.rateWiseBreakdown,
    required this.invoiceCount,
  });

  final DateTime from;
  final DateTime to;
  final double totalTaxableAmount;
  final double totalCgst;
  final double totalSgst;
  final double totalIgst;
  final double totalTax;
  final Map<double, double> rateWiseBreakdown;
  final int invoiceCount;
}

class ItemSalesEntry {
  const ItemSalesEntry({
    required this.itemName,
    required this.totalQuantity,
    required this.totalRevenue,
  });

  final String itemName;
  final double totalQuantity;
  final double totalRevenue;
}
