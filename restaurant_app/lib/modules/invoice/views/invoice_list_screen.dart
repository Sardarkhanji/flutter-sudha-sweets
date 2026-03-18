import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/extensions/number_extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../database/models/invoice_model.dart';
import '../../../core/theme/app_colors.dart';
import '../viewmodel/invoice_viewmodel.dart';

class InvoiceListScreen extends ConsumerWidget {
  const InvoiceListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(invoiceListViewModelProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Invoices'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showFilterSheet(context, ref),
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.invoices.isEmpty
              ? _emptyState(context)
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.invoices.length,
                  itemBuilder: (context, index) {
                    return _InvoiceCard(invoice: state.invoices[index]);
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).pushNamed('/invoices/create'),
        icon: const Icon(Icons.add),
        label: const Text('New Invoice'),
      ),
    );
  }

  Widget _emptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt_long_outlined, size: 64,
            color: context.colorScheme.onSurfaceVariant.withOpacity(0.4)),
          const SizedBox(height: 16),
          Text('No invoices yet', style: context.textTheme.bodyLarge),
          const SizedBox(height: 8),
          Text('Create your first invoice',
            style: context.textTheme.bodyMedium?.copyWith(
              color: context.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }

  void _showFilterSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Filter by Status', style: context.textTheme.titleMedium),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                ActionChip(label: const Text('All'),
                  onPressed: () {
                    ref.read(invoiceListViewModelProvider.notifier).filterByStatus(null);
                    Navigator.pop(context);
                  }),
                ...InvoiceStatusEnum.values.map((s) => ActionChip(
                  label: Text(s.name),
                  onPressed: () {
                    ref.read(invoiceListViewModelProvider.notifier).filterByStatus(s);
                    Navigator.pop(context);
                  },
                )),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({required this.invoice});

  final InvoiceModel invoice;

  Color _statusColor() {
    switch (invoice.status) {
      case InvoiceStatusEnum.draft: return AppColors.statusDraft;
      case InvoiceStatusEnum.issued: return AppColors.statusIssued;
      case InvoiceStatusEnum.partiallyPaid: return AppColors.statusPartiallyPaid;
      case InvoiceStatusEnum.paid: return AppColors.statusPaid;
      case InvoiceStatusEnum.cancelled: return AppColors.statusCancelled;
      case InvoiceStatusEnum.overdue: return AppColors.statusOverdue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => Navigator.of(context).pushNamed('/invoices/${invoice.invoiceId}'),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      invoice.invoiceNumber,
                      style: context.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _statusColor().withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      invoice.status.name,
                      style: context.textTheme.labelSmall?.copyWith(
                        color: _statusColor(),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.person_outline, size: 16,
                    color: context.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 4),
                  Text(invoice.clientName,
                    style: context.textTheme.bodyMedium),
                  const Spacer(),
                  Text(Formatters.invoiceDate(invoice.invoiceDate),
                    style: context.textTheme.bodySmall?.copyWith(
                      color: context.colorScheme.onSurfaceVariant)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    invoice.totalAmount.toCurrency,
                    style: context.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: context.colorScheme.primary,
                    ),
                  ),
                  if (invoice.balanceDue > 0) ...[
                    const Spacer(),
                    Text(
                      'Due: ${invoice.balanceDue.toCurrency}',
                      style: context.textTheme.labelMedium?.copyWith(
                        color: context.colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
