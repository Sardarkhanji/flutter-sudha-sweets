import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/extensions/context_extensions.dart';

class ReportDetailScreen extends ConsumerWidget {
  const ReportDetailScreen({required this.reportType, super.key});

  final String reportType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_getTitle()),
        actions: [
          IconButton(
            icon: const Icon(Icons.date_range),
            tooltip: 'Date Filter',
            onPressed: () async {
              final range = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2020),
                lastDate: DateTime.now(),
              );
              if (range != null) {
                // Apply date filter
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'Export PDF',
            onPressed: () {/* Generate report PDF */},
          ),
        ],
      ),
      body: Center(
        child: Text(
          'Report: $reportType\n\nImplement with report data provider and charts',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  String _getTitle() {
    switch (reportType) {
      case 'clientLedger': return 'Client Ledger Report';
      case 'monthlySales': return 'Monthly Sales Report';
      case 'gstSummary': return 'GST Summary Report';
      case 'outstandingPayments': return 'Outstanding Payments';
      case 'departmentBilling': return 'Department Billing';
      case 'itemSales': return 'Item-wise Sales';
      default: return 'Report';
    }
  }
}
