import 'package:isar/isar.dart';

part 'menu_item_model.g.dart';

@collection
class MenuItemModel {
  Id id = Isar.autoIncrement;

  /// Unique menu item identifier (UUID).
  @Index(unique: true)
  late String itemId;

  /// Item name.
  @Index()
  late String name;

  /// Description.
  String? description;

  /// Category.
  @Index()
  @Enumerated(EnumType.name)
  late MenuCategoryEnum category;

  /// Base price (before GST).
  late double price;

  /// GST percentage applicable.
  late double gstPercent;

  /// HSN/SAC code for GST.
  String? hsnCode;

  /// Unit of measurement.
  late String unit; // 'plate', 'piece', 'kg', etc.

  /// Whether item is currently available.
  late bool isAvailable;

  /// Search index.
  @Index()
  late String searchName;

  /// Sort order for display.
  late int sortOrder;

  /// Timestamps.
  late DateTime createdAt;
  late DateTime updatedAt;

  /// Sync metadata.
  @Index()
  @Enumerated(EnumType.name)
  late SyncStatusEnum syncStatus;
  String? firestoreId;
}

enum MenuCategoryEnum {
  mainCourse,
  starter,
  bread,
  rice,
  dessert,
  beverage,
  combo,
  other,
}

enum SyncStatusEnum { synced, pendingSync, syncFailed, conflicted }
