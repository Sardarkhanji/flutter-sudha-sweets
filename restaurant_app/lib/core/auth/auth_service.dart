import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Auth state: tracks whether a user is logged in and still active.
class AppAuthState {
  const AppAuthState({
    this.isLoggedIn = false,
    this.username,
    this.checking = false,
  });

  final bool isLoggedIn;
  final String? username;
  final bool checking;
}

const _kStorageUser = 'auth_username';
const _kStoragePass = 'auth_password';

final _secureStorage = Provider<FlutterSecureStorage>(
  (ref) => const FlutterSecureStorage(),
);

/// Checks persisted credentials at startup; if found, re-validates against
/// Firestore. If the doc is missing or `active == false`, the user is logged
/// out automatically.
final authStateProvider =
    StateNotifierProvider<AuthStateNotifier, AppAuthState>((ref) {
  final storage = ref.watch(_secureStorage);
  return AuthStateNotifier(storage)..checkSavedLogin();
});

class AuthStateNotifier extends StateNotifier<AppAuthState> {
  AuthStateNotifier(this._storage) : super(const AppAuthState(checking: true)) {
    // Re-validate credentials every hour when online
    _revalidateTimer = Timer.periodic(const Duration(hours: 1), (_) => _periodicRevalidate());
  }

  final FlutterSecureStorage _storage;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  Timer? _revalidateTimer;

  @override
  void dispose() {
    _revalidateTimer?.cancel();
    super.dispose();
  }

  /// Periodically check if the user is still active in Firestore.
  /// If the account has been deactivated, force logout.
  Future<void> _periodicRevalidate() async {
    if (!state.isLoggedIn) return;
    final user = await _storage.read(key: _kStorageUser);
    final pass = await _storage.read(key: _kStoragePass);
    if (user == null || pass == null) return;
    try {
      final doc = await _db.collection('app_users').doc(user).get();
      if (!doc.exists) { await logout(); return; }
      final data = doc.data()!;
      final active = data['active'] as bool? ?? false;
      final storedPass = data['password'] as String?;
      if (!active || storedPass != pass) { await logout(); }
    } catch (_) {
      // Network unavailable — skip, will retry next hour
    }
  }

  /// On startup, check if we have persisted credentials and they still work.
  Future<void> checkSavedLogin() async {
    state = const AppAuthState(checking: true);
    final user = await _storage.read(key: _kStorageUser);
    final pass = await _storage.read(key: _kStoragePass);
    if (user == null || pass == null) {
      state = const AppAuthState(isLoggedIn: false, checking: false);
      return;
    }
    // Re-validate with Firestore
    final result = await _validate(user, pass);
    state = AppAuthState(
      isLoggedIn: result,
      username: result ? user : null,
      checking: false,
    );
    if (!result) {
      await _storage.delete(key: _kStorageUser);
      await _storage.delete(key: _kStoragePass);
    }
  }

  /// Login: validate credentials, persist if valid.
  Future<String?> login(String username, String password) async {
    final trimUser = username.trim().toLowerCase();
    final trimPass = password.trim();
    if (trimUser.isEmpty || trimPass.isEmpty) {
      return 'Enter username and password';
    }
    final valid = await _validate(trimUser, trimPass);
    if (!valid) {
      return 'Invalid credentials or account disabled.\nPlease contact admin.';
    }
    await _storage.write(key: _kStorageUser, value: trimUser);
    await _storage.write(key: _kStoragePass, value: trimPass);
    state = AppAuthState(isLoggedIn: true, username: trimUser, checking: false);
    return null; // success
  }

  /// Logout: clear local creds.
  Future<void> logout() async {
    await _storage.delete(key: _kStorageUser);
    await _storage.delete(key: _kStoragePass);
    state = const AppAuthState(isLoggedIn: false, checking: false);
  }

  /// Validate against Firestore `app_users/{username}`.
  /// Doc must exist with `password` matching and `active == true`.
  Future<bool> _validate(String username, String password) async {
    try {
      final doc = await _db.collection('app_users').doc(username).get();
      if (!doc.exists) return false;
      final data = doc.data()!;
      final storedPass = data['password'] as String?;
      final active = data['active'] as bool? ?? false;
      return active && storedPass == password;
    } catch (_) {
      // Network error — allow cached login so offline-first works.
      // The next online check will re-validate.
      return true;
    }
  }
}
