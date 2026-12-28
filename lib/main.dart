import 'dart:async';

import 'package:flutter/material.dart';

import 'routes.dart';
import 'services/auth_service.dart';
import 'theme/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthService.initialize();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<void>? _authSubscription;

  /// User already taken to their first screen, so that later events for the
  /// same session (token refresh, other tabs) don't navigate again.
  String? _enteredUserId;

  @override
  void initState() {
    super.initState();
    // After the first frame, so the navigator exists when events arrive.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _authSubscription = AuthService.changes.listen(
        (state) {
          final user = state.session?.user;
          if (user?.id == _enteredUserId) return;
          _enteredUserId = user?.id;
          _navigatorKey.currentState?.pushNamedAndRemoveUntil(
            user == null ? AppRoutes.login : AuthService.routeFor(user),
            (_) => false,
          );
        },
        // E.g. the user cancelled on Google's page.
        onError: (Object error) => _messengerKey.currentState?.showSnackBar(
          SnackBar(content: Text(AuthService.messageFor(error))),
        ),
      );
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FletesFlex',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _messengerKey,
      initialRoute: AppRoutes.splash,
      routes: AppRoutes.table,
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        return ColoredBox(
          color: AppColors.border,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.maxContentWidth,
              ),
              child: child,
            ),
          ),
        );
      },
    );
  }
}
