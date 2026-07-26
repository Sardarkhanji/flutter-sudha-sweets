import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:logger/logger.dart';

import '../core/config/app_config.dart';
import '../database/database_service.dart';
import '../database/models/sync_queue_model.dart';
import 'connectivity_service.dart';
import 'conflict_resolver.dart';

/// Provides the sync engine instance.
final syncEngineProvider = Provider<SyncEngine>((ref) {
  final db = ref.watch(databaseProvider);
  final connectivity = ref.watch(connectivityServiceProvider);
  final firestoreInstance = firestore.FirebaseFirestore.instance;
  return SyncEngine(
    database: db,
    firestoreInstance: firestoreInstance,
    connectivity: connectivity,
  );
});

/// Offline-first sync engine.
///
/// Design:
/// 1. All writes go to local Isar database FIRST.
/// 2. Each local write also creates a SyncQueue entry.
/// 3. When online, the engine processes the queue in order.
/// 4. Firestore changes are pulled periodically and merged.
/// 5. Conflicts are resolved using last-write-wins + field-level merge.
class SyncEngine {
  SyncEngine({
    required this.database,
    required this.firestoreInstance,
    required this.connectivity,
  });

  final DatabaseService database;
  final firestore.FirebaseFirestore firestoreInstance;
  final ConnectivityService connectivity;
  final _logger = Logger();
  final _conflictResolver = ConflictResolver();

  Timer? _syncTimer;
  bool _isSyncing = false;
  final _syncStatusController = StreamController<SyncState>.broadcast();

  Stream<SyncState> get syncStatusStream => _syncStatusController.stream;

  // ── Lifecycle ────────────────────────────────────────────────────────

  /// Start the sync engine. Call once after authentication.
  void start() {
    _logger.i('Sync engine started');

    // Periodic sync
    _syncTimer = Timer.periodic(AppConfig.syncInterval, (_) {
      if (connectivity.isOnline && !_isSyncing) {
        processQueue();
      }
    });

    // Sync when connectivity is restored
    connectivity.onConnectivityChanged.listen((isOnline) {
      if (isOnline && !_isSyncing) {
        _logger.i('Online — triggering sync');
        processQueue();
      }
    });

    // Initial sync if online
    if (connectivity.isOnline) {
      processQueue();
    }
  }

  /// Stop the sync engine.
  void stop() {
    _syncTimer?.cancel();
    _syncTimer = null;
    _logger.i('Sync engine stopped');
  }

  // ── Queue Management ────────────────────────────────────────────────

  /// Enqueue a local change for syncing.
  Future<void> enqueue({
    required String collectionName,
    required String documentId,
    required SyncOperationEnum operation,
    required Map<String, dynamic> data,
    int priority = 5,
  }) async {
    final entry = SyncQueueModel()
      ..collectionName = collectionName
      ..documentId = documentId
      ..operation = operation
      ..dataJson = jsonEncode(data)
      ..retryCount = 0
      ..status = SyncQueueStatusEnum.pending
      ..priority = priority
      ..createdAt = DateTime.now();

    await database.writeTxn(() async {
      await database.syncQueue.put(entry);
    });

    _logger.d('Enqueued: $operation on $collectionName/$documentId');

    // Try immediate sync if online
    if (connectivity.isOnline && !_isSyncing) {
      processQueue();
    }
  }

  /// Process all pending items in the sync queue.
  Future<void> processQueue() async {
    if (_isSyncing) return;
    _isSyncing = true;
    _syncStatusController.add(SyncState.syncing);

    try {
      final pendingItems = await database.syncQueue
          .filter()
          .statusEqualTo(SyncQueueStatusEnum.pending)
          .or()
          .statusEqualTo(SyncQueueStatusEnum.failed)
          .and()
          .retryCountLessThan(AppConfig.maxSyncRetries)
          .sortByPriority()
          .thenByCreatedAt()
          .limit(AppConfig.syncBatchSize)
          .findAll();

      if (pendingItems.isEmpty) {
        _syncStatusController.add(SyncState.idle);
        _isSyncing = false;
        return;
      }

      _logger.i('Processing ${pendingItems.length} sync items');

      var successCount = 0;
      var failCount = 0;

      for (final item in pendingItems) {
        try {
          await _processItem(item);
          successCount++;
        } catch (e) {
          failCount++;
          _logger.e('Sync failed for ${item.collectionName}/${item.documentId}: $e');
          await _markFailed(item, e.toString());
        }
      }

      _logger.i('Sync batch complete: $successCount success, $failCount failed');
      _syncStatusController.add(SyncState.idle);
    } catch (e) {
      _logger.e('Sync engine error: $e');
      _syncStatusController.add(SyncState.error);
    } finally {
      _isSyncing = false;
    }
  }

