import 'dart:async'; // ✅ Added missing import
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'firebase_options.dart';
import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'screens/login_screen.dart';
import 'screens/schedule_screen.dart';
import 'screens/salary_screen.dart';
import 'screens/profile_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const ProviderScope(child: RetailManagerApp()));
}

class RetailManagerApp extends ConsumerWidget {
  const RetailManagerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    return MaterialApp.router(
      title: 'Retail Manager',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en'), Locale('ru')],
      routerConfig: GoRouter(
        initialLocation: '/login',
        refreshListenable: GoRouterRefreshStream(
            ref.read(authProvider.notifier).authStateChanges),
        routes: [
          GoRoute(
            path: '/login',
            builder: (context, state) => const LoginScreen(),
            redirect: (context, state) {
              if (authState is AuthStateAuthenticated) return '/schedule';
              return null;
            },
          ),
          ShellRoute(
            builder: (context, state, child) {
              if (authState is! AuthStateAuthenticated) {
                return const LoginScreen();
              }
              return _MainScaffold(child: child);
            },
            routes: [
              GoRoute(
                path: '/schedule',
                builder: (context, state) => const ScheduleScreen(),
              ),
              GoRoute(
                path: '/salary',
                builder: (context, state) => const SalaryScreen(),
              ),
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
        errorBuilder: (context, state) => Scaffold(
          body: Center(child: Text('Error: ${state.error}')),
        ),
      ),
    );
  }
}

class _MainScaffold extends StatelessWidget {
  final Widget child;
  const _MainScaffold({required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: child),
      bottomNavigationBar: NavigationBar(
        onDestinationSelected: (int index) {
          switch (index) {
            case 0:
              context.go('/schedule');
              break;
            case 1:
              context.go('/salary');
              break;
            case 2:
              context.go('/profile');
              break;
          }
        },
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.calendar_today), label: 'Schedule'),
          NavigationDestination(
              icon: Icon(Icons.attach_money), label: 'Salary'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
        ],
        selectedIndex: _getSelectedIndex(context),
      ),
    );
  }

  int _getSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    if (location.contains('salary')) return 1;
    if (location.contains('profile')) return 2;
    return 0;
  }
}

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen(
          (dynamic _) => notifyListeners(),
        );
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
