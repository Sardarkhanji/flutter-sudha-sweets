import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../database/models/invoice_model.dart';
import '../../clients/repository/client_repository.dart';
import '../../invoice/repository/invoice_repository.dart';

class DashboardStats {
  const DashboardStats({
    required this.todaysRevenue,
    required this.outstanding,
    required this.invoicesThisMonth,
    required this.activeClients,
    required this.recentInvoices,
  });

  final double todaysRevenue;
  final double outstanding;
  final int invoicesThisMonth;
  final int activeClients;
  final List<InvoiceModel> recentInvoices;
}

final dashboardStatsProvider = FutureProvider.autoDispose<DashboardStats>((ref) async {
  final invoiceRepo = ref.watch(invoiceRepositoryProvider);
  final clientRepo = ref.watch(clientRepositoryProvider);

  final allInvoices = await invoiceRepo.getAll();
  final activeOnly = allInvoices
      .where((inv) => inv.status != InvoiceStatusEnum.cancelled)
      .toList();

  final now = DateTime.now();
  final todayStart = DateTime(now.year, now.month, now.day);
  final monthStart = DateTime(now.year, now.month);

  final todaysRevenue = activeOnly
      .where((inv) => inv.invoiceDate.isAfter(todayStart))
      .fold<double>(0, (sum, inv) => sum + inv.totalAmount);

  final outstanding =
      activeOnly.fold<double>(0, (sum, inv) => sum + inv.balanceDue);

  final invoicesThisMonth =
      activeOnly.where((inv) => inv.invoiceDate.isAfter(monthStart)).length;

  final clients = await clientRepo.getAll();

  final recent = activeOnly.take(5).toList();

  return DashboardStats(
    todaysRevenue: todaysRevenue,
    outstanding: outstanding,
    invoicesThisMonth: invoicesThisMonth,
    activeClients: clients.length,
    recentInvoices: recent,
  );
});
