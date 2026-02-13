import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:salon_management/core/auth/auth_provider.dart';
import 'package:salon_management/core/theme/app_theme.dart';
import 'package:salon_management/features/auth/login_screen.dart';
import 'package:salon_management/features/auth/register_screen.dart';
import 'package:salon_management/features/home/home_screen.dart';
import 'package:salon_management/features/sales/sales_screen.dart';
import 'package:salon_management/features/expenses/expenses_screen.dart';
import 'package:salon_management/features/purchases/purchases_screen.dart';
import 'package:salon_management/features/reports/reports_screen.dart';
import 'package:salon_management/features/settings/settings_screen.dart';
import 'package:salon_management/features/sales/add_sale_screen.dart';
import 'package:salon_management/features/expenses/add_expense_screen.dart';
import 'package:salon_management/features/purchases/add_purchase_screen.dart';
import 'package:salon_management/features/settings/categories_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
// Each branch has its own Navigator; routes must use their branch's key.
final _branchHomeKey = GlobalKey<NavigatorState>();
final _branchSalesKey = GlobalKey<NavigatorState>();
final _branchExpensesKey = GlobalKey<NavigatorState>();
final _branchPurchasesKey = GlobalKey<NavigatorState>();
final _branchReportsKey = GlobalKey<NavigatorState>();
final _branchSettingsKey = GlobalKey<NavigatorState>();

GoRouter createAppRouter(BuildContext context) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    redirect: (context, state) {
      final auth = context.read<AuthProvider>();
      final isAuthRoute = state.matchedLocation == '/login' || state.matchedLocation == '/register';
      if (!auth.isAuthenticated && !isAuthRoute) return '/login';
      if (auth.isAuthenticated && isAuthRoute) return '/';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (_, __) => const RegisterScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            navigatorKey: _branchHomeKey,
            routes: [
              GoRoute(
                path: '/',
                parentNavigatorKey: _branchHomeKey,
                builder: (_, __) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _branchSalesKey,
            routes: [
              GoRoute(
                path: '/sales',
                parentNavigatorKey: _branchSalesKey,
                builder: (_, __) => const SalesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _branchExpensesKey,
            routes: [
              GoRoute(
                path: '/expenses',
                parentNavigatorKey: _branchExpensesKey,
                builder: (_, __) => const ExpensesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _branchPurchasesKey,
            routes: [
              GoRoute(
                path: '/purchases',
                parentNavigatorKey: _branchPurchasesKey,
                builder: (_, __) => const PurchasesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _branchReportsKey,
            routes: [
              GoRoute(
                path: '/reports',
                parentNavigatorKey: _branchReportsKey,
                builder: (_, __) => const ReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _branchSettingsKey,
            routes: [
              GoRoute(
                path: '/settings',
                parentNavigatorKey: _branchSettingsKey,
                builder: (_, __) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/sales/add',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, __) => const AddSaleScreen(),
      ),
      GoRoute(
        path: '/expenses/add',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, __) => const AddExpenseScreen(),
      ),
      GoRoute(
        path: '/purchases/add',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, __) => const AddPurchaseScreen(),
      ),
      GoRoute(
        path: '/settings/categories',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, __) => const CategoriesScreen(),
      ),
    ],
  );
}

class MainShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainShell({super.key, required this.navigationShell});

  static const _sectionLabels = ['Home', 'Sales', 'Expenses', 'Purchases', 'Reports', 'Settings'];

  static const _addRoutes = {
    1: '/sales/add',
    2: '/expenses/add',
    3: '/purchases/add',
  };

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final salonName = auth.salonName ?? 'My Salon';
    final index = navigationShell.currentIndex;
    final section = _sectionLabels[index];
    final addRoute = _addRoutes[index];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(salonName),
            Text(
              section,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        toolbarHeight: 64,
        actions: [
          if (addRoute != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton.filled(
                icon: const Icon(Icons.add_rounded, size: 20),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primaryLight,
                  foregroundColor: AppColors.primaryDark,
                ),
                onPressed: () => context.push(addRoute),
              ),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.divider),
        ),
      ),
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.divider, width: 1)),
        ),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (i) {
            final path = ['/', '/sales', '/expenses', '/purchases', '/reports', '/settings'][i];
            context.go(path);
            navigationShell.goBranch(i);
          },
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.point_of_sale_outlined), selectedIcon: Icon(Icons.point_of_sale), label: 'Sales'),
            NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Expenses'),
            NavigationDestination(icon: Icon(Icons.shopping_bag_outlined), selectedIcon: Icon(Icons.shopping_bag_rounded), label: 'Purchases'),
            NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights_rounded), label: 'Reports'),
            NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings_rounded), label: 'Settings'),
          ],
        ),
      ),
    );
  }
}
