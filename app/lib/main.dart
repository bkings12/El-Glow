import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:salon_management/core/auth/auth_provider.dart';
import 'package:salon_management/core/theme/app_theme.dart';
import 'package:salon_management/core/router/app_router.dart';

void main() {
  runApp(const SalonApp());
}

class SalonApp extends StatelessWidget {
  const SalonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: const _AuthRestoreWrapper(),
    );
  }
}

/// Restores token from storage before showing the router so refresh doesn't log out.
class _AuthRestoreWrapper extends StatefulWidget {
  const _AuthRestoreWrapper();

  @override
  State<_AuthRestoreWrapper> createState() => _AuthRestoreWrapperState();
}

class _AuthRestoreWrapperState extends State<_AuthRestoreWrapper> {
  bool _restored = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<AuthProvider>().loadStoredAuth();
      if (mounted) setState(() => _restored = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_restored) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    return MaterialApp.router(
      title: 'ElGlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: createAppRouter(context),
    );
  }
}
