import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/extensions/number_extensions.dart';
import '../../../database/models/client_model.dart';
import '../viewmodel/client_viewmodel.dart';

class ClientListScreen extends ConsumerWidget {
  const ClientListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(clientViewModelProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Clients'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {/* search delegate */},
          ),
        ],
      ),
      body: Column(
        children: [
          // Type filter
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: state.selectedType == null,
                  onSelected: (_) =>
                      ref.read(clientViewModelProvider.notifier).filterByType(null),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Private'),
                  selected: state.selectedType == ClientTypeEnum.private_,
                  onSelected: (_) =>
                      ref.read(clientViewModelProvider.notifier).filterByType(ClientTypeEnum.private_),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Government'),
                  selected: state.selectedType == ClientTypeEnum.government,
                  onSelected: (_) =>
                      ref.read(clientViewModelProvider.notifier).filterByType(ClientTypeEnum.government),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : state.filteredClients.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.people_outline, size: 64,
                              color: context.colorScheme.onSurfaceVariant.withOpacity(0.4)),
                            const SizedBox(height: 16),
                            const Text('No clients found'),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: state.filteredClients.length,
                        itemBuilder: (context, index) {
                          final client = state.filteredClients[index];
                          return _ClientCard(client: client);
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/clients/add'),
        icon: const Icon(Icons.person_add),
        label: const Text('Add Client'),
      ),
    );
  }
}

class _ClientCard extends StatelessWidget {
  const _ClientCard({required this.client});

  final ClientModel client;

  @override
  Widget build(BuildContext context) {
    final isGovt = client.clientType == ClientTypeEnum.government;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isGovt
              ? context.colorScheme.tertiaryContainer
              : context.colorScheme.primaryContainer,
          child: Icon(
            isGovt ? Icons.account_balance : Icons.person,
            color: isGovt
                ? context.colorScheme.onTertiaryContainer
                : context.colorScheme.onPrimaryContainer,
          ),
        ),
        title: Text(client.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (client.departmentName != null)
              Text(client.departmentName!, style: context.textTheme.bodySmall),
            if (client.phone != null)
              Text(client.phone!, style: context.textTheme.bodySmall),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              'Due: ${client.outstandingBalance.toCurrency}',
              style: context.textTheme.labelMedium?.copyWith(
                color: client.outstandingBalance > 0
                    ? context.colorScheme.error
                    : context.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              isGovt ? 'Govt' : 'Private',
              style: context.textTheme.labelSmall,
            ),
          ],
        ),
        onTap: () {
          context.push('/clients/${client.clientId}');
        },
      ),
    );
  }
}
