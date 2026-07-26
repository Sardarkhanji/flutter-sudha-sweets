import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../database/models/ledger_entry_model.dart';
import '../repository/ledger_repository.dart';

class LedgerState {
  const LedgerState({
    this.summaries = const [],
    this.entries = const [],
    this.isLoading = false,
    this.error,
  });

  final List<ClientLedgerSummary> summaries;
  final List<LedgerEntryModel> entries;
  final bool isLoading;
  final String? error;

  LedgerState copyWith({
    List<ClientLedgerSummary>? summaries,
    List<LedgerEntryModel>? entries,
    bool? isLoading,
    String? error,
  }) {
    return LedgerState(
      summaries: summaries ?? this.summaries,
      entries: entries ?? this.entries,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

final ledgerViewModelProvider =
    StateNotifierProvider<LedgerViewModel, LedgerState>((ref) {
  final repo = ref.watch(ledgerRepositoryProvider);
  return LedgerViewModel(repo);
});

class LedgerViewModel extends StateNotifier<LedgerState> {
  LedgerViewModel(this._repo) : super(const LedgerState()) {
    loadSummary();
  }

  final LedgerRepository _repo;

  Future<void> loadSummary() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final summaries = await _repo.getLedgerSummary();
      state = state.copyWith(summaries: summaries, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> loadClientLedger(String clientId) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final entries = await _repo.getByClient(clientId);
      state = state.copyWith(entries: entries, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}
