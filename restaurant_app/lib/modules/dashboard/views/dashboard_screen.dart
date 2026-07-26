import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/extensions/number_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../viewmodel/dashboard_viewmodel.dart';

/// Main dashboard with KPI cards and quick actions.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(dashboardStatsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(dashboardStatsProvider),
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              context.showInfoSnackBar('No new notifications.');
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(dashboardStatsProvider);
          await ref.read(dashboardStatsProvider.future);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Greeting
              Text(
                'Welcome back!',
                style: context.textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Here\'s your business overview',
                style: context.textTheme.bodyMedium?.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),

              // KPI Cards
              _buildKpiGrid(context, statsAsync),
              const SizedBox(height: 24),

              // Quick Actions
              Text('Quick Actions', style: context.textTheme.titleMedium),
              const SizedBox(height: 12),
              _buildQuickActions(context),
              const SizedBox(height: 24),

              // Recent Invoices
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Recent Invoices', style: context.textTheme.titleMedium),
                  TextButton(
                    onPressed: () => context.go('/invoices'),
                    child: const Text('View All'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              statsAsync.when(
                loading: () => const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
                error: (e, _) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('Error loading invoices: $e'),
                  ),
                ),
                data: (s) => s.recentInvoices.isEmpty
                    ? _buildRecentInvoicesPlaceholder(context)
                    : Column(
                        children: s.recentInvoices
                            .map((inv) => Card(
                                  child: ListTile(
                                    onTap: () => context
                                        .push('/invoices/${inv.invoiceId}'),
                                    title: Text(inv.invoiceNumber),
                                    subtitle: Text(
                                        '${inv.clientName} • ${Formatters.invoiceDate(inv.invoiceDate)}'),
                                    trailing: Text(
                                      inv.totalAmount.toCurrency,
                                      style: context.textTheme.titleSmall
                                          ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: context
                                                  .colorScheme.primary),
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
              ),
              const SizedBox(height: 24),

              // Outstanding
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Outstanding Payments', style: context.textTheme.titleMedium),
                  TextButton(
                    onPressed: () => context.go('/ledger'),
                    child: const Text('View All'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _buildOutstandingPlaceholder(context),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/invoices/create'),
        icon: const Icon(Icons.add),
        label: const Text('New Invoice'),
      ),
    );
  }

  Widget _buildKpiGrid(BuildContext context, AsyncValue<DashboardStats> statsAsync) {
    final stats = statsAsync.asData?.value;
    final loading = statsAsync.isLoading;
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 600 ? 4 : 2;
        return GridView.count(
          crossAxisCount: crossAxisCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.4,
          children: [
            _KpiCard(
              title: "Today's Revenue",
              value: loading ? '—' : (stats?.todaysRevenue ?? 0).toCurrency,
              icon: Icons.trending_up,
              color: AppColors.success,
            ),
            _KpiCard(
              title: 'Outstanding',
              value: loading ? '—' : (stats?.outstanding ?? 0).toCurrency,
              icon: Icons.pending_actions,
              color: AppColors.warning,
            ),
            _KpiCard(
              title: 'Invoices (Month)',
              value: loading ? '—' : '${stats?.invoicesThisMonth ?? 0}',
              icon: Icons.receipt_long,
              color: AppColors.info,
            ),
            _KpiCard(
              title: 'Active Clients',
              value: loading ? '—' : '${stats?.activeClients ?? 0}',
              icon: Icons.people,
              color: AppColors.primary,
            ),
          ],
        );
      },
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _QuickAction(
          icon: Icons.receipt_long,
          label: 'New Invoice',
          onTap: () => context.push('/invoices/create'),
        ),
        _QuickAction(
          icon: Icons.payments,
          label: 'Record Payment',
          onTap: () => context.push('/payments/record'),
        ),
        _QuickAction(
          icon: Icons.person_add,
          label: 'Add Client',
          onTap: () => context.push('/clients/add'),
        ),
        _QuickAction(
          icon: Icons.bar_chart,
          label: 'Reports',
          onTap: () => context.go('/reports'),
        ),
      ],
    );
  }

  Widget _buildRecentInvoicesPlaceholder(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(
            'No recent invoices',
            style: context.textTheme.bodyMedium?.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOutstandingPlaceholder(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(
            'No outstanding payments',
            style: context.textTheme.bodyMedium?.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(title, style: context.textTheme.labelSmall,
                      overflow: TextOverflow.ellipsis),
                ),
                Icon(icon, size: 20, color: color),
              ],
            ),
            Text(
              value,
              style: context.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      onPressed: onTap,
    );
  }
}
