import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/ui/theme.dart';
import '../../core/ui/widgets.dart';
import '../profile/profile_providers.dart';

/// Home shows who is signed in (the one member call this phase uses). Balances, loans and shares
/// arrive in Phase 7E-2 and are shown as clearly marked empty states, never as placeholder numbers.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(memberProvider);
    final b = ref.watch(appConfigProvider).branding;
    return RefreshIndicator(
      onRefresh: () async => ref.refresh(memberProvider.future),
      child: ListView(padding: Spacing.page, children: [
        Row(children: [BrandMark(branding: b, size: 44), const SizedBox(width: 12), Expanded(child: Text(b.name, style: Theme.of(context).textTheme.titleMedium))]),
        const SizedBox(height: Spacing.lg),
        me.when(
          loading: () => const LoadingView(label: 'Loading your details'),
          error: (e, _) => SizedBox(height: 240, child: ErrorView(error: e, onRetry: () => ref.invalidate(memberProvider))),
          data: (m) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Semantics(header: true, child: Text('Hello, ${m.name}', style: Theme.of(context).textTheme.headlineSmall)),
            const SizedBox(height: 4),
            Text('Member ${m.memberNumber}', style: Theme.of(context).textTheme.bodyMedium),
          ]),
        ),
        const SizedBox(height: Spacing.lg),
        const Card(child: SizedBox(height: 320, child: EmptyState(icon: Icons.account_balance_wallet_outlined, title: 'Your accounts will appear here', message: 'Balances, recent transactions and loan reminders are not shown yet.', phase: 'Coming in Phase 7E-2'))),
      ]),
    );
  }
}
