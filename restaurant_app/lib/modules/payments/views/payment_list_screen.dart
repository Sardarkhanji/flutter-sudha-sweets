import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/extensions/number_extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../database/models/payment_model.dart';
import '../viewmodel/payment_viewmodel.dart';

class PaymentListScreen extends ConsumerWidget {
  const PaymentListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(paymentListViewModelProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Payments')),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.payments.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.payments_outlined, size: 64,
                          color: context.colorScheme.onSurfaceVariant.withOpacity(0.4)),
                      const SizedBox(height: 16),
                      const Text('No payments recorded yet'),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.payments.length,
                  itemBuilder: (context, index) {
                    final payment = state.payments[index];
                    return _PaymentCard(payment: payment);
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/payments/record'),
        icon: const Icon(Icons.add),
        label: const Text('Record Payment'),
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({required this.payment});

  final PaymentModel payment;

  IconData _methodIcon() {
    switch (payment.paymentMethod) {
      case PaymentMethodEnum.cash: return Icons.money;
      case PaymentMethodEnum.upi: return Icons.qr_code;
      case PaymentMethodEnum.bankTransfer: return Icons.account_balance;
      case PaymentMethodEnum.card: return Icons.credit_card;
      case PaymentMethodEnum.credit: return Icons.access_time;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: context.colorScheme.primaryContainer,
          child: Icon(_methodIcon(), color: context.colorScheme.onPrimaryContainer),
        ),
        title: Text(payment.clientName),
        subtitle: Text(
          '${payment.paymentReference} • ${payment.invoiceNumber}\n'
          '${Formatters.date(payment.paymentDate)} • ${payment.paymentMethod.name}',
          style: context.textTheme.bodySmall,
        ),
        trailing: Text(
          payment.amount.toCurrency,
          style: context.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: context.colorScheme.primary,
          ),
        ),
        isThreeLine: true,
      ),
    );
  }
}
