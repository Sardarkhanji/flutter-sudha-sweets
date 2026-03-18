import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/enums.dart';
import '../../../core/extensions/context_extensions.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ReportTile(
            icon: Icons.person_outlined,
            title: 'Client Ledger',
            subtitle: 'Detailed ledger for each client',
            color: Colors.blue,
            onTap: () => Navigator.of(context).pushNamed('/reports/clientLedger'),
          ),
          _ReportTile(
            icon: Icons.trending_up,
            title: 'Monthly Sales',
            subtitle: 'Revenue breakdown by month',
            color: Colors.green,
            onTap: () => Navigator.of(context).pushNamed('/reports/monthlySales'),
          ),
          _ReportTile(
            icon: Icons.receipt_long,
            title: 'GST Summary',
            subtitle: 'CGST, SGST, IGST breakdown',
            color: Colors.orange,
            onTap: () => Navigator.of(context).pushNamed('/reports/gstSummary'),
          ),
          _ReportTile(
            icon: Icons.pending_actions,
            title: 'Outstanding Payments',
            subtitle: 'Invoices with unpaid balances',
            color: Colors.red,
            onTap: () => Navigator.of(context).pushNamed('/reports/outstandingPayments'),
          ),
          _ReportTile(
            icon: Icons.account_balance,
            title: 'Department Billing',
            subtitle: 'Revenue by department / client',
            color: Colors.purple,
            onTap: () => Navigator.of(context).pushNamed('/reports/departmentBilling'),
          ),
          _ReportTile(
            icon: Icons.restaurant_menu,
            title: 'Item-wise Sales',
            subtitle: 'Best selling items and revenue',
            color: Colors.teal,
            onTap: () => Navigator.of(context).pushNamed('/reports/itemSales'),
          ),
        ],
      ),
    );
  }
}

class _ReportTile extends StatelessWidget {
  const _ReportTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.1),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: context.textTheme.titleSmall),
        subtitle: Text(subtitle, style: context.textTheme.bodySmall),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
