import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/utils/formatters.dart';
import '../../../core/utils/pdf_utils.dart';
import '../../../database/models/invoice_model.dart';
import '../../../database/models/invoice_item_model.dart';

/// Service to generate PDF invoices (Bill of Supply).
class InvoicePdfService {
  static const String _businessName = 'Sai Sudha Sweets';
  static const String _businessAddress = 'Nagar Nigam, Munger';
  static const String _businessEmail = 'sudhasweetsmgr@gmail.com';
  static const String _businessGstinNumber = '10AOVPS8490PIZT';
  static const String _proprietorName = 'Anil Sadhwani';

  /// Load the signature image from assets.
  static Future<Uint8List?> _loadSignature() async {
    try {
      final data = await rootBundle.load('assets/images/signature.png');
      return data.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  /// Generate a complete Bill of Supply PDF.
  static Future<Uint8List> generateInvoicePdf({
    required InvoiceModel invoice,
    required List<InvoiceItemModel> items,
    Uint8List? logoBytes,
    String? businessGstin,
    String? clientAddress,
    String? clientGstin,
  }) async {
    final doc = PdfUtils.createDocument();
    final signatureBytes = await _loadSignature();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfUtils.pageFormat,
        margin: const pw.EdgeInsets.all(40),
        header: (context) => _buildHeader(
          invoice: invoice,
          logoBytes: logoBytes,
        ),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          // Client details
          _buildClientSection(
            invoice: invoice,
            clientAddress: clientAddress,
          ),
          pw.SizedBox(height: 20),

          // Items table
          _buildItemsTable(invoice, items),

          // Large spacer — provides space for dept signatures / notes
          pw.SizedBox(height: 200),

          // Totals pushed to bottom
          _buildTotals(invoice),
          pw.SizedBox(height: 10),

          // Amount in words
          pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Text(
              'Amount in words: ${Formatters.amountInWords(invoice.totalAmount)}',
              style: pw.TextStyle(
                fontSize: 9,
                fontStyle: pw.FontStyle.italic,
              ),
            ),
          ),
          pw.SizedBox(height: 16),

          // Terms and notes
          if (invoice.notes != null && invoice.notes!.isNotEmpty) ...[
            pw.Text('Notes:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
            pw.Text(invoice.notes!, style: const pw.TextStyle(fontSize: 9)),
            pw.SizedBox(height: 10),
          ],
          if (invoice.termsAndConditions != null) ...[
            pw.Text('Terms & Conditions:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
            pw.Text(invoice.termsAndConditions!, style: const pw.TextStyle(fontSize: 9)),
          ],

          pw.SizedBox(height: 12),

          // Signature with image
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.end,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  if (signatureBytes != null)
                    pw.Container(
                      width: 120,
                      height: 50,
                      child: pw.Image(pw.MemoryImage(signatureBytes), fit: pw.BoxFit.contain),
                    ),
                  pw.Container(width: 150, height: 1, color: PdfColors.black),
                  pw.SizedBox(height: 4),
                  pw.Text(_proprietorName,
                      style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                  pw.Text('Proprietor', style: const pw.TextStyle(fontSize: 9)),
                ],
              ),
            ],
          ),

          pw.SizedBox(height: 20),

          // Composition scheme disclaimer
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey400),
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Text(
              'Composition taxable person. Not eligible to collect tax on supply',
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                fontStyle: pw.FontStyle.italic,
              ),
              textAlign: pw.TextAlign.center,
            ),
          ),
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _buildHeader({
    required InvoiceModel invoice,
    Uint8List? logoBytes,
  }) {
    final logoWidget = logoBytes != null
        ? pw.Column(
            children: [
              pw.Container(
                width: 64,
                height: 64,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300),
                ),
                child: pw.Image(pw.MemoryImage(logoBytes), fit: pw.BoxFit.contain),
              ),
              pw.SizedBox(height: 2),
              pw.Text('EST 1994', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
            ],
          )
        : pw.Column(
            children: [
              pw.SizedBox(width: 64, height: 64),
              pw.SizedBox(height: 2),
              pw.Text('EST 1994', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
            ],
          );

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // BILL OF SUPPLY title
        pw.Center(
          child: pw.Text(
            'BILL OF SUPPLY',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            logoWidget,
            pw.SizedBox(width: 12),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(_businessName,
                    style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                pw.Text(_businessAddress, style: const pw.TextStyle(fontSize: 9)),
                pw.Text('Email: $_businessEmail', style: const pw.TextStyle(fontSize: 9)),
                pw.Text('GSTIN: $_businessGstinNumber',
                    style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                pw.Text('Supply: Packed Food Items', style: const pw.TextStyle(fontSize: 9)),
              ],
            ),
            pw.Spacer(),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text('No: ${invoice.invoiceNumber}',
                    style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                pw.Text('Date: ${Formatters.invoiceDate(invoice.invoiceDate)}',
                    style: const pw.TextStyle(fontSize: 9)),
                if (invoice.dueDate != null)
                  pw.Text('Due: ${Formatters.invoiceDate(invoice.dueDate!)}',
                      style: const pw.TextStyle(fontSize: 9)),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 10),
        pw.Divider(thickness: 2),
      ],
    );
  }

  static pw.Widget _buildClientSection({
    required InvoiceModel invoice,
    String? clientAddress,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('Bill To:', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
          pw.Text(invoice.clientName, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
          if (clientAddress != null)
            pw.Text(clientAddress, style: const pw.TextStyle(fontSize: 9)),
        ],
      ),
    );
  }

  static pw.Widget _buildItemsTable(
    InvoiceModel invoice,
    List<InvoiceItemModel> items,
  ) {
    final headers = ['#', 'Item', 'Qty', 'Rate', 'Amount'];

    final rows = items.asMap().entries.map((entry) {
      final i = entry.key;
      final item = entry.value;
      final lineTotal = item.quantity * item.unitPrice;
      return [
        '${i + 1}',
        item.itemName,
        '${item.quantity.toInt()} ${item.unit}',
        'Rs. ${item.unitPrice.toStringAsFixed(2)}',
        'Rs. ${lineTotal.toStringAsFixed(2)}',
      ];
    }).toList();

    return PdfUtils.buildItemsTable(headers: headers, rows: rows);
  }

  static pw.Widget _buildTotals(InvoiceModel invoice) {
    return PdfUtils.buildTotals(
      subtotal: invoice.subtotal,
      discount: invoice.discountAmount,
      total: invoice.totalAmount,
      amountInWords: Formatters.amountInWords(invoice.totalAmount),
    );
  }

  static pw.Widget _buildFooter(pw.Context context) {
    return pw.Container(
      alignment: pw.Alignment.centerRight,
      margin: const pw.EdgeInsets.only(top: 10),
      child: pw.Text(
        'Page ${context.pageNumber} of ${context.pagesCount} • $_businessName',
        style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500),
      ),
    );
  }
}
