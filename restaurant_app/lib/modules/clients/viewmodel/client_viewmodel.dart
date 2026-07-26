import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../database/models/client_model.dart';
import '../repository/client_repository.dart';

class ClientState {
  const ClientState({
    this.clients = const [],
    this.filteredClients = const [],
    this.isLoading = false,
    this.error,
    this.selectedType,
  });

  final List<ClientModel> clients;
  final List<ClientModel> filteredClients;
  final bool isLoading;
  final String? error;
  final ClientTypeEnum? selectedType;

  ClientState copyWith({
    List<ClientModel>? clients,
    List<ClientModel>? filteredClients,
    bool? isLoading,
    String? error,
    ClientTypeEnum? selectedType,
    bool clearType = false,
  }) {
    return ClientState(
      clients: clients ?? this.clients,
      filteredClients: filteredClients ?? this.filteredClients,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      selectedType: clearType ? null : (selectedType ?? this.selectedType),
    );
  }
}

final clientViewModelProvider =
    StateNotifierProvider<ClientViewModel, ClientState>((ref) {
  final repo = ref.watch(clientRepositoryProvider);
  return ClientViewModel(repo);
});

class ClientViewModel extends StateNotifier<ClientState> {
  ClientViewModel(this._repo) : super(const ClientState()) {
    loadClients();
  }

  final ClientRepository _repo;

  Future<void> loadClients() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final clients = await _repo.getAll();
      state = state.copyWith(
        clients: clients,
        filteredClients: clients,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void filterByType(ClientTypeEnum? type) {
    if (type == null) {
      state = state.copyWith(filteredClients: state.clients, clearType: true);
    } else {
      final filtered = state.clients.where((c) => c.clientType == type).toList();
      state = state.copyWith(filteredClients: filtered, selectedType: type);
    }
  }

  Future<void> search(String query) async {
    if (query.isEmpty) {
      state = state.copyWith(filteredClients: state.clients);
      return;
    }
    final results = await _repo.search(query);
    state = state.copyWith(filteredClients: results);
  }

  Future<bool> addClient({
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
    final result = await _repo.create(
      name: name,
      clientType: clientType,
      contactPerson: contactPerson,
      phone: phone,
      email: email,
      address: address,
      departmentName: departmentName,
      departmentCode: departmentCode,
      gstin: gstin,
      stateCode: stateCode,
      notes: notes,
    );

    return result.when(
      success: (_) {
        loadClients();
        return true;
      },
      failure: (f) {
        state = state.copyWith(error: f.message);
        return false;
      },
    );
  }

  Future<bool> updateClient(ClientModel client) async {
    final result = await _repo.update(client);

    return result.when(
      success: (_) {
        loadClients();
        return true;
      },
      failure: (f) {
        state = state.copyWith(error: f.message);
        return false;
      },
    );
  }
}
