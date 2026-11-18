import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/data/auth_models.dart';
import '../features/auth/presentation/auth_controller.dart';
import '../features/auth/presentation/auth_screens.dart';
import '../features/home/home_screen.dart';
import '../features/profile/profile_screens.dart';
import '../features/savings/placeholder_screens.dart';
import '../features/shell/app_shell.dart';

const _protectedPrefixes = ['/home', '/savings', '/loans', '/shares', '/profile'];

/// Where a given authentication state must be. Pure, so it is tested directly.
String? redirectFor(AuthState auth, String location) {
  final isProtected = _protectedPrefixes.any(location.startsWith);
  if (auth is AuthBooting || auth is AuthBootFailed) return location == '/boot' ? null : '/boot';
  if (auth is SignedIn) return (isProtected) ? null : '/home';
  return isProtected || location == '/boot' ? '/welcome' : null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final changes = ValueNotifier<int>(0);
  ref.listen<AuthState>(authControllerProvider, (_, _) => changes.value++);
  ref.onDispose(changes.dispose);
  final router = GoRouter(
    initialLocation: '/boot',
    refreshListenable: changes,
    redirect: (context, state) => redirectFor(ref.read(authControllerProvider), state.matchedLocation),
    routes: [
      GoRoute(path: '/boot', builder: (_, _) => const BootScreen()),
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/otp/start/:flow', builder: (_, s) => OtpStartScreen(key: ValueKey(s.pathParameters['flow']), flow: flowOf(s.pathParameters['flow']))),
      GoRoute(path: '/otp/verify', builder: (_, _) => const OtpVerifyScreen()),
      GoRoute(path: '/otp/credential', builder: (_, _) => const CredentialScreen()),
      GoRoute(path: '/otp/done', builder: (_, s) => FlowDoneScreen(result: s.extra is EnrolmentStatus ? s.extra as EnrolmentStatus : null)),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, _) => const HomeScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/savings', builder: (_, _) => const SavingsScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/loans', builder: (_, _) => const LoansScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/shares', builder: (_, _) => const SharesScreen())]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen(), routes: [
              GoRoute(path: 'devices', builder: (_, _) => const DevicesScreen()),
              GoRoute(path: 'credential', builder: (_, _) => const ChangeCredentialScreen()),
            ]),
          ]),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
