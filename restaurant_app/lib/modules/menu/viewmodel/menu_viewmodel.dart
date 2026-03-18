import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../database/models/menu_item_model.dart';
import '../repository/menu_repository.dart';

/// Menu list state.
class MenuState {
  const MenuState({
    this.items = const [],
    this.filteredItems = const [],
    this.isLoading = false,
    this.error,
    this.selectedCategory,
    this.searchQuery = '',
  });

  final List<MenuItemModel> items;
  final List<MenuItemModel> filteredItems;
  final bool isLoading;
  final String? error;
  final MenuCategoryEnum? selectedCategory;
  final String searchQuery;

  MenuState copyWith({
    List<MenuItemModel>? items,
    List<MenuItemModel>? filteredItems,
    bool? isLoading,
    String? error,
    MenuCategoryEnum? selectedCategory,
    String? searchQuery,
    bool clearCategory = false,
  }) {
    return MenuState(
      items: items ?? this.items,
      filteredItems: filteredItems ?? this.filteredItems,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      selectedCategory: clearCategory ? null : (selectedCategory ?? this.selectedCategory),
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

/// Menu ViewModel.
final menuViewModelProvider =
    StateNotifierProvider<MenuViewModel, MenuState>((ref) {
  final repo = ref.watch(menuRepositoryProvider);
  return MenuViewModel(repo);
});

class MenuViewModel extends StateNotifier<MenuState> {
  MenuViewModel(this._repo) : super(const MenuState()) {
    loadItems();
  }

  final MenuRepository _repo;

  /// Load all menu items.
  Future<void> loadItems() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final items = await _repo.getAllItems();
      state = state.copyWith(
        items: items,
        filteredItems: items,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// Filter by category.
  void filterByCategory(MenuCategoryEnum? category) {
    if (category == null) {
      state = state.copyWith(
        filteredItems: state.items,
        clearCategory: true,
      );
    } else {
      final filtered =
          state.items.where((i) => i.category == category).toList();
      state = state.copyWith(
        filteredItems: filtered,
        selectedCategory: category,
      );
    }
  }

  /// Search items.
  Future<void> search(String query) async {
    state = state.copyWith(searchQuery: query);

    if (query.isEmpty) {
      state = state.copyWith(filteredItems: state.items);
      return;
    }

    final results = await _repo.search(query);
    state = state.copyWith(filteredItems: results);
  }

  /// Add new item.
  Future<bool> addItem({
    required String name,
    required double price,
    required double gstPercent,
    required MenuCategoryEnum category,
    String? description,
    String? hsnCode,
    String unit = 'plate',
  }) async {
    final result = await _repo.create(
      name: name,
      price: price,
      gstPercent: gstPercent,
      category: category,
      description: description,
      hsnCode: hsnCode,
      unit: unit,
    );

    return result.when(
      success: (_) {
        loadItems();
        return true;
      },
      failure: (f) {
        state = state.copyWith(error: f.message);
        return false;
      },
    );
  }

  /// Update item.
  Future<bool> updateItem(MenuItemModel item) async {
    final result = await _repo.update(item);

    return result.when(
      success: (_) {
        loadItems();
        return true;
      },
      failure: (f) {
        state = state.copyWith(error: f.message);
        return false;
      },
    );
  }

  /// Delete item.
  Future<bool> deleteItem(String itemId) async {
    final result = await _repo.delete(itemId);

    return result.when(
      success: (_) {
        loadItems();
        return true;
      },
      failure: (f) {
        state = state.copyWith(error: f.message);
        return false;
      },
    );
  }

  /// Seed defaults.
  Future<void> seedDefaults() async {
    await _repo.seedDefaultItems();
    await loadItems();
  }
}
