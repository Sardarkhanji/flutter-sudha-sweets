import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/extensions/number_extensions.dart';
import '../../../database/models/menu_item_model.dart';
import '../viewmodel/menu_viewmodel.dart';

/// Displays all menu items with category filtering.
class MenuListScreen extends ConsumerWidget {
  const MenuListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menuState = ref.watch(menuViewModelProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu Items'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              showSearch(
                context: context,
                delegate: _MenuSearchDelegate(ref),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Category filter chips
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                _CategoryChip(
                  label: 'All',
                  isSelected: menuState.selectedCategory == null,
                  onSelected: () {
                    ref.read(menuViewModelProvider.notifier).filterByCategory(null);
                  },
                ),
                ...MenuCategoryEnum.values.map(
                  (cat) => _CategoryChip(
                    label: cat.name,
                    isSelected: menuState.selectedCategory == cat,
                    onSelected: () {
                      ref.read(menuViewModelProvider.notifier).filterByCategory(cat);
                    },
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Item list
          Expanded(
            child: menuState.isLoading
                ? const Center(child: CircularProgressIndicator())
                : menuState.filteredItems.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.restaurant_menu,
                              size: 64,
                              color: context.colorScheme.onSurfaceVariant
                                  .withOpacity(0.4),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No menu items found',
                              style: context.textTheme.bodyLarge,
                            ),
                            const SizedBox(height: 8),
                            FilledButton(
                              onPressed: () {
                                ref
                                    .read(menuViewModelProvider.notifier)
                                    .seedDefaults();
                              },
                              child: const Text('Add Default Items'),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: menuState.filteredItems.length,
                        itemBuilder: (context, index) {
                          final item = menuState.filteredItems[index];
                          return _MenuItemCard(item: item);
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).pushNamed('/menu/add'),
        icon: const Icon(Icons.add),
        label: const Text('Add Item'),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.isSelected,
    required this.onSelected,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => onSelected(),
      ),
    );
  }
}

class _MenuItemCard extends StatelessWidget {
  const _MenuItemCard({required this.item});

  final MenuItemModel item;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: context.colorScheme.primaryContainer,
          child: Text(
            item.name.substring(0, 1).toUpperCase(),
            style: TextStyle(color: context.colorScheme.onPrimaryContainer),
          ),
        ),
        title: Text(item.name),
        subtitle: Text(
          '${item.category.name} • GST: ${item.gstPercent}%',
          style: context.textTheme.bodySmall,
        ),
        trailing: Text(
          item.price.toCurrency,
          style: context.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: context.colorScheme.primary,
          ),
        ),
        onTap: () {
          // Navigate to edit
        },
      ),
    );
  }
}

class _MenuSearchDelegate extends SearchDelegate<String?> {
  _MenuSearchDelegate(this.ref);
  final WidgetRef ref;

  @override
  List<Widget> buildActions(BuildContext context) => [
        IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () => query = '',
        ),
      ];

  @override
  Widget buildLeading(BuildContext context) => IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => close(context, null),
      );

  @override
  Widget buildResults(BuildContext context) => _buildList();

  @override
  Widget buildSuggestions(BuildContext context) => _buildList();

  Widget _buildList() {
    final menuState = ref.watch(menuViewModelProvider);
    final results = menuState.items
        .where((i) => i.name.toLowerCase().contains(query.toLowerCase()))
        .toList();

    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, index) {
        final item = results[index];
        return ListTile(
          title: Text(item.name),
          subtitle: Text(item.price.toCurrency),
          onTap: () => close(context, item.itemId),
        );
      },
    );
  }
}
