import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/validators.dart';
import '../../../database/models/payment_model.dart';
import '../viewmodel/payment_viewmodel.dart';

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

  // In production, these would be selected from dropdowns
  String? _invoiceId;
  String? _invoiceNumber;
  String? _clientId;
  String? _clientName;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _refCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleRecord() async {
    if (!_formKey.currentState!.validate()) return;
    if (_invoiceId == null) {
      context.showErrorSnackBar('Please select an invoice');
      return;
    }

    final success = await ref.read(paymentListViewModelProvider.notifier).recordPayment(
      invoiceId: _invoiceId!,
      invoiceNumber: _invoiceNumber!,
      clientId: _clientId!,
      clientName: _clientName!,
      amount: double.parse(_amountCtrl.text),
      paymentMethod: _method,
      recordedBy: 'current_user',
      transactionReference: _refCtrl.text.trim().isEmpty ? null : _refCtrl.text.trim(),
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );

    if (success && mounted) {
      context.showSuccessSnackBar('Payment recorded successfully');
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Record Payment')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // TODO: Add invoice selector dropdown (search invoices by client/number)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Select Invoice', style: context.textTheme.titleSmall),
                      const SizedBox(height: 8),
                      const Text('Invoice search/selection widget goes here'),
                    ],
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
