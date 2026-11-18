import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../l10n/app_localizations.dart';

enum ShellTab { home, savings, loans, shares, profile }

/// The tabs this SACCO shows, in order. Home and Profile are always present; Savings, Loans and
/// Shares follow the installation's module switches.
List<ShellTab> enabledTabs(Features f) => [
      ShellTab.home,
      if (f.savings) ShellTab.savings,
      if (f.loans) ShellTab.loans,
      if (f.shares) ShellTab.shares,
      ShellTab.profile,
    ];

/// The signed-in shell: one bottom-navigation tab per enabled module.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell, required this.tabs});
  final StatefulNavigationShell navigationShell;
  final List<ShellTab> tabs;

  static ({IconData icon, IconData selected, String label}) describe(ShellTab t, AppLocalizations l) => switch (t) {
        ShellTab.home => (icon: Icons.home_outlined, selected: Icons.home, label: l.navHome),
        ShellTab.savings => (icon: Icons.savings_outlined, selected: Icons.savings, label: l.navSavings),
        ShellTab.loans => (icon: Icons.request_quote_outlined, selected: Icons.request_quote, label: l.navLoans),
        ShellTab.shares => (icon: Icons.pie_chart_outline, selected: Icons.pie_chart, label: l.navShares),
        ShellTab.profile => (icon: Icons.person_outline, selected: Icons.person, label: l.navProfile),
      };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(child: navigationShell),
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (i) => navigationShell.goBranch(i, initialLocation: i == navigationShell.currentIndex),
        destinations: [
          for (final t in tabs)
            () {
              final d = describe(t, l);
              return NavigationDestination(icon: Icon(d.icon), selectedIcon: Icon(d.selected), label: d.label);
            }(),
        ],
      ),
    );
  }
}
