import 'package:isar/isar.dart';

part 'invoice_item_model.g.dart';

@collection
class InvoiceItemModel {
  Id id = Isar.autoIncrement;

  /// Unique line item identifier (UUID).
  @Index(unique: true)
  late String lineItemId;

  /// Parent invoice reference.
  @Index()
  late String invoiceId;

  /// Menu item reference.
  late String menuItemId;

  /// Item details (denormalized for invoice snapshot).
  late String itemName;
  String? hsnCode;

  /// Quantity ordered.
  late double quantity;

  /// Unit of measurement.
  late String unit;

  /// Price per unit (at time of invoice).
  late double unitPrice;

  /// Total before GST: quantity × unitPrice.
  late double lineTotal;

  /// GST rate applied.
  late double gstPercent;

  /// GST amount on this line.
  late double gstAmount;

  /// CGST (half of GST for intra-state).
  late double cgstAmount;

  /// SGST (half of GST for intra-state).
  late double sgstAmount;

  /// IGST (full GST for inter-state).
  late double igstAmount;

  /// Line total including GST.
  late double totalWithGst;

  /// Discount on this line item.
  late double discountAmount;

  /// Sort order within invoice.
  late int sortOrder;

  /// Timestamps.
  late DateTime createdAt;

  /// Sync metadata.
  @Enumerated(EnumType.name)
  late SyncStatusEnum syncStatus;
  String? firestoreId;
}

enum SyncStatusEnum { synced, pendingSync, syncFailed, conflicted }
