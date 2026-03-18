import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/utils/formatters.dart';
import '../../../core/utils/pdf_utils.dart';
import '../../../database/models/invoice_model.dart';
import '../../../database/models/invoice_item_model.dart';

/// Service to generate PDF invoices.
class InvoicePdfService {
  /// Generate a complete GST invoice PDF.
  static Future<Uint8List> generateInvoicePdf({
    required InvoiceModel invoice,
    required List<InvoiceItemModel> items,
    String? businessName,
    String? businessAddress,
    String? businessGstin,
    String? clientAddress,
    String? clientGstin,
  }) async {
    final doc = PdfUtils.createDocument();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfUtils.pageFormat,
        margin: const pw.EdgeInsets.all(40),
        header: (context) => _buildHeader(
          invoice: invoice,
          businessName: businessName ?? 'Restaurant Name',
          businessAddress: businessAddress ?? '',
          businessGstin: businessGstin,
        ),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          // Client details
          _buildClientSection(
            invoice: invoice,
            clientAddress: clientAddress,
            clientGstin: clientGstin,
          ),
          pw.SizedBox(height: 20),

          // Items table
          _buildItemsTable(invoice, items),
          pw.SizedBox(height: 20),

          // Totals
          _buildTotals(invoice),
          pw.SizedBox(height: 20),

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
          pw.SizedBox(height: 20),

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

          // Signature
          pw.SizedBox(height: 40),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.end,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Container(width: 150, height: 1, color: PdfColors.black),
                  pw.SizedBox(height: 4),
                  pw.Text('Authorized Signatory', style: const pw.TextStyle(fontSize: 9)),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _buildHeader({
    required InvoiceModel invoice,
    required String businessName,
    required String businessAddress,
    String? businessGstin,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(businessName,
                    style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                if (businessAddress.isNotEmpty)
                  pw.Text(businessAddress, style: const pw.TextStyle(fontSize: 9)),
                if (businessGstin != null)
                  pw.Text('GSTIN: $businessGstin',
                      style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  invoice.invoiceType == InvoiceTypeEnum.gst ? 'TAX INVOICE' : 'INVOICE',
                  style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                ),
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
    String? clientGstin,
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
          if (clientGstin != null)
            pw.Text('GSTIN: $clientGstin', style: const pw.TextStyle(fontSize: 9)),
        ],
      ),
    );
  }

  static pw.Widget _buildItemsTable(
    InvoiceModel invoice,
    List<InvoiceItemModel> items,
  ) {
    final isGst = invoice.invoiceType == InvoiceTypeEnum.gst;
    final isIntraState = invoice.gstType == GstTypeEnum.intraState;

    final headers = [
      '#',
      'Item',
      'HSN',
      'Qty',
      'Rate',
      'Amount',
      if (isGst && isIntraState) ...[
        'CGST',
        'SGST',
      ],
      if (isGst && !isIntraState) 'IGST',
      'Total',
    ];

    final rows = items.asMap().entries.map((entry) {
      final i = entry.key;
      final item = entry.value;
      return [
        '${i + 1}',
        item.itemName,
        item.hsnCode ?? '-',
        '${item.quantity.toInt()} ${item.unit}',
        '₹${item.unitPrice.toStringAsFixed(2)}',
        '₹${item.lineTotal.toStringAsFixed(2)}',
        if (isGst && isIntraState) ...[
          '₹${item.cgstAmount.toStringAsFixed(2)}\n(${(item.gstPercent / 2).toStringAsFixed(1)}%)',
          '₹${item.sgstAmount.toStringAsFixed(2)}\n(${(item.gstPercent / 2).toStringAsFixed(1)}%)',
        ],
        if (isGst && !isIntraState)
          '₹${item.igstAmount.toStringAsFixed(2)}\n(${item.gstPercent.toStringAsFixed(1)}%)',
        '₹${item.totalWithGst.toStringAsFixed(2)}',
      ];
    }).toList();

    return PdfUtils.buildItemsTable(headers: headers, rows: rows);
  }

  static pw.Widget _buildTotals(InvoiceModel invoice) {
    return PdfUtils.buildTotals(
      subtotal: invoice.subtotal,
      cgst: invoice.cgstAmount > 0 ? invoice.cgstAmount : null,
      sgst: invoice.sgstAmount > 0 ? invoice.sgstAmount : null,
      igst: invoice.igstAmount > 0 ? invoice.igstAmount : null,
      total: invoice.totalAmount,
      amountInWords: Formatters.amountInWords(invoice.totalAmount),
    );
  }

  static pw.Widget _buildFooter(pw.Context context) {
    return pw.Container(
      alignment: pw.Alignment.centerRight,
      margin: const pw.EdgeInsets.only(top: 10),
      child: pw.Text(
        'Page ${context.pageNumber} of ${context.pagesCount}',
        style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500),
      ),
    );
  }
}
