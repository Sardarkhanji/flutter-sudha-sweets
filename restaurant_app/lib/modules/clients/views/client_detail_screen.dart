import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/extensions/number_extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../database/models/client_model.dart';
import '../../../database/models/invoice_model.dart';
import '../../../database/models/ledger_entry_model.dart';
import '../repository/client_repository.dart';
import '../../invoice/repository/invoice_repository.dart';
import '../../ledger/repository/ledger_repository.dart';
import '../../../core/theme/app_colors.dart';

/// Provider that fetches a single client by ID.
final clientDetailProvider = FutureProvider.family<ClientModel?, String>((ref, clientId) {
  return ref.watch(clientRepositoryProvider).getById(clientId);
});

/// Provider that fetches invoices for a client.
final clientInvoicesProvider = FutureProvider.family<List<InvoiceModel>, String>((ref, clientId) {
  return ref.watch(invoiceRepositoryProvider).getByClient(clientId);
});

/// Provider that fetches ledger entries for a client.
final clientLedgerEntriesProvider = FutureProvider.family<List<LedgerEntryModel>, String>((ref, clientId) {
  return ref.watch(ledgerRepositoryProvider).getByClient(clientId);
});

class ClientDetailScreen extends ConsumerWidget {
  const ClientDetailScreen({required this.clientId, super.key});
  final String clientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clientAsync = ref.watch(clientDetailProvider(clientId));
    final invoicesAsync = ref.watch(clientInvoicesProvider(clientId));
    final ledgerAsync = ref.watch(clientLedgerEntriesProvider(clientId));

    return clientAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Client Details')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Client Details')),
        body: Center(child: Text('Error: \$e')),
      ),
      data: (client) {
        if (client == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Client Details')),
            body: const Center(child: Text('Client not found')),
          );
        }
        return Scaffold(
          appBar: AppBar(title: Text(client.name)),
          body: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(clientDetailProvider(clientId));
              ref.invalidate(clientInvoicesProvider(clientId));
              ref.invalidate(clientLedgerEntriesProvider(clientId));
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: client.clientType == ClientTypeEnum.government
                                ? context.colorScheme.tertiaryContainer
                                : context.colorScheme.primaryContainer,
                            child: Icon(
                              client.clientType == ClientTypeEnum.government ? Icons.account_balance : Icons.person,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(client.name, style: context.textTheme.titleLarge),
                              Text(client.clientType == ClientTypeEnum.government ? 'Government' : 'Private', style: context.textTheme.bodySmall),
                            ],
                          )),
                        ]),
                        const Divider(height: 24),
                        if (client.phone != null) _infoRow(context, Icons.phone, client.phone!),
                        if (client.email != null) _infoRow(context, Icons.email, client.email!),
                        if (client.address != null) _infoRow(context, Icons.location_on, client.address!),
                        if (client.departmentName != null) _infoRow(context, Icons.domain, client.departmentName!),
                        if (client.notes != null) _infoRow(context, Icons.notes, client.notes!),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Financial Summary', style: context.textTheme.titleMedium),
                        const SizedBox(height: 12),
                        Row(children: [
                          _statCard(context, 'Total Billed', client.totalBilled.toCurrency, context.colorScheme.primary),
                          const SizedBox(width: 12),
                          _statCard(context, 'Total Paid', client.totalPaid.toCurrency, AppColors.credit),
                          const SizedBox(width: 12),
                          _statCard(context, 'Outstanding', client.outstandingBalance.toCurrency,
                              client.outstandingBalance > 0 ? AppColors.debit : AppColors.credit),
                        ]),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Text('Invoices', style: context.textTheme.titleMedium),
                          TextButton(onPressed: () => context.push('/ledger/\$clientId'), child: const Text('View Ledger')),
                        ]),
                        const SizedBox(height: 8),
                        invoicesAsync.when(
                          loading: () => const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator())),
                          error: (e, _) => Text('Error loading invoices: \$e'),
                          data: (invoices) {
                            if (invoices.isEmpty) return const Text('No invoices yet');
                            return Column(
                              children: invoices.take(10).map((inv) => ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(inv.invoiceNumber, style: context.textTheme.bodyMedium),
                                subtitle: Text(Formatters.date(inv.invoiceDate)),
                                trailing: Text(inv.totalAmount.toCurrency,
                                    style: context.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                                onTap: () => context.push('/invoices/${inv.invoiceId}'),
                              )).toList(),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Recent Ledger Entries', style: context.textTheme.titleMedium),
                        const SizedBox(height: 8),
                        ledgerAsync.when(
                          loading: () => const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator())),
                          error: (e, _) => Text('Error loading ledger: \$e'),
                          data: (entries) {
                            if (entries.isEmpty) return const Text('No ledger entries yet');
                            return Column(
                              children: entries.take(10).map((entry) {
                                final isDebit = entry.entryType == LedgerEntryTypeEnum.debit;
                                return ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(entry.description, style: context.textTheme.bodyMedium),
                                  subtitle: Text(Formatters.date(entry.entryDate)),
                                  trailing: Text(
                                    '${isDebit ? "+" : "-"} ${entry.amount.toCurrency}',
                                    style: context.textTheme.bodyMedium?.copyWith(
                                      color: isDebit ? AppColors.debit : AppColors.credit,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                );
                              }).toList(),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _infoRow(BuildContext context, IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Icon(icon, size: 18, color: context.colorScheme.onSurfaceVariant),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: context.textTheme.bodyMedium)),
      ]),
    );
  }

  Widget _statCard(BuildContext context, String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(children: [
          Text(label, style: context.textTheme.labelSmall),
          const SizedBox(height: 4),
          Text(value, style: context.textTheme.titleSmall?.copyWith(color: color, fontWeight: FontWeight.bold)),
        ]),
      ),
    );
  }
}
