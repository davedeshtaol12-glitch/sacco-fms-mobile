import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/config/app_config.dart';
import '../features/auth/data/auth_models.dart';
import '../features/auth/presentation/auth_controller.dart';
import '../features/auth/presentation/auth_screens.dart';
import '../features/finance/ui/member_statement_screen.dart';
import '../features/home/home_screen.dart';
import '../features/loans/loans_screens.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/profile/profile_screens.dart';
import '../features/profile/upgrade_key_screen.dart';
import '../features/savings/savings_screens.dart';
import '../features/shares/shares_screens.dart';
import '../features/shell/app_shell.dart';
import '../features/transfers/ui/transfer_result.dart';
import '../features/transfers/ui/transfer_screen.dart';
import 'providers.dart';

const _protectedPrefixes = ['/home', '/savings', '/loans', '/shares', '/profile', '/notifications', '/statements', '/transfers'];

/// Where a given authentication state (and the installation's module switches) puts the member. Pure, so it is tested directly.
String? redirectFor(AuthState auth, String location, {Features features = const Features()}) {
  final isProtected = _protectedPrefixes.any(location.startsWith);
  if (auth is AuthBooting || auth is AuthBootFailed) return location == '/boot' ? null : '/boot';
  if (auth is SignedIn) {
    if (!isProtected) return '/home';
    if ((location.startsWith('/transfers') && !(features.transfers && features.savings)) || (location.startsWith('/savings') && !features.savings) || (location.startsWith('/loans') && !features.loans) || (location.startsWith('/shares') && !features.shares) || (location.startsWith('/notifications') && !features.notifications)) return '/home';
    return null;
  }
  return isProtected || location == '/boot' ? '/welcome' : null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final changes = ValueNotifier<int>(0);
  ref.listen<AuthState>(authControllerProvider, (_, _) => changes.value++);
  ref.onDispose(changes.dispose);
  final features = ref.watch(appConfigProvider).features;
  final tabs = enabledTabs(features);

  StatefulShellBranch branch(ShellTab t) => switch (t) {
        ShellTab.home => StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, _) => const HomeScreen())]),
        ShellTab.savings => StatefulShellBranch(routes: [
            GoRoute(path: '/savings', builder: (_, _) => const SavingsScreen(), routes: [
              GoRoute(path: ':id', builder: (_, s) => AccountDetailScreen(accountId: s.pathParameters['id']!), routes: [
                GoRoute(path: 'statement', builder: (_, s) => AccountStatementScreen(accountId: s.pathParameters['id']!)),
              ]),
            ]),
          ]),
        ShellTab.loans => StatefulShellBranch(routes: [
            GoRoute(path: '/loans', builder: (_, _) => const LoansScreen(), routes: [GoRoute(path: ':id', builder: (_, s) => LoanDetailScreen(loanId: s.pathParameters['id']!))]),
          ]),
        ShellTab.shares => StatefulShellBranch(routes: [
            GoRoute(path: '/shares', builder: (_, _) => const SharesScreen(), routes: [GoRoute(path: ':id', builder: (_, s) => ShareAccountScreen(accountId: s.pathParameters['id']!))]),
          ]),
        ShellTab.profile => StatefulShellBranch(routes: [
            GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen(), routes: [
              GoRoute(path: 'devices', builder: (_, _) => const DevicesScreen()),
              GoRoute(path: 'credential', builder: (_, _) => const ChangeCredentialScreen()),
              GoRoute(path: 'upgrade-key', builder: (_, _) => const UpgradeKeyScreen()),
            ]),
          ]),
      };

  final router = GoRouter(
    initialLocation: '/boot',
    refreshListenable: changes,
    redirect: (context, state) => redirectFor(ref.read(authControllerProvider), state.matchedLocation, features: features),
    routes: [
      GoRoute(path: '/boot', builder: (_, _) => const BootScreen()),
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/otp/start/:flow', builder: (_, s) => OtpStartScreen(key: ValueKey(s.pathParameters['flow']), flow: flowOf(s.pathParameters['flow']))),
      GoRoute(path: '/otp/verify', builder: (_, _) => const OtpVerifyScreen()),
      GoRoute(path: '/otp/credential', builder: (_, _) => const CredentialScreen()),
      GoRoute(path: '/otp/done', builder: (_, s) => FlowDoneScreen(result: s.extra is EnrolmentStatus ? s.extra as EnrolmentStatus : null)),
      GoRoute(path: '/notifications', builder: (_, _) => const NotificationsScreen()),
      GoRoute(path: '/statements', builder: (_, _) => const MemberStatementScreen()),
      GoRoute(path: '/transfers', builder: (_, s) => TransferScreen(fromAccountId: s.uri.queryParameters['from']), routes: [
        GoRoute(path: 'history', builder: (_, _) => const TransferHistoryScreen(), routes: [GoRoute(path: ':id', builder: (_, s) => TransferDetailScreen(id: s.pathParameters['id']!))]),
      ]),
      StatefulShellRoute.indexedStack(builder: (_, _, shell) => AppShell(navigationShell: shell, tabs: tabs), branches: [for (final t in tabs) branch(t)]),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
