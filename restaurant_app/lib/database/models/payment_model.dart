import 'package:isar/isar.dart';

part 'payment_model.g.dart';

@collection
class PaymentModel {
  Id id = Isar.autoIncrement;

  /// Unique payment identifier (UUID).
  @Index(unique: true)
  late String paymentId;

  /// Human-readable payment reference: PAY-202603-0001.
  @Index(unique: true)
  late String paymentReference;

  /// Reference to the invoice being paid.
  @Index()
  late String invoiceId;
  late String invoiceNumber; // Denormalized.

  /// Reference to the client.
  @Index()
  late String clientId;
  late String clientName; // Denormalized.

  /// Payment amount.
  late double amount;

  /// Payment method.
  @Enumerated(EnumType.name)
  late PaymentMethodEnum paymentMethod;

  /// Payment status.
  @Index()
  @Enumerated(EnumType.name)
  late PaymentStatusEnum status;

  /// Transaction reference (UPI ID, cheque number, etc.).
  String? transactionReference;

  /// Payment date.
  @Index()
  late DateTime paymentDate;

  /// Notes.
  String? notes;

  /// Recorded by (user ID).
  late String recordedBy;

  /// Timestamps.
  late DateTime createdAt;
  late DateTime updatedAt;

  /// Sync metadata.
  @Index()
  @Enumerated(EnumType.name)
  late SyncStatusEnum syncStatus;
  String? firestoreId;
}

enum PaymentMethodEnum { cash, upi, bankTransfer, card, credit }
enum PaymentStatusEnum { pending, completed, failed, refunded }
enum SyncStatusEnum { synced, pendingSync, syncFailed, conflicted }
