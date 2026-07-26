import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/extensions/number_extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/pdf_utils.dart';
import '../../../database/models/invoice_model.dart';
import '../../../core/theme/app_colors.dart';
import '../repository/invoice_repository.dart';
import '../services/invoice_pdf_service.dart';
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
              : _buildGroupedList(context, ref, state.invoices),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/invoices/create'),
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

  Widget _buildGroupedList(BuildContext context, WidgetRef ref, List<InvoiceModel> invoices) {
    final byClient = <String, List<InvoiceModel>>{};
    for (final inv in invoices) {
      byClient.putIfAbsent(inv.clientName, () => []).add(inv);
    }
    final clientNames = byClient.keys.toList()..sort();
    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(invoiceListViewModelProvider.notifier).loadInvoices();
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: clientNames.length,
        itemBuilder: (context, index) {
          final name = clientNames[index];
          final clientInvoices = byClient[name]!;
          final total = clientInvoices.fold<double>(
              0, (sum, inv) => sum + inv.totalAmount);
          final due = clientInvoices.fold<double>(
              0, (sum, inv) => sum + inv.balanceDue);
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ExpansionTile(
              leading: const Icon(Icons.business),
              title: Text(name, style: context.textTheme.titleMedium),
              subtitle: Text(
                '${clientInvoices.length} invoice(s) • Total: ${total.toCurrency} • Due: ${due.toCurrency}',
                style: context.textTheme.bodySmall,
              ),
              children: clientInvoices
                  .map((inv) => _InvoiceCard(invoice: inv))
                  .toList(),
            ),
          );
        },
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

class _InvoiceCard extends ConsumerWidget {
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

  Future<Uint8List?> _loadLogo() async {
    try {
      final data = await rootBundle.load('assets/images/logo.png');
      return data.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Future<void> _openOrSharePdf(BuildContext context, WidgetRef ref,
      {required bool share}) async {
    final repo = ref.read(invoiceRepositoryProvider);
    final items = await repo.getInvoiceItems(invoice.invoiceId);
    final logoBytes = await _loadLogo();
    final bytes = await InvoicePdfService.generateInvoicePdf(
      invoice: invoice,
      items: items,
      logoBytes: logoBytes,
    );
    final filename = '${invoice.invoiceNumber}.pdf';
    if (share) {
      await PdfUtils.sharePdf(bytes, filename);
    } else {
      await PdfUtils.printPdf(bytes);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => context.push('/invoices/${invoice.invoiceId}'),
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
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () =>
                        _openOrSharePdf(context, ref, share: false),
                    icon: const Icon(Icons.picture_as_pdf, size: 18),
                    label: const Text('Open PDF'),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        _openOrSharePdf(context, ref, share: true),
                    icon: const Icon(Icons.share, size: 18),
                    label: const Text('Share'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
