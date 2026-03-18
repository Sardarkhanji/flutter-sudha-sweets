import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:logger/logger.dart';

import '../../../core/constants/enums.dart';
import '../../../core/errors/failure.dart';
import '../../../database/database_service.dart';
import '../../../database/models/user_model.dart';

/// Provides the auth repository.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return AuthRepository(
    firebaseAuth: FirebaseAuth.instance,
    database: db,
  );
});

/// Authentication repository — handles Firebase Auth + PIN login.
class AuthRepository {
  AuthRepository({
    required this.firebaseAuth,
    required this.database,
  });

  final FirebaseAuth firebaseAuth;
  final DatabaseService database;
  final _logger = Logger();

  // ── Firebase Auth ───────────────────────────────────────────────────

  /// Sign in with email and password.
  Future<Result<UserModel>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user == null) {
        return const Error(AuthFailure('Authentication failed'));
      }

      // Get or create local user
      final localUser = await _getOrCreateLocalUser(credential.user!);
      return Success(localUser);
    } on FirebaseAuthException catch (e) {
      return Error(AuthFailure(e.message ?? 'Authentication failed', code: e.code));
    } catch (e) {
      return Error(AuthFailure(e.toString()));
    }
  }

  /// Register new user with email and password.
  Future<Result<UserModel>> registerWithEmail({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    try {
      final credential = await firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user == null) {
        return const Error(AuthFailure('Registration failed'));
      }

      await credential.user!.updateDisplayName(name);

      final user = UserModel()
        ..uid = credential.user!.uid
        ..name = name
        ..email = email
        ..role = _toDbRole(role)
        ..isActive = true
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now()
        ..syncStatus = SyncStatusEnum.pendingSync;

      await database.writeTxn(() async {
        await database.users.put(user);
      });

      return Success(user);
    } on FirebaseAuthException catch (e) {
      return Error(AuthFailure(e.message ?? 'Registration failed', code: e.code));
    } catch (e) {
      return Error(AuthFailure(e.toString()));
    }
  }

  /// Sign out.
  Future<void> signOut() async {
    await firebaseAuth.signOut();
  }

  /// Get current Firebase user.
  User? get currentFirebaseUser => firebaseAuth.currentUser;

  /// Auth state stream.
  Stream<User?> get authStateChanges => firebaseAuth.authStateChanges();

  // ── PIN Login ───────────────────────────────────────────────────────

  /// Set PIN for a user.
  Future<Result<void>> setPin({
    required String uid,
    required String pin,
  }) async {
    try {
      final hash = _hashPin(pin);

      await database.writeTxn(() async {
        final user = await database.users.filter().uidEqualTo(uid).findFirst();
        if (user != null) {
          user.pinHash = hash;
          user.updatedAt = DateTime.now();
          await database.users.put(user);
        }
      });

      return const Success(null);
    } catch (e) {
      return Error(AuthFailure('Failed to set PIN: $e'));
    }
  }

  /// Verify PIN and return the user.
  Future<Result<UserModel>> verifyPin(String pin) async {
    try {
      final hash = _hashPin(pin);
      final user = await database.users
          .filter()
          .pinHashEqualTo(hash)
          .isActiveEqualTo(true)
          .findFirst();

      if (user == null) {
        return const Error(AuthFailure('Invalid PIN'));
      }

      return Success(user);
    } catch (e) {
      return Error(AuthFailure('PIN verification failed: $e'));
    }
  }

  // ── User Management ────────────────────────────────────────────────

  /// Get local user by UID.
  Future<UserModel?> getUserByUid(String uid) async {
    return database.users.filter().uidEqualTo(uid).findFirst();
  }

  /// Get all active users.
  Future<List<UserModel>> getAllUsers() async {
    return database.users.filter().isActiveEqualTo(true).findAll();
  }

  /// Update user profile.
  Future<Result<UserModel>> updateUser(UserModel user) async {
    try {
      user.updatedAt = DateTime.now();
      user.syncStatus = SyncStatusEnum.pendingSync;

      await database.writeTxn(() async {
        await database.users.put(user);
      });

      return Success(user);
    } catch (e) {
      return Error(AuthFailure('Update failed: $e'));
    }
  }

  // ── Helpers ─────────────────────────────────────────────────────────

  Future<UserModel> _getOrCreateLocalUser(User firebaseUser) async {
    var local = await database.users
        .filter()
        .uidEqualTo(firebaseUser.uid)
        .findFirst();

    if (local != null) return local;

    // Create local record
    local = UserModel()
      ..uid = firebaseUser.uid
      ..name = firebaseUser.displayName ?? 'User'
      ..email = firebaseUser.email ?? ''
      ..role = UserRoleEnum.staff
      ..isActive = true
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now()
      ..syncStatus = SyncStatusEnum.synced;

    await database.writeTxn(() async {
      await database.users.put(local!);
    });

    return local;
  }

  String _hashPin(String pin) {
    final bytes = utf8.encode(pin);
    return sha256.convert(bytes).toString();
  }

  UserRoleEnum _toDbRole(UserRole role) {
    switch (role) {
      case UserRole.owner:
        return UserRoleEnum.owner;
      case UserRole.accountant:
        return UserRoleEnum.accountant;
      case UserRole.staff:
        return UserRoleEnum.staff;
    }
  }
}
