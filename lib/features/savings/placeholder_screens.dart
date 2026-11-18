import 'package:flutter/material.dart';

import '../../core/ui/widgets.dart';

class SavingsScreen extends StatelessWidget {
  const SavingsScreen({super.key});
  @override
  Widget build(BuildContext context) => const EmptyState(icon: Icons.savings_outlined, title: 'Savings', message: 'Your savings accounts, balances and statements will appear here.', phase: 'Coming in Phase 7E-2');
}

class LoansScreen extends StatelessWidget {
  const LoansScreen({super.key});
  @override
  Widget build(BuildContext context) => const EmptyState(icon: Icons.request_quote_outlined, title: 'Loans', message: 'Your loans, repayment schedules and arrears will appear here.', phase: 'Coming in Phase 7E-2');
}

class SharesScreen extends StatelessWidget {
  const SharesScreen({super.key});
  @override
  Widget build(BuildContext context) => const EmptyState(icon: Icons.pie_chart_outline, title: 'Shares', message: 'Your shareholding and dividends will appear here.', phase: 'Coming in Phase 7E-2');
}
