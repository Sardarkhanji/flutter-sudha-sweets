import 'package:isar/isar.dart';

part 'invoice_model.g.dart';

@collection
class InvoiceModel {
  Id id = Isar.autoIncrement;

  /// Unique invoice identifier (UUID).
  @Index(unique: true)
  late String invoiceId;

  /// Human-readable invoice number: INV-202603-0001.
  @Index(unique: true)
  late String invoiceNumber;

  /// Reference to client.
  @Index()
  late String clientId;
  late String clientName; // Denormalized for display.

  /// Invoice type: 'gst' or 'nonGst'.
  @Enumerated(EnumType.name)
  late InvoiceTypeEnum invoiceType;

  /// GST type: 'intraState' or 'interState'.
  @Enumerated(EnumType.name)
  late GstTypeEnum gstType;

  /// Status.
  @Index()
  @Enumerated(EnumType.name)
  late InvoiceStatusEnum status;

  /// Date fields.
  @Index()
  late DateTime invoiceDate;
  DateTime? dueDate;

  // ── Amount Breakdown ────────────────────────────────────────────────

  /// Sum of all item prices × quantities (before GST).
  late double subtotal;

  /// Total CGST amount.
  late double cgstAmount;

  /// Total SGST amount.
  late double sgstAmount;

  /// Total IGST amount.
  late double igstAmount;

  /// Total discount applied.
  late double discountAmount;

  /// Grand total (subtotal + GST - discount).
  late double totalAmount;

  /// Amount paid so far.
  late double paidAmount;

  /// Outstanding: totalAmount - paidAmount.
  late double balanceDue;

  // ── Additional Fields ───────────────────────────────────────────────

  /// Notes / terms.
  String? notes;
  String? termsAndConditions;

  /// Created by (user ID).
  late String createdBy;

  /// Timestamps.
  late DateTime createdAt;
  late DateTime updatedAt;

  /// Sync metadata.
  @Index()
  @Enumerated(EnumType.name)
  late SyncStatusEnum syncStatus;
  String? firestoreId;
}

enum InvoiceTypeEnum { gst, nonGst }
enum GstTypeEnum { intraState, interState }
enum InvoiceStatusEnum { draft, issued, partiallyPaid, paid, cancelled, overdue }
enum SyncStatusEnum { synced, pendingSync, syncFailed, conflicted }
