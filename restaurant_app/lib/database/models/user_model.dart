import 'package:isar/isar.dart';

part 'user_model.g.dart';

@collection
class UserModel {
  Id id = Isar.autoIncrement;

  /// Firebase UID.
  @Index(unique: true)
  late String uid;

  late String name;
  late String email;
  String? phone;

  /// Role: 'owner', 'accountant', 'staff'
  @Index()
  @Enumerated(EnumType.name)
  late UserRoleEnum role;

  /// Hashed PIN for quick login.
  String? pinHash;

  /// Whether this user is active.
  late bool isActive;

  /// Business details (for owner).
  String? businessName;
  String? businessAddress;
  String? businessPhone;
  String? gstin;
  String? businessLogo; // Base64 or path

  /// Timestamps.
  late DateTime createdAt;
  late DateTime updatedAt;

  /// Sync metadata.
  @Index()
  @Enumerated(EnumType.name)
  late SyncStatusEnum syncStatus;
  String? firestoreId;
}

/// Isar requires separate enums (not the app-level enums).
enum UserRoleEnum { owner, accountant, staff }
enum SyncStatusEnum { synced, pendingSync, syncFailed, conflicted }
