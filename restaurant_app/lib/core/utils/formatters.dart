import 'package:intl/intl.dart';

/// Formatting utilities for display values.
class Formatters {
  const Formatters._();

  /// Format amount as Indian currency: ₹1,23,456.78
  static String currency(double amount) {
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );
    return formatter.format(amount);
  }

  /// Format amount without symbol: 1,23,456.78
  static String currencyValue(double amount) {
    final formatter = NumberFormat('#,##,##0.00', 'en_IN');
    return formatter.format(amount);
  }

  /// Format date as dd/MM/yyyy.
  static String date(DateTime dt) => DateFormat('dd/MM/yyyy').format(dt);

  /// Format date as dd MMM yyyy.
  static String invoiceDate(DateTime dt) => DateFormat('dd MMM yyyy').format(dt);

  /// Format date and time.
  static String dateTime(DateTime dt) =>
      DateFormat('dd/MM/yyyy HH:mm').format(dt);

  /// Generate invoice number: INV-202603-0001
  static String invoiceNumber(int sequence, {DateTime? date}) {
    final d = date ?? DateTime.now();
    final year = d.year.toString();
    final month = d.month.toString().padLeft(2, '0');
    final seq = sequence.toString().padLeft(4, '0');
    return 'INV-$year$month-$seq';
  }

  /// Generate payment reference: PAY-202603-0001
  static String paymentReference(int sequence, {DateTime? date}) {
    final d = date ?? DateTime.now();
    final year = d.year.toString();
    final month = d.month.toString().padLeft(2, '0');
    final seq = sequence.toString().padLeft(4, '0');
    return 'PAY-$year$month-$seq';
  }

  /// Format phone number: +91 98765 43210
  static String phoneNumber(String phone) {
    final cleaned = phone.replaceAll(RegExp(r'[^\d]'), '');
    if (cleaned.length == 10) {
      return '+91 ${cleaned.substring(0, 5)} ${cleaned.substring(5)}';
    }
    return phone;
  }

  /// Format percentage: 5.00%
  static String percentage(double value) => '${value.toStringAsFixed(2)}%';

  /// Format GST breakdown for display.
  static String gstBreakdown({
    required double baseAmount,
    required double gstPercent,
    required bool isInterState,
  }) {
    if (isInterState) {
      final igst = baseAmount * gstPercent / 100;
      return 'IGST @${percentage(gstPercent)}: ${currency(igst)}';
    } else {
      final halfRate = gstPercent / 2;
      final halfTax = baseAmount * halfRate / 100;
      return 'CGST @${percentage(halfRate)}: ${currency(halfTax)}\n'
          'SGST @${percentage(halfRate)}: ${currency(halfTax)}';
    }
  }

  /// Words representation of amount (for invoices).
  static String amountInWords(double amount) {
    // Simplified — production should use a proper library
    final rupees = amount.floor();
    final paise = ((amount - rupees) * 100).round();

    final rupeesWords = _numberToWords(rupees);
    if (paise > 0) {
      return '$rupeesWords Rupees and ${_numberToWords(paise)} Paise Only';
    }
    return '$rupeesWords Rupees Only';
  }

  static String _numberToWords(int number) {
    if (number == 0) return 'Zero';

    const ones = [
      '', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight',
      'Nine', 'Ten', 'Eleven', 'Twelve', 'Thirteen', 'Fourteen', 'Fifteen',
      'Sixteen', 'Seventeen', 'Eighteen', 'Nineteen',
    ];
    const tens = [
      '', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy',
      'Eighty', 'Ninety',
    ];

    if (number < 20) return ones[number];
    if (number < 100) {
      return '${tens[number ~/ 10]} ${ones[number % 10]}'.trim();
    }
    if (number < 1000) {
      return '${ones[number ~/ 100]} Hundred ${_numberToWords(number % 100)}'
          .trim();
    }
    if (number < 100000) {
      return '${_numberToWords(number ~/ 1000)} Thousand '
              '${_numberToWords(number % 1000)}'
          .trim();
    }
    if (number < 10000000) {
      return '${_numberToWords(number ~/ 100000)} Lakh '
              '${_numberToWords(number % 100000)}'
          .trim();
    }
    return '${_numberToWords(number ~/ 10000000)} Crore '
            '${_numberToWords(number % 10000000)}'
        .trim();
  }
}
