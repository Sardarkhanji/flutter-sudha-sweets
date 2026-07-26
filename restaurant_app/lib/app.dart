import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/auth/auth_service.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'modules/auth/views/login_gate_screen.dart';

/// Root application widget.
class RestaurantBillingApp extends ConsumerWidget {
  const RestaurantBillingApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final router = ref.watch(appRouterProvider);

    // While checking saved credentials, show a splash.
    if (authState.checking) {
      return MaterialApp(
        title: 'Sai Sudha Sweets',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        home: const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    // Not logged in → show login.
    if (!authState.isLoggedIn) {
      return MaterialApp(
        title: 'Sai Sudha Sweets',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        home: const LoginGateScreen(),
      );
    }

    // Logged in → normal router.
    return MaterialApp.router(
      title: 'Sai Sudha Sweets',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}