  /// Process a single sync queue item.
  Future<void> _processItem(SyncQueueModel item) async {
    // Mark as processing
    await database.writeTxn(() async {
      item.status = SyncQueueStatusEnum.processing;
      item.lastAttemptAt = DateTime.now();
      await database.syncQueue.put(item);
    });

    final data = jsonDecode(item.dataJson) as Map<String, dynamic>;
    final collectionRef = firestoreInstance.collection(item.collectionName);

    switch (item.operation) {
      case SyncOperationEnum.create:
        // Check if document already exists in Firestore
        final existing = await collectionRef.doc(item.documentId).get();
        if (existing.exists) {
          // Conflict — resolve
          final resolved = _conflictResolver.resolve(
            local: data,
            remote: existing.data()!,
          );
          await collectionRef.doc(item.documentId).set(resolved);
        } else {
          await collectionRef.doc(item.documentId).set({
            ...data,
            'syncedAt': firestore.FieldValue.serverTimestamp(),
          });
        }

      case SyncOperationEnum.update:
        final existing = await collectionRef.doc(item.documentId).get();
        if (existing.exists) {
          final resolved = _conflictResolver.resolve(
            local: data,
            remote: existing.data()!,
          );
          await collectionRef.doc(item.documentId).update({
            ...resolved,
            'syncedAt': firestore.FieldValue.serverTimestamp(),
          });
        } else {
          // Document was deleted remotely — recreate
          await collectionRef.doc(item.documentId).set({
            ...data,
            'syncedAt': firestore.FieldValue.serverTimestamp(),
          });
        }

      case SyncOperationEnum.delete:
        await collectionRef.doc(item.documentId).delete();
    }

    // Mark as completed
    await database.writeTxn(() async {
      item.status = SyncQueueStatusEnum.completed;
      item.syncedAt = DateTime.now();
      await database.syncQueue.put(item);
    });
  }

  /// Mark a queue item as failed.
  Future<void> _markFailed(SyncQueueModel item, String error) async {
    await database.writeTxn(() async {
      item.status = SyncQueueStatusEnum.failed;
      item.retryCount++;
      item.lastError = error;
      item.lastAttemptAt = DateTime.now();
      await database.syncQueue.put(item);
    });
  }

  // ── Pull from Firestore ─────────────────────────────────────────────

  /// Pull changes from Firestore and merge into local database.
  /// Called periodically or on-demand.
  Future<void> pullFromFirestore(
    String collectionName, {
    DateTime? since,
  }) async {
    if (!connectivity.isOnline) return;

    try {
      firestore.Query<Map<String, dynamic>> query =
          firestoreInstance.collection(collectionName);

      if (since != null) {
        query = query.where('updatedAt', isGreaterThan: since);
      }

      final snapshot = await query.get();

      _logger.i(
        'Pulled ${snapshot.docs.length} documents from $collectionName',
      );

      for (final doc in snapshot.docs) {
        // Delegate to collection-specific merge handler
        // This would be implemented by each module's repository
        _logger.d('Received remote update: ${doc.id}');
      }
    } catch (e) {
      _logger.e('Pull from Firestore failed: $e');
    }
  }

  // ── Stats ───────────────────────────────────────────────────────────

  /// Get count of pending sync items.
  Future<int> getPendingCount() async {
    return database.syncQueue
        .filter()
        .statusEqualTo(SyncQueueStatusEnum.pending)
        .count();
  }

  /// Get count of failed sync items.
  Future<int> getFailedCount() async {
    return database.syncQueue
        .filter()
        .statusEqualTo(SyncQueueStatusEnum.failed)
        .count();
  }

  /// Clean up completed entries older than 7 days.
  Future<void> cleanupCompleted() async {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    await database.writeTxn(() async {
      await database.syncQueue
          .filter()
          .statusEqualTo(SyncQueueStatusEnum.completed)
          .syncedAtLessThan(cutoff)
          .deleteAll();
    });
  }
}

/// Sync engine state.
enum SyncState { idle, syncing, error }
