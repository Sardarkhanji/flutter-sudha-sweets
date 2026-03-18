/// All enumerations used across the application.

/// User roles for role-based access control.
enum UserRole {
  owner('Owner'),
  accountant('Accountant'),
  staff('Staff');

  const UserRole(this.label);
  final String label;
}

/// Invoice types.
enum InvoiceType {
  gst('GST Invoice'),
  nonGst('Non-GST Invoice');

  const InvoiceType(this.label);
  final String label;
}

/// Invoice status.
enum InvoiceStatus {
  draft('Draft'),
  issued('Issued'),
  partiallyPaid('Partially Paid'),
  paid('Paid'),
  cancelled('Cancelled'),
  overdue('Overdue');

  const InvoiceStatus(this.label);
  final String label;
}

/// Payment methods.
enum PaymentMethod {
  cash('Cash'),
  upi('UPI'),
  bankTransfer('Bank Transfer'),
  card('Card'),
  credit('Credit');

  const PaymentMethod(this.label);
  final String label;
}

/// Payment status.
enum PaymentStatus {
  pending('Pending'),
  completed('Completed'),
  failed('Failed'),
  refunded('Refunded');

  const PaymentStatus(this.label);
  final String label;
}

/// Client types.
enum ClientType {
  private_('Private'),
  government('Government Department');

  const ClientType(this.label);
  final String label;
}

/// Ledger entry types.
enum LedgerEntryType {
  debit('Debit'),
  credit('Credit');

  const LedgerEntryType(this.label);
  final String label;
}

/// Ledger transaction source.
enum LedgerTransactionSource {
  invoice('Invoice'),
  payment('Payment'),
  creditNote('Credit Note'),
  adjustment('Manual Adjustment');

  const LedgerTransactionSource(this.label);
  final String label;
}

/// GST type for inter/intra state.
enum GstType {
  intraState('Intra-State (CGST + SGST)'),
  interState('Inter-State (IGST)');

  const GstType(this.label);
  final String label;
}

/// Sync status for offline-first engine.
enum SyncStatus {
  synced('Synced'),
  pendingSync('Pending Sync'),
  syncFailed('Sync Failed'),
  conflicted('Conflicted');

  const SyncStatus(this.label);
  final String label;
}

/// Sync operation types.
enum SyncOperation {
  create('Create'),
  update('Update'),
  delete('Delete');

  const SyncOperation(this.label);
  final String label;
}

/// Menu item categories.
enum MenuCategory {
  mainCourse('Main Course'),
  starter('Starter'),
  bread('Bread'),
  rice('Rice'),
  dessert('Dessert'),
  beverage('Beverage'),
  combo('Combo'),
  other('Other');

  const MenuCategory(this.label);
  final String label;
}

/// Report types.
enum ReportType {
  clientLedger('Client Ledger'),
  monthlySales('Monthly Sales'),
  gstSummary('GST Summary'),
  outstandingPayments('Outstanding Payments'),
  departmentBilling('Department-wise Billing'),
  itemSales('Item-wise Sales');

  const ReportType(this.label);
  final String label;
}
