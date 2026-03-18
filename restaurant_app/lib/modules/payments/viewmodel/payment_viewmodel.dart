import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../database/models/payment_model.dart';
import '../repository/payment_repository.dart';

class PaymentListState {
  const PaymentListState({
    this.payments = const [],
    this.isLoading = false,
    this.error,
  });

  final List<PaymentModel> payments;
  final bool isLoading;
  final String? error;

  PaymentListState copyWith({
    List<PaymentModel>? payments,
    bool? isLoading,
    String? error,
  }) {
    return PaymentListState(
      payments: payments ?? this.payments,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

final paymentListViewModelProvider =
    StateNotifierProvider<PaymentListViewModel, PaymentListState>((ref) {
  final repo = ref.watch(paymentRepositoryProvider);
  return PaymentListViewModel(repo);
});

class PaymentListViewModel extends StateNotifier<PaymentListState> {
  PaymentListViewModel(this._repo) : super(const PaymentListState()) {
    loadPayments();
  }

  final PaymentRepository _repo;

  Future<void> loadPayments() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final payments = await _repo.getAll();
      state = state.copyWith(payments: payments, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> recordPayment({
    required String invoiceId,
    required String invoiceNumber,
    required String clientId,
    required String clientName,
    required double amount,
    required PaymentMethodEnum paymentMethod,
    required String recordedBy,
    String? transactionReference,
    String? notes,
  }) async {
    final result = await _repo.recordPayment(
      invoiceId: invoiceId,
      invoiceNumber: invoiceNumber,
      clientId: clientId,
      clientName: clientName,
      amount: amount,
      paymentMethod: paymentMethod,
      recordedBy: recordedBy,
      transactionReference: transactionReference,
      notes: notes,
    );

    return result.when(
      success: (_) {
        loadPayments();
        return true;
      },
      failure: (f) {
        state = state.copyWith(error: f.message);
        return false;
      },
    );
  }
}
