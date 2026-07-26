import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/failure.dart';
import '../../../database/database_service.dart';
import '../../../database/models/menu_item_model.dart';
import '../../../sync/sync_service.dart';

/// Menu repository provider.
final menuRepositoryProvider = Provider<MenuRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return MenuRepository(database: db);
});

/// Repository for menu item CRUD operations.
class MenuRepository {
  MenuRepository({required this.database, this.syncService});

  final DatabaseService database;
  final SyncService? syncService;
  final _uuid = const Uuid();

  /// Get all active menu items.
  Future<List<MenuItemModel>> getAllItems() async {
    return database.menuItems
        .filter()
        .isAvailableEqualTo(true)
        .sortBySortOrder()
        .thenByName()
        .findAll();
  }

  /// Get items by category.
  Future<List<MenuItemModel>> getByCategory(MenuCategoryEnum category) async {
    return database.menuItems
        .filter()
        .categoryEqualTo(category)
        .isAvailableEqualTo(true)
        .sortBySortOrder()
        .findAll();
  }

  /// Search items by name.
  Future<List<MenuItemModel>> search(String query) async {
    return database.menuItems
        .filter()
        .searchNameContains(query.toLowerCase())
        .isAvailableEqualTo(true)
        .findAll();
  }

  /// Get item by ID.
  Future<MenuItemModel?> getById(String itemId) async {
    return database.menuItems.filter().itemIdEqualTo(itemId).findFirst();
  }

  /// Create a new menu item.
  Future<Result<MenuItemModel>> create({
    required String name,
    required double price,
    required double gstPercent,
    required MenuCategoryEnum category,
    String? description,
    String? hsnCode,
    String unit = 'plate',
  }) async {
    try {
      final item = MenuItemModel()
        ..itemId = _uuid.v4()
        ..name = name
        ..description = description
        ..category = category
        ..price = price
        ..gstPercent = gstPercent
        ..hsnCode = hsnCode
        ..unit = unit
        ..isAvailable = true
        ..searchName = name.toLowerCase()
        ..sortOrder = 0
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now()
        ..syncStatus = SyncStatusEnum.pendingSync;

      await database.writeTxn(() async {
        await database.menuItems.put(item);
      });

      return Success(item);
    } catch (e) {
      return Error(DatabaseFailure('Failed to create menu item: $e'));
    }
  }

  /// Update a menu item.
  Future<Result<MenuItemModel>> update(MenuItemModel item) async {
    try {
      item.updatedAt = DateTime.now();
      item.searchName = item.name.toLowerCase();
      item.syncStatus = SyncStatusEnum.pendingSync;

      await database.writeTxn(() async {
        await database.menuItems.put(item);
      });

      return Success(item);
    } catch (e) {
      return Error(DatabaseFailure('Failed to update menu item: $e'));
    }
  }

  /// Delete (soft) a menu item.
  Future<Result<void>> delete(String itemId) async {
    try {
      await database.writeTxn(() async {
        final item =
            await database.menuItems.filter().itemIdEqualTo(itemId).findFirst();
        if (item != null) {
          item.isAvailable = false;
          item.updatedAt = DateTime.now();
          item.syncStatus = SyncStatusEnum.pendingSync;
          await database.menuItems.put(item);
        }
      });

      return const Success(null);
    } catch (e) {
      return Error(DatabaseFailure('Failed to delete menu item: $e'));
    }
  }

  /// Seed default menu items (first-run).
  Future<void> seedDefaultItems() async {
    final count = await database.menuItems.count();
    if (count > 0) return;

    await database.writeTxn(() async {
      for (final itemData in AppConstants.defaultMenuItems) {
        final item = MenuItemModel()
          ..itemId = _uuid.v4()
          ..name = itemData['name'] as String
          ..price = itemData['price'] as double
          ..gstPercent = itemData['gstPercent'] as double
          ..category = _parseCategory(itemData['category'] as String)
          ..unit = 'plate'
          ..isAvailable = true
          ..searchName = (itemData['name'] as String).toLowerCase()
          ..sortOrder = 0
          ..createdAt = DateTime.now()
          ..updatedAt = DateTime.now()
          ..syncStatus = SyncStatusEnum.pendingSync;

        await database.menuItems.put(item);
      }
    });
  }

  /// Watch all items (reactive stream).
  Stream<List<MenuItemModel>> watchAll() {
    return database.menuItems
        .filter()
        .isAvailableEqualTo(true)
        .sortBySortOrder()
        .watch(fireImmediately: true);
  }

  MenuCategoryEnum _parseCategory(String category) {
    switch (category) {
      case 'Main Course':
        return MenuCategoryEnum.mainCourse;
      case 'Starter':
        return MenuCategoryEnum.starter;
      case 'Bread':
        return MenuCategoryEnum.bread;
      case 'Rice':
        return MenuCategoryEnum.rice;
      case 'Dessert':
        return MenuCategoryEnum.dessert;
      case 'Beverage':
        return MenuCategoryEnum.beverage;
      case 'Combo':
        return MenuCategoryEnum.combo;
      default:
        return MenuCategoryEnum.other;
    }
  }
}
