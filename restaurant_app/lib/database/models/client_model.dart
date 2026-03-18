import 'package:isar/isar.dart';

part 'client_model.g.dart';

@collection
class ClientModel {
  Id id = Isar.autoIncrement;

  /// Unique client identifier (UUID).
  @Index(unique: true)
  late String clientId;

  /// Client name (person or department).
  @Index()
  late String name;

  /// 'private' or 'government'
  @Index()
  @Enumerated(EnumType.name)
  late ClientTypeEnum clientType;

  /// Contact details.
  String? contactPerson;
  String? phone;
  String? email;
  String? address;

  /// Government department specific fields.
  String? departmentName;
  String? departmentCode;

  /// GST details.
  String? gstin;

  /// For inter-state detection.
  String? stateCode;

  /// Notes / remarks.
  String? notes;

  /// Financial summary (denormalized for quick access).
  late double totalBilled;
  late double totalPaid;
  late double outstandingBalance;

  /// Search index — lowercase name for fast search.
  @Index()
  late String searchName;

  /// Active flag.
  late bool isActive;

  /// Timestamps.
  late DateTime createdAt;
  late DateTime updatedAt;

  /// Sync metadata.
  @Index()
  @Enumerated(EnumType.name)
  late SyncStatusEnum syncStatus;
  String? firestoreId;
}

enum ClientTypeEnum { private_, government }
enum SyncStatusEnum { synced, pendingSync, syncFailed, conflicted }
