import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The signed-in shell: Home, Savings, Loans, Shares and Profile.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  static const destinations = <({IconData icon, IconData selected, String label})>[
    (icon: Icons.home_outlined, selected: Icons.home, label: 'Home'),
    (icon: Icons.savings_outlined, selected: Icons.savings, label: 'Savings'),
    (icon: Icons.request_quote_outlined, selected: Icons.request_quote, label: 'Loans'),
    (icon: Icons.pie_chart_outline, selected: Icons.pie_chart, label: 'Shares'),
    (icon: Icons.person_outline, selected: Icons.person, label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(child: navigationShell),
        bottomNavigationBar: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (i) => navigationShell.goBranch(i, initialLocation: i == navigationShell.currentIndex),
          destinations: [for (final d in destinations) NavigationDestination(icon: Icon(d.icon), selectedIcon: Icon(d.selected), label: d.label)],
        ),
      );
}
