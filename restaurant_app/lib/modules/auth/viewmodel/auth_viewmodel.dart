import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/enums.dart';
import '../../../database/models/user_model.dart';
import '../repository/auth_repository.dart';

/// Auth state.
class AuthState {
  const AuthState({
    this.user,
    this.isAuthenticated = false,
    this.isLoading = false,
    this.error,
    this.isPinSet = false,
  });

  final UserModel? user;
  final bool isAuthenticated;
  final bool isLoading;
  final String? error;
  final bool isPinSet;

  AuthState copyWith({
    UserModel? user,
    bool? isAuthenticated,
    bool? isLoading,
    String? error,
    bool? isPinSet,
  }) {
    return AuthState(
      user: user ?? this.user,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      isPinSet: isPinSet ?? this.isPinSet,
    );
  }

  /// Role-based access helpers.
  bool get isOwner => user?.role == UserRoleEnum.owner;
  bool get isAccountant => user?.role == UserRoleEnum.accountant;
  bool get isStaff => user?.role == UserRoleEnum.staff;

  bool canAccessReports() => isOwner || isAccountant;
  bool canManageMenu() => isOwner;
  bool canManageUsers() => isOwner;
  bool canCreateInvoice() => true; // All roles
  bool canDeleteInvoice() => isOwner;
  bool canRecordPayment() => isOwner || isAccountant;
  bool canViewLedger() => isOwner || isAccountant;
  bool canManageClients() => isOwner || isAccountant;
  bool canAccessSettings() => isOwner;
}

/// Auth ViewModel (Notifier).
final authViewModelProvider =
    StateNotifierProvider<AuthViewModel, AuthState>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return AuthViewModel(repo);
});

class AuthViewModel extends StateNotifier<AuthState> {
  AuthViewModel(this._repo) : super(const AuthState()) {
    _init();
  }

  final AuthRepository _repo;

  void _init() {
    // Listen to Firebase auth state
    _repo.authStateChanges.listen((user) async {
      if (user != null) {
        final localUser = await _repo.getUserByUid(user.uid);
        state = state.copyWith(
          user: localUser,
          isAuthenticated: true,
          isPinSet: localUser?.pinHash != null,
        );
      } else {
        state = const AuthState();
      }
    });
  }

  /// Sign in with email/password.
  Future<void> signInWithEmail(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);

    final result = await _repo.signInWithEmail(
      email: email,
      password: password,
    );

    result.when(
      success: (user) {
        state = state.copyWith(
          user: user,
          isAuthenticated: true,
          isLoading: false,
          isPinSet: user.pinHash != null,
        );
      },
      failure: (failure) {
        state = state.copyWith(
          isLoading: false,
          error: failure.message,
        );
      },
    );
  }

  /// Register new user.
  Future<void> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    final result = await _repo.registerWithEmail(
      name: name,
      email: email,
      password: password,
      role: role,
    );

    result.when(
      success: (user) {
        state = state.copyWith(
          user: user,
          isAuthenticated: true,
          isLoading: false,
        );
      },
      failure: (failure) {
        state = state.copyWith(
          isLoading: false,
          error: failure.message,
        );
      },
    );
  }

  /// Sign in with PIN.
  Future<void> signInWithPin(String pin) async {
    state = state.copyWith(isLoading: true, error: null);

    final result = await _repo.verifyPin(pin);

    result.when(
      success: (user) {
        state = state.copyWith(
          user: user,
          isAuthenticated: true,
          isLoading: false,
          isPinSet: true,
        );
      },
      failure: (failure) {
        state = state.copyWith(
          isLoading: false,
          error: failure.message,
        );
      },
    );
  }

  /// Set PIN for current user.
  Future<void> setPin(String pin) async {
    if (state.user == null) return;

    final result = await _repo.setPin(
      uid: state.user!.uid,
      pin: pin,
    );

    result.when(
      success: (_) {
        state = state.copyWith(isPinSet: true);
      },
      failure: (failure) {
        state = state.copyWith(error: failure.message);
      },
    );
  }

  /// Sign out.
  Future<void> signOut() async {
    await _repo.signOut();
    state = const AuthState();
  }

  /// Clear error.
  void clearError() {
    state = state.copyWith(error: null);
  }
}
