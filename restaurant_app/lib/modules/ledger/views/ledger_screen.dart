import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/extensions/number_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../viewmodel/ledger_viewmodel.dart';

class LedgerScreen extends ConsumerWidget {
  const LedgerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ledgerViewModelProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Ledger')),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.summaries.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.account_balance_outlined, size: 64,
                          color: context.colorScheme.onSurfaceVariant.withOpacity(0.4)),
                      const SizedBox(height: 16),
                      const Text('No ledger entries yet'),
                      const SizedBox(height: 8),
                      Text('Entries appear when invoices and payments are created',
                          style: context.textTheme.bodySmall),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.summaries.length,
                  itemBuilder: (context, index) {
                    final summary = state.summaries[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(summary.clientName,
                            style: context.textTheme.titleSmall),
                        subtitle: Row(
                          children: [
                            Text('Debit: ${summary.totalDebits.toCurrency}',
                                style: context.textTheme.bodySmall?.copyWith(
                                    color: AppColors.debit)),
                            const SizedBox(width: 16),
                            Text('Credit: ${summary.totalCredits.toCurrency}',
                                style: context.textTheme.bodySmall?.copyWith(
                                    color: AppColors.credit)),
                          ],
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('Balance', style: context.textTheme.labelSmall),
                            Text(
                              summary.balance.toCurrency,
                              style: context.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: summary.balance > 0
                                    ? AppColors.debit
                                    : AppColors.credit,
                              ),
                            ),
                          ],
                        ),
                        onTap: () {
                          Navigator.of(context)
                              .pushNamed('/ledger/${summary.clientId}');
                        },
                      ),
                    );
                  },
                ),
    );
  }
}
