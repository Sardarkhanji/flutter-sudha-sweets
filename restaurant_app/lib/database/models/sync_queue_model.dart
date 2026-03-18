import 'package:isar/isar.dart';

part 'sync_queue_model.g.dart';

/// Tracks all local changes that need to be synced to Firebase.
/// The sync engine processes this queue in order.
@collection
class SyncQueueModel {
  Id id = Isar.autoIncrement;

  /// Which collection was modified.
  @Index()
  late String collectionName;

  /// The document's local ID.
  late String documentId;

  /// Operation type: 'create', 'update', 'delete'.
  @Enumerated(EnumType.name)
  late SyncOperationEnum operation;

  /// JSON snapshot of the data at time of change.
  late String dataJson;

  /// Number of sync attempts.
  late int retryCount;

  /// Last error message (if failed).
  String? lastError;

  /// Status.
  @Index()
  @Enumerated(EnumType.name)
  late SyncQueueStatusEnum status;

  /// Priority (lower = higher priority).
  @Index()
  late int priority;

  /// Timestamps.
  @Index()
  late DateTime createdAt;
  DateTime? lastAttemptAt;
  DateTime? syncedAt;
}

enum SyncOperationEnum { create, update, delete }
enum SyncQueueStatusEnum { pending, processing, completed, failed, cancelled }
