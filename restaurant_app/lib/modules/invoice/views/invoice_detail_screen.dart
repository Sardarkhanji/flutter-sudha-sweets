import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/extensions/number_extensions.dart';
import '../services/invoice_pdf_service.dart';

/// Invoice detail screen with PDF/Share/Print actions.
class InvoiceDetailScreen extends ConsumerWidget {
  const InvoiceDetailScreen({required this.invoiceId, super.key});

  final String invoiceId;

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
              context.showInfoSnackBar('Generating PDF...');
              // In production: fetch invoice, generate PDF, share
            },
          ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share via WhatsApp',
            onPressed: () {
              // WhatsApp share implementation
            },
          ),
          IconButton(
            icon: const Icon(Icons.print),
            tooltip: 'Print',
            onPressed: () {
              // Bluetooth / network printer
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
      body: Center(
        child: Text(
          'Invoice: $invoiceId\n\nImplement with full invoice data provider',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
