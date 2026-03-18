import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../modules/auth/views/login_screen.dart';
import '../../modules/auth/views/pin_login_screen.dart';
import '../../modules/dashboard/views/dashboard_screen.dart';
import '../../modules/invoice/views/invoice_list_screen.dart';
import '../../modules/invoice/views/create_invoice_screen.dart';
import '../../modules/invoice/views/invoice_detail_screen.dart';
import '../../modules/clients/views/client_list_screen.dart';
import '../../modules/clients/views/client_detail_screen.dart';
import '../../modules/clients/views/add_client_screen.dart';
import '../../modules/ledger/views/ledger_screen.dart';
import '../../modules/ledger/views/client_ledger_screen.dart';
import '../../modules/payments/views/payment_list_screen.dart';
import '../../modules/payments/views/record_payment_screen.dart';
import '../../modules/menu/views/menu_list_screen.dart';
import '../../modules/menu/views/add_menu_item_screen.dart';
import '../../modules/reports/views/reports_screen.dart';
import '../../modules/reports/views/report_detail_screen.dart';
import '../../modules/settings/views/settings_screen.dart';
import '../widgets/app_shell.dart';

/// Route path constants.
class RoutePaths {
  const RoutePaths._();

  static const String login = '/login';
  static const String pinLogin = '/pin-login';
  static const String dashboard = '/';
  static const String invoices = '/invoices';
  static const String createInvoice = '/invoices/create';
  static const String invoiceDetail = '/invoices/:id';
  static const String clients = '/clients';
  static const String addClient = '/clients/add';
  static const String clientDetail = '/clients/:id';
  static const String ledger = '/ledger';
  static const String clientLedger = '/ledger/:clientId';
  static const String payments = '/payments';
  static const String recordPayment = '/payments/record';
  static const String menuItems = '/menu';
  static const String addMenuItem = '/menu/add';
  static const String reports = '/reports';
  static const String reportDetail = '/reports/:type';
  static const String settings = '/settings';
}

/// Navigation keys for shell routes.
final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

/// GoRouter configuration with shell route for bottom navigation.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: RoutePaths.dashboard,
    debugLogDiagnostics: true,
    routes: [
      // ── Auth Routes (no shell) ──────────────────────────────────────
      GoRoute(
        path: RoutePaths.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: RoutePaths.pinLogin,
        builder: (context, state) => const PinLoginScreen(),
      ),

      // ── Main App Shell ──────────────────────────────────────────────
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          // Dashboard
          GoRoute(
            path: RoutePaths.dashboard,
            pageBuilder: (context, state) => const NoTransitionPage(
              child: DashboardScreen(),
            ),
          ),

          // Invoices
          GoRoute(
            path: RoutePaths.invoices,
            pageBuilder: (context, state) => const NoTransitionPage(
              child: InvoiceListScreen(),
            ),
            routes: [
              GoRoute(
                path: 'create',
                parentNavigatorKey: _rootNavigatorKey,
                builder: (context, state) => const CreateInvoiceScreen(),
              ),
              GoRoute(
                path: ':id',
                parentNavigatorKey: _rootNavigatorKey,
                builder: (context, state) => InvoiceDetailScreen(
                  invoiceId: state.pathParameters['id']!,
                ),
              ),
            ],
          ),

          // Clients
          GoRoute(
            path: RoutePaths.clients,
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ClientListScreen(),
            ),
            routes: [
              GoRoute(
                path: 'add',
                parentNavigatorKey: _rootNavigatorKey,
                builder: (context, state) => const AddClientScreen(),
              ),
              GoRoute(
                path: ':id',
                parentNavigatorKey: _rootNavigatorKey,
                builder: (context, state) => ClientDetailScreen(
                  clientId: state.pathParameters['id']!,
                ),
              ),
            ],
          ),

          // Ledger
          GoRoute(
            path: RoutePaths.ledger,
            pageBuilder: (context, state) => const NoTransitionPage(
              child: LedgerScreen(),
            ),
            routes: [
              GoRoute(
                path: ':clientId',
                parentNavigatorKey: _rootNavigatorKey,
                builder: (context, state) => ClientLedgerScreen(
                  clientId: state.pathParameters['clientId']!,
                ),
              ),
            ],
          ),

          // Payments
          GoRoute(
            path: RoutePaths.payments,
            pageBuilder: (context, state) => const NoTransitionPage(
              child: PaymentListScreen(),
            ),
            routes: [
              GoRoute(
                path: 'record',
                parentNavigatorKey: _rootNavigatorKey,
                builder: (context, state) => const RecordPaymentScreen(),
              ),
            ],
          ),

          // Menu Items
          GoRoute(
            path: RoutePaths.menuItems,
            pageBuilder: (context, state) => const NoTransitionPage(
              child: MenuListScreen(),
            ),
            routes: [
              GoRoute(
                path: 'add',
                parentNavigatorKey: _rootNavigatorKey,
                builder: (context, state) => const AddMenuItemScreen(),
              ),
            ],
          ),

          // Reports
          GoRoute(
            path: RoutePaths.reports,
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ReportsScreen(),
            ),
            routes: [
              GoRoute(
                path: ':type',
                parentNavigatorKey: _rootNavigatorKey,
                builder: (context, state) => ReportDetailScreen(
                  reportType: state.pathParameters['type']!,
                ),
              ),
            ],
          ),

          // Settings
          GoRoute(
            path: RoutePaths.settings,
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SettingsScreen(),
            ),
          ),
        ],
      ),
    ],
  );
});
