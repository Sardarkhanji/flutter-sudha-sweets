import 'package:logger/logger.dart';

/// Resolves conflicts between local and remote data.
///
/// Strategy: Last-write-wins with field-level merge.
/// - Compares `updatedAt` timestamps.
/// - If local is newer, local wins for modified fields.
/// - If remote is newer, remote wins for modified fields.
/// - Fields not present in the losing side are preserved.
class ConflictResolver {
  final _logger = Logger();

  /// Resolve conflict between local and remote versions.
  /// Returns the merged document.
  Map<String, dynamic> resolve({
    required Map<String, dynamic> local,
    required Map<String, dynamic> remote,
  }) {
    final localUpdated = _parseTimestamp(local['updatedAt']);
    final remoteUpdated = _parseTimestamp(remote['updatedAt']);

    if (localUpdated == null && remoteUpdated == null) {
      // No timestamps — local wins (offline-first principle)
      return _merge(winner: local, loser: remote);
    }

    if (localUpdated == null) {
      return _merge(winner: remote, loser: local);
    }

    if (remoteUpdated == null) {
      return _merge(winner: local, loser: remote);
    }

    if (localUpdated.isAfter(remoteUpdated)) {
      _logger.d('Conflict resolved: LOCAL wins (newer timestamp)');
      return _merge(winner: local, loser: remote);
    } else {
      _logger.d('Conflict resolved: REMOTE wins (newer timestamp)');
      return _merge(winner: remote, loser: local);
    }
  }

  /// Merge winner's fields over loser's, preserving loser-only fields.
  Map<String, dynamic> _merge({
    required Map<String, dynamic> winner,
    required Map<String, dynamic> loser,
  }) {
    final merged = Map<String, dynamic>.from(loser);

    for (final entry in winner.entries) {
      // Winner always overrides
      merged[entry.key] = entry.value;
    }

    // Mark as synced
    merged['syncStatus'] = 'synced';
    merged['conflictResolved'] = true;
    merged['resolvedAt'] = DateTime.now().toIso8601String();

    return merged;
  }

  /// Parse various timestamp formats.
  DateTime? _parseTimestamp(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    // Firestore Timestamp
    if (value is Map && value.containsKey('_seconds')) {
      return DateTime.fromMillisecondsSinceEpoch(
        (value['_seconds'] as int) * 1000,
      );
    }
    return null;
  }
}
