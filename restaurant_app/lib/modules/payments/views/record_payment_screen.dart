import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/validators.dart';
import '../../../database/models/invoice_model.dart';
import '../../../database/models/payment_model.dart';
import '../../invoice/repository/invoice_repository.dart';
import '../viewmodel/payment_viewmodel.dart';

final openInvoicesProvider = FutureProvider<List<InvoiceModel>>((ref) async {
  final repo = ref.watch(invoiceRepositoryProvider);
  final invoices = await repo.getAll();
  return invoices
    .where((invoice) =>
      invoice.status != InvoiceStatusEnum.cancelled &&
      invoice.balanceDue > 0)
    .toList();
});

class RecordPaymentScreen extends ConsumerStatefulWidget {
  const RecordPaymentScreen({super.key});

  @override
  ConsumerState<RecordPaymentScreen> createState() => _RecordPaymentScreenState();
}

class _RecordPaymentScreenState extends ConsumerState<RecordPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  PaymentMethodEnum _method = PaymentMethodEnum.cash;

  String? _selectedInvoiceId;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _refCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleRecord() async {
    if (!_formKey.currentState!.validate()) return;
    final invoices = await ref.read(openInvoicesProvider.future);
    final selectedInvoice = invoices
        .where((invoice) => invoice.invoiceId == _selectedInvoiceId)
        .cast<InvoiceModel?>()
        .firstWhere((invoice) => invoice != null, orElse: () => null);

    if (selectedInvoice == null) {
      context.showErrorSnackBar('Please select an invoice');
      return;
    }

    final success = await ref.read(paymentListViewModelProvider.notifier).recordPayment(
      invoiceId: selectedInvoice.invoiceId,
      invoiceNumber: selectedInvoice.invoiceNumber,
      clientId: selectedInvoice.clientId,
      clientName: selectedInvoice.clientName,
      amount: double.parse(_amountCtrl.text),
      paymentMethod: _method,
      recordedBy: 'current_user',
      transactionReference: _refCtrl.text.trim().isEmpty ? null : _refCtrl.text.trim(),
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );

    if (success && mounted) {
      context.showSuccessSnackBar('Payment recorded successfully');
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final invoicesAsync = ref.watch(openInvoicesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Record Payment')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: invoicesAsync.when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (error, _) => Text(
                      'Failed to load invoices: $error',
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: context.colorScheme.error,
                      ),
                    ),
                    data: (invoices) {
                      if (invoices.isEmpty) {
                        return const Text(
                          'No pending invoices found. Add invoice first, then record payment.',
                        );
                      }

                      final selectedInvoice = invoices
                          .where((invoice) =>
                              invoice.invoiceId == _selectedInvoiceId)
                          .cast<InvoiceModel?>()
                          .firstWhere((invoice) => invoice != null,
                              orElse: () => null);

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Select Invoice',
                            style: context.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            value: _selectedInvoiceId,
                            decoration: const InputDecoration(
                              hintText: 'Choose pending invoice',
                              prefixIcon: Icon(Icons.receipt_long),
                            ),
                            items: invoices
                                .map(
                                  (invoice) => DropdownMenuItem<String>(
                                    value: invoice.invoiceId,
                                    child: Text(
                                      '${invoice.invoiceNumber} • ${invoice.clientName}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              setState(() {
                                _selectedInvoiceId = value;
                              });
                            },
                          ),
                          if (selectedInvoice != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: context.colorScheme.surfaceContainerHighest
                                    .withOpacity(0.35),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    selectedInvoice.clientName,
                                    style: context.textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Text('Invoice: ${selectedInvoice.invoiceNumber}'),
                                  Text(
                                    'Balance Due: ₹${selectedInvoice.balanceDue.toStringAsFixed(2)}',
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Amount
              TextFormField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Payment Amount (₹) *',
                  prefixIcon: Icon(Icons.currency_rupee),
                ),
                validator: Validators.combine([
                  (v) => Validators.required(v, fieldName: 'Amount'),
                  (v) => Validators.positiveNumber(v, fieldName: 'Amount'),
                ]),
              ),
              const SizedBox(height: 16),

              // Payment method
              DropdownButtonFormField<PaymentMethodEnum>(
                value: _method,
                decoration: const InputDecoration(
                  labelText: 'Payment Method',
                  prefixIcon: Icon(Icons.payment),
                ),
                items: PaymentMethodEnum.values
                    .map((m) => DropdownMenuItem(
                          value: m,
                          child: Text(m.name),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _method = v!),
              ),
              const SizedBox(height: 16),

              // Transaction reference
              TextFormField(
                controller: _refCtrl,
                decoration: const InputDecoration(
                  labelText: 'Transaction Reference',
                  prefixIcon: Icon(Icons.tag),
                  hintText: 'UPI ID, cheque no., etc.',
                ),
              ),
              const SizedBox(height: 16),

              // Notes
              TextFormField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  prefixIcon: Icon(Icons.notes),
                ),
              ),
              const SizedBox(height: 32),

              FilledButton.icon(
                onPressed: _handleRecord,
                icon: const Icon(Icons.check),
                label: const Text('Record Payment'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
