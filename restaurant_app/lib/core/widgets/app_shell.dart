import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../routing/app_router.dart';

/// App Shell — provides bottom navigation bar (phone) or navigation rail (tablet).
class AppShell extends StatelessWidget {
  const AppShell({required this.child, super.key});

  final Widget child;

  static const _destinations = [
    _Destination(icon: Icons.dashboard_outlined, selectedIcon: Icons.dashboard, label: 'Dashboard', path: RoutePaths.dashboard),
    _Destination(icon: Icons.receipt_long_outlined, selectedIcon: Icons.receipt_long, label: 'Invoices', path: RoutePaths.invoices),
    _Destination(icon: Icons.people_outline, selectedIcon: Icons.people, label: 'Clients', path: RoutePaths.clients),
    _Destination(icon: Icons.account_balance_outlined, selectedIcon: Icons.account_balance, label: 'Ledger', path: RoutePaths.ledger),
    _Destination(icon: Icons.payments_outlined, selectedIcon: Icons.payments, label: 'Payments', path: RoutePaths.payments),
    _Destination(icon: Icons.restaurant_menu_outlined, selectedIcon: Icons.restaurant_menu, label: 'Menu', path: RoutePaths.menuItems),
    _Destination(icon: Icons.bar_chart_outlined, selectedIcon: Icons.bar_chart, label: 'Reports', path: RoutePaths.reports),
    _Destination(icon: Icons.settings_outlined, selectedIcon: Icons.settings, label: 'Settings', path: RoutePaths.settings),
  ];

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    for (int i = 0; i < _destinations.length; i++) {
      if (location == _destinations[i].path ||
          (i > 0 && location.startsWith(_destinations[i].path))) {
        return i;
      }
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final currentIndex = _currentIndex(context);

    // Tablet/Desktop: use NavigationRail
    if (width >= 600) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              extended: width >= 900,
              selectedIndex: currentIndex,
              onDestinationSelected: (i) =>
                  context.go(_destinations[i].path),
              destinations: _destinations
                  .map(
                    (d) => NavigationRailDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: Text(d.label),
                    ),
                  )
                  .toList(),
            ),
            const VerticalDivider(width: 1, thickness: 1),
            Expanded(child: child),
          ],
        ),
      );
    }

    // Phone: use BottomNavigationBar (show first 5 + More)
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex < 5 ? currentIndex : 4,
        onDestinationSelected: (i) {
          if (i < 5) {
            context.go(_destinations[i].path);
          }
        },
        destinations: [
          ..._destinations.take(4).map(
                (d) => NavigationDestination(
                  icon: Icon(d.icon),
                  selectedIcon: Icon(d.selectedIcon),
                  label: d.label,
                ),
              ),
          NavigationDestination(
            icon: PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz),
              onSelected: (path) => context.go(path),
              itemBuilder: (context) => _destinations
                  .skip(4)
                  .map(
                    (d) => PopupMenuItem(
                      value: d.path,
                      child: Row(
                        children: [
                          Icon(d.icon, size: 20),
                          const SizedBox(width: 12),
                          Text(d.label),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
            label: 'More',
          ),
        ],
      ),
    );
  }
}

class _Destination {
  const _Destination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.path,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final String path;
}
