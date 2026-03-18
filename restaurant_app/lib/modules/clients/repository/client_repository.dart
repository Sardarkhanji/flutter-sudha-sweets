import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/failure.dart';
import '../../../database/database_service.dart';
import '../../../database/models/client_model.dart';

final clientRepositoryProvider = Provider<ClientRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return ClientRepository(database: db);
});

class ClientRepository {
  ClientRepository({required this.database});

  final DatabaseService database;
  final _uuid = const Uuid();

  /// Get all active clients.
  Future<List<ClientModel>> getAll() async {
    return database.clients
        .filter()
        .isActiveEqualTo(true)
        .sortByName()
        .findAll();
  }

  /// Get clients by type.
  Future<List<ClientModel>> getByType(ClientTypeEnum type) async {
    return database.clients
        .filter()
        .clientTypeEqualTo(type)
        .isActiveEqualTo(true)
        .sortByName()
        .findAll();
  }

  /// Search clients.
  Future<List<ClientModel>> search(String query) async {
    return database.clients
        .filter()
        .searchNameContains(query.toLowerCase())
        .isActiveEqualTo(true)
        .findAll();
  }

  /// Get client by ID.
  Future<ClientModel?> getById(String clientId) async {
    return database.clients.filter().clientIdEqualTo(clientId).findFirst();
  }

  /// Get clients with outstanding balance.
  Future<List<ClientModel>> getWithOutstanding() async {
    return database.clients
        .filter()
        .outstandingBalanceGreaterThan(0)
        .isActiveEqualTo(true)
        .sortByOutstandingBalanceDesc()
        .findAll();
  }

  /// Create a new client.
  Future<Result<ClientModel>> create({
    required String name,
    required ClientTypeEnum clientType,
    String? contactPerson,
    String? phone,
    String? email,
    String? address,
    String? departmentName,
    String? departmentCode,
    String? gstin,
    String? stateCode,
    String? notes,
  }) async {
    try {
      final client = ClientModel()
        ..clientId = _uuid.v4()
        ..name = name
        ..clientType = clientType
        ..contactPerson = contactPerson
        ..phone = phone
        ..email = email
        ..address = address
        ..departmentName = departmentName
        ..departmentCode = departmentCode
        ..gstin = gstin
        ..stateCode = stateCode
        ..notes = notes
        ..totalBilled = 0
        ..totalPaid = 0
        ..outstandingBalance = 0
        ..searchName = name.toLowerCase()
        ..isActive = true
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now()
        ..syncStatus = SyncStatusEnum.pendingSync;

      await database.writeTxn(() async {
        await database.clients.put(client);
      });

      return Success(client);
    } catch (e) {
      return Error(DatabaseFailure('Failed to create client: $e'));
    }
  }

  /// Update client.
  Future<Result<ClientModel>> update(ClientModel client) async {
    try {
      client.updatedAt = DateTime.now();
      client.searchName = client.name.toLowerCase();
      client.syncStatus = SyncStatusEnum.pendingSync;

      await database.writeTxn(() async {
        await database.clients.put(client);
      });

      return Success(client);
    } catch (e) {
      return Error(DatabaseFailure('Failed to update client: $e'));
    }
  }

  /// Update client financial summary (called by ledger/invoice).
  Future<void> updateFinancials({
    required String clientId,
    required double totalBilled,
    required double totalPaid,
  }) async {
    await database.writeTxn(() async {
      final client = await database.clients
          .filter()
          .clientIdEqualTo(clientId)
          .findFirst();
      if (client != null) {
        client.totalBilled = totalBilled;
        client.totalPaid = totalPaid;
        client.outstandingBalance = totalBilled - totalPaid;
        client.updatedAt = DateTime.now();
        await database.clients.put(client);
      }
    });
  }

  /// Watch all clients.
  Stream<List<ClientModel>> watchAll() {
    return database.clients
        .filter()
        .isActiveEqualTo(true)
        .sortByName()
        .watch(fireImmediately: true);
  }
}
