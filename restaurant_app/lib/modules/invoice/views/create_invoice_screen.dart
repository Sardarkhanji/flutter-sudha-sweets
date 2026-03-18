import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/extensions/number_extensions.dart';
import '../../../database/models/invoice_model.dart';
import '../../../database/models/menu_item_model.dart';
import '../../menu/viewmodel/menu_viewmodel.dart';
import '../../clients/viewmodel/client_viewmodel.dart';
import '../viewmodel/invoice_viewmodel.dart';
import '../repository/invoice_repository.dart';

/// Full invoice creation screen with item dropdown selection.
class CreateInvoiceScreen extends ConsumerStatefulWidget {
  const CreateInvoiceScreen({super.key});

  @override
  ConsumerState<CreateInvoiceScreen> createState() => _CreateInvoiceScreenState();
}

class _CreateInvoiceScreenState extends ConsumerState<CreateInvoiceScreen> {
  MenuItemModel? _selectedMenuItem;
  final _qtyController = TextEditingController(text: '1');

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  void _addSelectedItem() {
    if (_selectedMenuItem == null) return;
    final qty = double.tryParse(_qtyController.text) ?? 1;

    ref.read(createInvoiceViewModelProvider.notifier).addItem(
      InvoiceLineItemInput(
        menuItemId: _selectedMenuItem!.itemId,
        itemName: _selectedMenuItem!.name,
        quantity: qty,
        unitPrice: _selectedMenuItem!.price,
        gstPercent: _selectedMenuItem!.gstPercent,
        hsnCode: _selectedMenuItem!.hsnCode,
        unit: _selectedMenuItem!.unit,
      ),
    );

    setState(() {
      _selectedMenuItem = null;
      _qtyController.text = '1';
    });
  }

  @override
  Widget build(BuildContext context) {
    final invoiceState = ref.watch(createInvoiceViewModelProvider);
    final menuState = ref.watch(menuViewModelProvider);
    final clientState = ref.watch(clientViewModelProvider);
    final vm = ref.read(createInvoiceViewModelProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Create Invoice')),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Client Selection ──────────────────────────────
                  Text('Client', style: context.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: invoiceState.clientId,
                    decoration: const InputDecoration(
                      hintText: 'Select Client',
                      prefixIcon: Icon(Icons.person),
                    ),
                    items: clientState.clients
                        .map((c) => DropdownMenuItem(
                              value: c.clientId,
                              child: Text(c.name),
                            ))
                        .toList(),
                    onChanged: (id) {
                      final client =
                          clientState.clients.firstWhere((c) => c.clientId == id);
                      vm.setClient(client.clientId, client.name);
                    },
                  ),
                  const SizedBox(height: 16),

                  // ── Invoice Type ──────────────────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: SegmentedButton<InvoiceTypeEnum>(
                          segments: const [
                            ButtonSegment(
                              value: InvoiceTypeEnum.gst,
                              label: Text('GST'),
                            ),
                            ButtonSegment(
                              value: InvoiceTypeEnum.nonGst,
                              label: Text('Non-GST'),
                            ),
                          ],
                          selected: {invoiceState.invoiceType},
                          onSelectionChanged: (s) => vm.setInvoiceType(s.first),
                        ),
                      ),
                      if (invoiceState.invoiceType == InvoiceTypeEnum.gst) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: SegmentedButton<GstTypeEnum>(
                            segments: const [
                              ButtonSegment(
                                value: GstTypeEnum.intraState,
                                label: Text('CGST+SGST'),
                              ),
                              ButtonSegment(
                                value: GstTypeEnum.interState,
                                label: Text('IGST'),
                              ),
                            ],
                            selected: {invoiceState.gstType},
                            onSelectionChanged: (s) => vm.setGstType(s.first),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 24),

