import 'dart:convert';
import 'package:isar/isar.dart';
import 'package:logger/logger.dart';

import '../database/database_service.dart';
import '../database/models/sync_queue_model.dart';
import 'sync_engine.dart';

/// High-level sync service that repositories use to register changes.
///
/// Usage in repositories:
/// ```dart
/// await syncService.trackChange(
///   collectionName: 'invoices',
///   documentId: invoice.invoiceId,
///   operation: SyncOperationEnum.create,
///   data: invoice.toJson(),
/// );
/// ```
class SyncService {
  SyncService({
    required this.database,
    required this.syncEngine,
  });

  final DatabaseService database;
  final SyncEngine syncEngine;
  final _logger = Logger();

  /// Track a local change for future sync.
  Future<void> trackChange({
    required String collectionName,
    required String documentId,
    required SyncOperationEnum operation,
    required Map<String, dynamic> data,
    int priority = 5,
  }) async {
    await syncEngine.enqueue(
      collectionName: collectionName,
      documentId: documentId,
      operation: operation,
      data: data,
      priority: priority,
    );
  }

  /// Track a create operation.
  Future<void> trackCreate({
    required String collectionName,
    required String documentId,
    required Map<String, dynamic> data,
  }) async {
    await trackChange(
      collectionName: collectionName,
      documentId: documentId,
      operation: SyncOperationEnum.create,
      data: data,
      priority: 3, // Creates are higher priority
    );
  }

  /// Track an update operation.
  Future<void> trackUpdate({
    required String collectionName,
    required String documentId,
    required Map<String, dynamic> data,
  }) async {
    // Deduplicate: if there's already a pending update for the same doc,
    // replace it with the latest data
    await _deduplicateUpdate(collectionName, documentId, data);
  }

  /// Track a delete operation.
  Future<void> trackDelete({
    required String collectionName,
    required String documentId,
  }) async {
    // Remove any pending creates/updates for this document
    await _removePendingForDocument(collectionName, documentId);

    await trackChange(
      collectionName: collectionName,
      documentId: documentId,
      operation: SyncOperationEnum.delete,
      data: {'deletedAt': DateTime.now().toIso8601String()},
      priority: 7, // Deletes are lower priority
    );
  }

  /// Remove redundant pending entries and add latest update.
  Future<void> _deduplicateUpdate(
    String collectionName,
    String documentId,
    Map<String, dynamic> data,
  ) async {
    await database.writeTxn(() async {
      // Find existing pending updates for this document
      final existing = await database.syncQueue
          .filter()
          .collectionNameEqualTo(collectionName)
          .documentIdEqualTo(documentId)
          .statusEqualTo(SyncQueueStatusEnum.pending)
          .operationEqualTo(SyncOperationEnum.update)
          .findAll();

      // Delete old pending updates
      for (final item in existing) {
        await database.syncQueue.delete(item.id);
      }
    });

    // Add fresh update entry
    await trackChange(
      collectionName: collectionName,
      documentId: documentId,
      operation: SyncOperationEnum.update,
      data: data,
    );
  }

  /// Remove all pending sync entries for a document (before delete).
  Future<void> _removePendingForDocument(
    String collectionName,
    String documentId,
  ) async {
    await database.writeTxn(() async {
      final items = await database.syncQueue
          .filter()
          .collectionNameEqualTo(collectionName)
          .documentIdEqualTo(documentId)
          .statusEqualTo(SyncQueueStatusEnum.pending)
          .findAll();

      for (final item in items) {
        await database.syncQueue.delete(item.id);
      }
    });
  }

  /// Force sync now.
  Future<void> syncNow() async {
    await syncEngine.processQueue();
  }

  /// Get sync status summary.
  Future<Map<String, int>> getSyncStatus() async {
    return {
      'pending': await syncEngine.getPendingCount(),
      'failed': await syncEngine.getFailedCount(),
    };
  }
}
