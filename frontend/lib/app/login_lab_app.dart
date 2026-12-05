import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/state/providers.dart';
import '../core/theme/app_theme.dart';
import '../features/attack_lab/attack_lab_page.dart';
import '../features/auth/login_page.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/event_logs/event_logs_page.dart';
import '../features/security_controls/security_controls_page.dart';
import '../features/shell/app_shell.dart';
import '../features/simulation_history/history_page.dart';

/// Cross-fade with a small upward drift. The outgoing page fades via the
/// secondary animation so the two never stack visibly.
CustomTransitionPage<void> _page(GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      transitionDuration: const Duration(milliseconds: 260),
      reverseTransitionDuration: const Duration(milliseconds: 160),
      child: ContentFrame(child: child),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = animation.drive(CurveTween(curve: Curves.easeOutCubic));
        return FadeTransition(
          opacity: secondaryAnimation.drive(
            Tween<double>(begin: 1, end: 0),
          ),
          child: FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: curved.drive(
                Tween<Offset>(
                  begin: const Offset(0, .02),
                  end: Offset.zero,
                ),
              ),
              child: child,
            ),
          ),
        );
      },
    );

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefresh(ref);
  ref.onDispose(refresh.dispose);
  return GoRouter(
    initialLocation: '/dashboard',
    refreshListenable: refresh,
    redirect: (context, state) {
      final signedIn = ref.read(authProvider).authenticated;
      if (!signedIn && state.matchedLocation != '/login') return '/login';
      if (signedIn && state.matchedLocation == '/login') return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => CustomTransitionPage<void>(
          key: state.pageKey,
          transitionDuration: const Duration(milliseconds: 300),
          child: const LoginPage(),
          transitionsBuilder: (context, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            pageBuilder: (context, state) =>
                _page(state, const DashboardPage()),
          ),
          GoRoute(
            path: '/lab',
            pageBuilder: (context, state) =>
                _page(state, const AttackLabPage()),
          ),
          GoRoute(
            path: '/controls',
            pageBuilder: (context, state) =>
                _page(state, const SecurityControlsPage()),
          ),
          GoRoute(
            path: '/events',
            pageBuilder: (context, state) =>
                _page(state, const EventLogsPage()),
          ),
          GoRoute(
            path: '/history',
            pageBuilder: (context, state) => _page(state, const HistoryPage()),
          ),
          GoRoute(
            path: '/history/:id',
            pageBuilder: (context, state) => _page(
              state,
              HistoryDetailPage(id: state.pathParameters['id']!),
            ),
          ),
        ],
      ),
    ],
  );
});

class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Ref ref) {
    ref.listen(authProvider, (_, _) => notifyListeners());
  }
}

class LoginLabApp extends ConsumerWidget {
  const LoginLabApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'LoginLab',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    routerConfig: ref.watch(routerProvider),
  );
}