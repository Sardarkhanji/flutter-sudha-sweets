import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';

/// Root application widget.
class RestaurantBillingApp extends ConsumerWidget {
  const RestaurantBillingApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Restaurant Billing',
      debugShowCheckedModeBanner: false,

      // Material 3 theme
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,

      // GoRouter
      routerConfig: router,

      // Localization (add when needed)
      // localizationsDelegates: [...],
      // supportedLocales: [...],
    );
  }
}
