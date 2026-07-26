import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/extensions/number_extensions.dart';
import '../../../core/utils/pdf_utils.dart';
import '../../../database/models/invoice_model.dart';
import '../../../database/models/menu_item_model.dart';
import '../../menu/viewmodel/menu_viewmodel.dart';
import '../../clients/viewmodel/client_viewmodel.dart';
import '../services/invoice_pdf_service.dart';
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

  Future<Uint8List?> _loadLogo() async {
    try {
      final data = await rootBundle.load('assets/images/logo.png');
      return data.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  void _addSelectedItem() {
    if (_selectedMenuItem == null) {
      context.showErrorSnackBar('Please select a menu item first');
      return;
    }
    final qty = double.tryParse(_qtyController.text);
    if (qty == null || qty <= 0) {
      context.showErrorSnackBar('Enter a valid quantity greater than zero');
      return;
    }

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

  Future<void> _handleCreateInvoice(CreateInvoiceViewModel vm) async {
    final createdId = await vm.submitInvoice('current_user');
    if (createdId == null || !mounted) {
      final error = ref.read(createInvoiceViewModelProvider).error;
      if (error != null && error.isNotEmpty) {
        context.showErrorSnackBar(error);
      }
      return;
    }

    final repo = ref.read(invoiceRepositoryProvider);
    final invoice = await repo.getById(createdId);
    final items = await repo.getInvoiceItems(createdId);

    if (invoice == null || items.isEmpty) {
      if (!mounted) return;
      context.showSuccessSnackBar('Invoice created!');
      context.pop();
      return;
    }

    final logoBytes = await _loadLogo();
    final pdfBytes = await InvoicePdfService.generateInvoicePdf(
      invoice: invoice,
      items: items,
      logoBytes: logoBytes,
    );

    final filename = '${invoice.invoiceNumber}.pdf';
    String? savedPath;
    try {
      savedPath = await PdfUtils.savePdfToFile(pdfBytes, filename);
    } catch (e) {
      if (mounted) {
        context.showErrorSnackBar('PDF save failed: $e');
      }
    }

    // Refresh providers so dashboard / lists reflect the new invoice.
    ref.invalidate(invoiceListViewModelProvider);

    if (!mounted) return;
    context.showSuccessSnackBar(
      savedPath != null
          ? 'Invoice saved: $savedPath'
          : 'Invoice created and PDF generated!',
    );

    final shareOnWhatsApp = await showModalBottomSheet<bool>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Invoice Ready',
                  style: sheetContext.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text('PDF: ${invoice.invoiceNumber}.pdf'),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                  icon: const Icon(Icons.share),
                  label: const Text('Share PDF (WhatsApp)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => Navigator.of(sheetContext).pop(false),
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (shareOnWhatsApp == true) {
      await PdfUtils.sharePdf(pdfBytes, '${invoice.invoiceNumber}.pdf');
    }

    if (mounted) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final invoiceState = ref.watch(createInvoiceViewModelProvider);
    final menuState = ref.watch(menuViewModelProvider);
    final clientState = ref.watch(clientViewModelProvider);
    final vm = ref.read(createInvoiceViewModelProvider.notifier);
    final canSubmit = !invoiceState.isSubmitting &&
      invoiceState.clientId != null &&
      invoiceState.items.isNotEmpty;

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

                  const SizedBox(height: 8),

                  // ── Add Items ─────────────────────────────────────
                  Text('Add Items', style: context.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isNarrow = constraints.maxWidth < 430;

                      final itemDropdown = DropdownButtonFormField<MenuItemModel>(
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
                      );

                      final qtyField = TextFormField(
                        controller: _qtyController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Qty',
                          isDense: true,
                        ),
                      );

                      final addButton = SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: _addSelectedItem,
                          icon: const Icon(Icons.add),
                          label: const Text('Add'),
                        ),
                      );

                      if (isNarrow) {
                        return Column(
                          children: [
                            itemDropdown,
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(child: qtyField),
                                const SizedBox(width: 8),
                                addButton,
                              ],
                            ),
                          ],
                        );
                      }

                      return Row(
                        children: [
                          Expanded(flex: 3, child: itemDropdown),
                          const SizedBox(width: 8),
                          Expanded(child: qtyField),
                          const SizedBox(width: 8),
                          addButton,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),

                  // ── Item List ─────────────────────────────────────
                  if (invoiceState.items.isNotEmpty) ...[
                    Card(
                      child: Column(
                        children: [
                          ...invoiceState.items.asMap().entries.map((entry) {
                            final i = entry.key;
                            final item = entry.value;
                            final lineTotal = item.quantity * item.unitPrice;
                            return ListTile(
                              dense: true,
                              title: Text(
                                item.itemName,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                'Qty: ${item.quantity} ${item.unit} • ₹${item.unitPrice.toStringAsFixed(2)} each',
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: SizedBox(
                                width: 120,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        lineTotal.toCurrency,
                                        textAlign: TextAlign.right,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.close, size: 18),
                                      onPressed: () => vm.removeItem(i),
                                    ),
                                  ],
                                ),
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
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      const Text('Discount: '),
                      Expanded(
                        child: TextField(
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            isDense: true,
                            prefixText: 'Rs. ',
                            hintText: '0',
                          ),
                          onChanged: (v) {
                            final amt = double.tryParse(v.trim()) ?? 0;
                            vm.setDiscount(amt);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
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
                    onPressed: canSubmit
                        ? () => _handleCreateInvoice(vm)
                        : null,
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