                  // ── Add Items ─────────────────────────────────────
                  Text('Add Items', style: context.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      // Menu item dropdown
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<MenuItemModel>(
                          value: _selectedMenuItem,
                          decoration: const InputDecoration(
                            hintText: 'Select Item',
                            prefixIcon: Icon(Icons.restaurant_menu),
                            isDense: true,
                          ),
                          items: menuState.items
                              .map((m) => DropdownMenuItem(
                                    value: m,
                                    child: Text(
                                      '${m.name} (${m.price.toCurrency})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList(),
                          onChanged: (m) => setState(() => _selectedMenuItem = m),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Quantity
                      Expanded(
                        child: TextFormField(
                          controller: _qtyController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Qty',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Add button
                      IconButton.filled(
                        onPressed: _addSelectedItem,
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ── Item List ─────────────────────────────────────
                  if (invoiceState.items.isNotEmpty) ...[
                    Card(
                      child: Column(
                        children: [
                          // Header
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: context.colorScheme.surfaceContainerHighest
                                  .withOpacity(0.3),
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(12)),
                            ),
                            child: Row(
                              children: [
                                Expanded(flex: 3, child: Text('Item',
                                    style: context.textTheme.labelMedium)),
                                Expanded(child: Text('Qty',
                                    style: context.textTheme.labelMedium,
                                    textAlign: TextAlign.center)),
                                Expanded(flex: 2, child: Text('Amount',
                                    style: context.textTheme.labelMedium,
                                    textAlign: TextAlign.right)),
                                const SizedBox(width: 40),
                              ],
                            ),
                          ),
                          // Items
                          ...invoiceState.items.asMap().entries.map((entry) {
                            final i = entry.key;
                            final item = entry.value;
                            final lineTotal = item.quantity * item.unitPrice;
                            return ListTile(
                              dense: true,
                              title: Row(
                                children: [
                                  Expanded(flex: 3, child: Text(item.itemName,
                                      style: context.textTheme.bodySmall)),
                                  Expanded(
                                    child: Text('${item.quantity.toInt()}',
                                        style: context.textTheme.bodySmall,
                                        textAlign: TextAlign.center),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(lineTotal.toCurrency,
                                        style: context.textTheme.bodySmall,
                                        textAlign: TextAlign.right),
                                  ),
                                ],
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: () => vm.removeItem(i),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // ── Totals Bar ──────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.colorScheme.surface,
              border: Border(
                top: BorderSide(color: context.colorScheme.outlineVariant),
              ),
            ),
            child: Column(
              children: [
                _TotalRow(label: 'Subtotal', amount: invoiceState.subtotal),
                if (invoiceState.cgstAmount > 0)
                  _TotalRow(label: 'CGST', amount: invoiceState.cgstAmount),
                if (invoiceState.sgstAmount > 0)
                  _TotalRow(label: 'SGST', amount: invoiceState.sgstAmount),
                if (invoiceState.igstAmount > 0)
                  _TotalRow(label: 'IGST', amount: invoiceState.igstAmount),
                if (invoiceState.discountAmount > 0)
                  _TotalRow(
                      label: 'Discount',
                      amount: -invoiceState.discountAmount),
                const Divider(),
                _TotalRow(
                  label: 'Total',
                  amount: invoiceState.totalAmount,
                  isBold: true,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: invoiceState.isSubmitting ||
                            invoiceState.items.isEmpty
                        ? null
                        : () async {
                            final id = await vm.submitInvoice('current_user');
                            if (id != null && context.mounted) {
                              context.showSuccessSnackBar('Invoice created!');
                              Navigator.of(context).pop();
                            }
                          },
                    icon: invoiceState.isSubmitting
                        ? const SizedBox(
                            width: 20, height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.check),
                    label: const Text('Create Invoice'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.amount,
    this.isBold = false,
  });

  final String label;
  final double amount;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final style = isBold
        ? context.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)
        : context.textTheme.bodyMedium;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(amount.toCurrency, style: style),
        ],
      ),
    );
  }
}
