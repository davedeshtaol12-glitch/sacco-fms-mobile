import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/ui/theme.dart';
import '../../core/ui/widgets.dart';
import '../finance/data/finance_models.dart';
import '../finance/data/finance_providers.dart';
import '../finance/ui/finance_widgets.dart';
import '../transfers/ui/transfer_entry.dart';

/// The member's dashboard. Everything on it is read from `GET /dashboard`: totals, accounts, loans,
/// shares and recent transactions are the SACCO's figures, not calculated here.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cfg = ref.watch(appConfigProvider);
    final value = ref.watch(dashboardProvider);
    final l = tr(context);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
        child: Row(children: [
          BrandMark(branding: cfg.branding, size: 40),
          const SizedBox(width: 12),
          Expanded(child: Text(cfg.branding.name, style: Theme.of(context).textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis)),
          if (cfg.features.notifications) const _BellButton(),
        ]),
      ),
      Expanded(
        child: AsyncBody<Dashboard>(
          value: value,
          loadingLabel: l.loadingDashboard,
          onRetry: () => ref.invalidate(dashboardProvider),
          builder: (context, d) => RefreshIndicator(onRefresh: () async => ref.refresh(dashboardProvider.future), child: _Body(d)),
        ),
      ),
    ]);
  }
}

class _BellButton extends ConsumerWidget {
  const _BellButton();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = tr(context);
    final unread = ref.watch(unreadCountProvider).value ?? 0;
    return IconButton(
      tooltip: unread > 0 ? l.notificationsUnread(unread) : l.notifications,
      onPressed: () => context.push('/notifications'),
      icon: Badge(isLabelVisible: unread > 0, label: Text('$unread'), child: const Icon(Icons.notifications_outlined)),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body(this.d);
  final Dashboard d;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = tr(context), f = ref.formats(context), t = Theme.of(context), cfg = ref.watch(appConfigProvider), feat = cfg.features;
    final s = t.colorScheme;
    final hasMoney = d.accounts.isNotEmpty || d.loans.isNotEmpty || d.shares.isNotEmpty;
    return ListView(padding: Spacing.page, physics: const AlwaysScrollableScrollPhysics(), children: [
      Semantics(header: true, child: Text(l.greeting(d.memberName), style: t.textTheme.headlineSmall)),
      const SizedBox(height: 2),
      Text(l.memberNumberLine(d.memberNumber), style: t.textTheme.bodyMedium),
      const SizedBox(height: Spacing.md),
      if (feat.savings)
        Card(
          color: s.primaryContainer,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(
                label: '${l.totalSavings}: ${f.m(d.totals.savingsBalance)}',
                excludeSemantics: true,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l.totalSavings, style: t.textTheme.bodyMedium?.copyWith(color: s.onPrimaryContainer)),
                  const SizedBox(height: 4),
                  FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(f.m(d.totals.savingsBalance), style: t.textTheme.displaySmall?.copyWith(color: s.onPrimaryContainer, fontWeight: FontWeight.w800, letterSpacing: -0.5))),
                ]),
              ),
              Text(l.accountsCount(d.accounts.length), style: t.textTheme.bodySmall?.copyWith(color: s.onPrimaryContainer)),
            ]),
          ),
        ),
      const SizedBox(height: Spacing.md),
      if (feat.loans || feat.shares)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (feat.loans) Expanded(child: Card(child: Padding(padding: const EdgeInsets.all(16), child: Figure(label: l.loansOutstanding, value: d.totals.loanOutstanding)))),
          if (feat.loans && feat.shares) const SizedBox(width: 12),
          if (feat.shares) Expanded(child: Card(child: Padding(padding: const EdgeInsets.all(16), child: Figure(label: l.shareCapital, value: d.totals.sharesValue)))),
        ]),
      if (feat.loans && !d.totals.loanOverdue.isZero) ...[
        const SizedBox(height: Spacing.md),
        InkWell(
          onTap: () => context.go('/loans'),
          child: InlineBanner(message: l.overdueBanner(f.m(d.totals.loanOverdue)), icon: Icons.warning_amber_rounded),
        ),
      ],
      if (!hasMoney) ...[
        const SizedBox(height: Spacing.lg),
        Card(child: SizedBox(height: 220, child: EmptyState(icon: Icons.account_balance_wallet_outlined, title: l.dashboardEmptyTitle, message: l.dashboardEmptyMessage))),
      ] else ...[
        SectionHeader(l.whereYourMoneyIs),
        ProportionBars(entries: [
          if (feat.savings) (label: l.navSavings, value: d.totals.savingsBalance, color: s.primary, text: f.m(d.totals.savingsBalance)),
          if (feat.shares) (label: l.shareCapital, value: d.totals.sharesValue, color: s.secondary, text: f.m(d.totals.sharesValue)),
          if (feat.loans) (label: l.loansOutstanding, value: d.totals.loanOutstanding, color: s.error, text: f.m(d.totals.loanOutstanding)),
        ]),
      ],
      SectionHeader(l.quickLinks),
      Wrap(spacing: 8, runSpacing: 8, children: [
        if (feat.savings) ActionChip(avatar: const Icon(Icons.savings_outlined, size: 18), label: Text(l.navSavings), onPressed: () => context.go('/savings')),
        if (feat.loans) ActionChip(avatar: const Icon(Icons.request_quote_outlined, size: 18), label: Text(l.navLoans), onPressed: () => context.go('/loans')),
        if (feat.shares) ActionChip(avatar: const Icon(Icons.pie_chart_outline, size: 18), label: Text(l.navShares), onPressed: () => context.go('/shares')),
        const TransferHomeChip(),
        ActionChip(avatar: const Icon(Icons.description_outlined, size: 18), label: Text(l.statements), onPressed: () => context.push('/statements')),
      ]),
      if (feat.savings) ...[
        SectionHeader(l.recentTransactions, action: d.recent.isEmpty ? null : TextButton(onPressed: () => context.go('/savings'), child: Text(l.seeAll))),
        if (d.recent.isEmpty)
          Card(child: Padding(padding: const EdgeInsets.all(20), child: Text(l.noTransactionsYet, style: t.textTheme.bodyMedium)))
        else
          Card(child: Column(children: [for (final x in d.recent.take(5)) TransactionTile(x)])),
      ],
      const SizedBox(height: Spacing.lg),
      Text(l.asOf(f.dates.date(d.asOf)), style: t.textTheme.bodySmall, textAlign: TextAlign.center),
    ]);
  }
}
