import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/extensions/number_extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../database/models/ledger_entry_model.dart';
import '../viewmodel/ledger_viewmodel.dart';

/// Detailed ledger view for a single client — double-entry style.
class ClientLedgerScreen extends ConsumerStatefulWidget {
  const ClientLedgerScreen({required this.clientId, super.key});

  final String clientId;

  @override
  ConsumerState<ClientLedgerScreen> createState() => _ClientLedgerScreenState();
}

class _ClientLedgerScreenState extends ConsumerState<ClientLedgerScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(ledgerViewModelProvider.notifier).loadClientLedger(widget.clientId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ledgerViewModelProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Client Ledger'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: () {/* Generate ledger PDF */},
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Header row
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  color: context.colorScheme.surfaceContainerHighest.withOpacity(0.3),
                  child: Row(
                    children: [
                      Expanded(flex: 2, child: Text('Date',
                          style: context.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600))),
                      Expanded(flex: 3, child: Text('Particulars',
                          style: context.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600))),
                      Expanded(flex: 2, child: Text('Debit',
                          style: context.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600, color: AppColors.debit),
                          textAlign: TextAlign.right)),
                      Expanded(flex: 2, child: Text('Credit',
                          style: context.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600, color: AppColors.credit),
                          textAlign: TextAlign.right)),
                      Expanded(flex: 2, child: Text('Balance',
                          style: context.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
                          textAlign: TextAlign.right)),
                    ],
                  ),
                ),
                const Divider(height: 1),
                // Entries
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: state.entries.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final entry = state.entries[index];
                      return _LedgerRow(entry: entry);
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({required this.entry});

  final LedgerEntryModel entry;

  @override
  Widget build(BuildContext context) {
    final isDebit = entry.entryType == LedgerEntryTypeEnum.debit;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              Formatters.date(entry.entryDate),
              style: context.textTheme.bodySmall,
            ),
          ),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.description, style: context.textTheme.bodySmall),
                Text(entry.sourceReference,
                    style: context.textTheme.labelSmall?.copyWith(
                        color: context.colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              isDebit ? entry.amount.toCurrency : '',
              style: context.textTheme.bodySmall?.copyWith(color: AppColors.debit),
              textAlign: TextAlign.right,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              !isDebit ? entry.amount.toCurrency : '',
              style: context.textTheme.bodySmall?.copyWith(color: AppColors.credit),
              textAlign: TextAlign.right,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              entry.runningBalance.toCurrency,
              style: context.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: entry.runningBalance > 0 ? AppColors.debit : AppColors.credit,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}
