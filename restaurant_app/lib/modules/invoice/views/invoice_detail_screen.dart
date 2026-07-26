import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/extensions/number_extensions.dart';
import '../../../core/utils/pdf_utils.dart';
import '../../../database/models/invoice_item_model.dart';
import '../../../database/models/invoice_model.dart';
import '../repository/invoice_repository.dart';
import '../services/invoice_pdf_service.dart';

/// Invoice detail screen with PDF/Share/Print actions.
class InvoiceDetailScreen extends ConsumerWidget {
  const InvoiceDetailScreen({required this.invoiceId, super.key});

  final String invoiceId;

  Future<_InvoiceDetailData?> _loadInvoice(WidgetRef ref) async {
    final repo = ref.read(invoiceRepositoryProvider);
    final invoice = await repo.getById(invoiceId);
    if (invoice == null) return null;
    final items = await repo.getInvoiceItems(invoiceId);
    return _InvoiceDetailData(invoice: invoice, items: items);
  }

  Future<Uint8List?> _loadLogo() async {
    try {
      final data = await rootBundle.load('assets/images/logo.png');
      return data.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Future<void> _sharePdf(WidgetRef ref, BuildContext context) async {
    final data = await _loadInvoice(ref);
    if (data == null) {
      context.showErrorSnackBar('Invoice not found');
      return;
    }
    final logoBytes = await _loadLogo();
    final bytes = await InvoicePdfService.generateInvoicePdf(
      invoice: data.invoice,
      items: data.items,
      logoBytes: logoBytes,
    );
    await PdfUtils.sharePdf(bytes, '${data.invoice.invoiceNumber}.pdf');
  }

  Future<void> _printPdf(WidgetRef ref, BuildContext context) async {
    final data = await _loadInvoice(ref);
    if (data == null) {
      context.showErrorSnackBar('Invoice not found');
      return;
    }
    final logoBytes = await _loadLogo();
    final bytes = await InvoicePdfService.generateInvoicePdf(
      invoice: data.invoice,
      items: data.items,
      logoBytes: logoBytes,
    );
    await PdfUtils.printPdf(bytes);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Invoice Detail'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'Generate PDF',
            onPressed: () async {
              await _sharePdf(ref, context);
            },
          ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share via WhatsApp',
            onPressed: () async {
              await _sharePdf(ref, context);
            },
          ),
          IconButton(
            icon: const Icon(Icons.print),
            tooltip: 'Print',
            onPressed: () async {
              await _printPdf(ref, context);
            },
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'cancel':
                  // Cancel invoice
                  break;
                case 'duplicate':
                  // Duplicate invoice
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
              const PopupMenuItem(value: 'cancel',
                child: Text('Cancel Invoice', style: TextStyle(color: Colors.red))),
            ],
          ),
        ],
      ),
      body: FutureBuilder<_InvoiceDetailData?>(
        future: _loadInvoice(ref),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data;
          if (data == null) {
            return const Center(child: Text('Invoice not found'));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  title: Text(data.invoice.invoiceNumber),
                  subtitle: Text(data.invoice.clientName),
                  trailing: Text(data.invoice.totalAmount.toCurrency),
                ),
              ),
              const SizedBox(height: 8),
              ...data.items.map(
                (item) => Card(
                  child: ListTile(
                    title: Text(item.itemName),
                    subtitle: Text('${item.quantity} ${item.unit} × ${item.unitPrice.toCurrency}'),
                    trailing: Text(item.lineTotal.toCurrency),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _InvoiceDetailData {
  const _InvoiceDetailData({required this.invoice, required this.items});

  final InvoiceModel invoice;
  final List<InvoiceItemModel> items;
}
