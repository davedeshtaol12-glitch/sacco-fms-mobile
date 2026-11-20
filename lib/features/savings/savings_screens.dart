import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/ui/theme.dart';
import '../../core/ui/widgets.dart';
import '../finance/data/finance_models.dart';
import '../finance/data/finance_providers.dart';
import '../finance/ui/finance_widgets.dart';
import '../transfers/ui/transfer_entry.dart';

/// Savings accounts of the signed-in member, from `GET /savings/accounts`.
class SavingsScreen extends ConsumerWidget {
  const SavingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = tr(context);
    return Column(children: [
      Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 0), child: Semantics(header: true, child: Text(l.navSavings, style: Theme.of(context).textTheme.headlineSmall)))),
      const TransferEntryBar(),
      Expanded(
        child: AsyncBody<List<SavingsAccount>>(
          value: ref.watch(accountsProvider),
          onRetry: () => ref.invalidate(accountsProvider),
          builder: (context, list) => RefreshIndicator(
            onRefresh: () async => ref.refresh(accountsProvider.future),
            child: list.isEmpty
                ? ListView(children: [SizedBox(height: 420, child: EmptyState(icon: Icons.savings_outlined, title: l.noAccountsTitle, message: l.noAccountsMessage))])
                : ListView(padding: Spacing.page, physics: const AlwaysScrollableScrollPhysics(), children: [for (final a in list) Padding(padding: const EdgeInsets.only(bottom: 12), child: AccountCard(a))]),
          ),
        ),
      ),
    ]);
  }
}

class AccountCard extends ConsumerWidget {
  const AccountCard(this.a, {super.key, this.onTap});
  final SavingsAccount a;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = tr(context), t = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap ?? () => context.push('/savings/${a.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(a.productName, style: t.textTheme.titleMedium)),
              if (!a.isActive) StatusChip(accountStatusLabel(l, a.status), warn: true),
            ]),
            Text(a.accountNumber, style: t.textTheme.bodySmall),
            const SizedBox(height: 12),
            Figure(label: l.balance, value: a.balance, emphasis: true),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: Figure(label: l.availableBalance, value: a.availableBalance)),
              if (a.hasHold) Expanded(child: Figure(label: l.onHold, value: a.heldAmount, warn: true)),
            ]),
          ]),
        ),
      ),
    );
  }
}

String accountStatusLabel(dynamic l, String s) => switch (s) { 'ACTIVE' => l.statusActive, 'FROZEN' => l.statusFrozen, 'CLOSED' => l.statusClosed, _ => s };

/// One account: balances, holds, filters and its transaction history, a page at a time.
class AccountDetailScreen extends ConsumerStatefulWidget {
  const AccountDetailScreen({super.key, required this.accountId});
  final String accountId;
  @override
  ConsumerState<AccountDetailScreen> createState() => _DetailState();
}

class _DetailState extends ConsumerState<AccountDetailScreen> {
  PeriodChoice _period = PeriodChoice.all;
  String _direction = 'ALL'; // ALL | CREDIT | DEBIT, applied to the loaded rows

  TxnKey get _key => (accountId: widget.accountId, range: rangeFor(_period, DateTime.now().copyWith(hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0)));

  @override
  Widget build(BuildContext context) {
    final l = tr(context), t = Theme.of(context);
    final account = ref.watch(accountProvider(widget.accountId));
    final key = _key;
    final txns = ref.watch(transactionsProvider(key));
    final rows = txns.items.where((x) => _direction == 'ALL' || x.direction == _direction).toList();
    return Scaffold(
      appBar: AppBar(title: Text(l.account), actions: [IconButton(tooltip: l.statement, icon: const Icon(Icons.description_outlined), onPressed: () => context.push('/savings/${widget.accountId}/statement'))]),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(accountProvider(widget.accountId));
          await ref.read(transactionsProvider(key).notifier).refresh();
        },
        child: ListView(padding: Spacing.page, physics: const AlwaysScrollableScrollPhysics(), children: [
          AsyncBody<SavingsAccount>(
            value: account,
            onRetry: () => ref.invalidate(accountProvider(widget.accountId)),
            builder: (context, a) => SizedBox(height: a.hasHold ? 210 : 190, child: AccountCard(a, onTap: () {})),
          ),
          SectionHeader(l.transactions),
          Wrap(spacing: 8, children: [
            for (final c in PeriodChoice.values) ChoiceChip(label: Text(periodLabel(l, c)), selected: _period == c, onSelected: (_) => setState(() => _period = c)),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            ChoiceChip(label: Text(l.filterAll), selected: _direction == 'ALL', onSelected: (_) => setState(() => _direction = 'ALL')),
            ChoiceChip(label: Text(l.moneyIn), selected: _direction == 'CREDIT', onSelected: (_) => setState(() => _direction = 'CREDIT')),
            ChoiceChip(label: Text(l.moneyOut), selected: _direction == 'DEBIT', onSelected: (_) => setState(() => _direction = 'DEBIT')),
          ]),
          if (txns.items.length > 1) ...[
            const SizedBox(height: 12),
            Sparkline(values: [for (final x in txns.items.reversed) x.balanceAfter.cents], semanticLabel: l.balanceTrendLabel(txns.items.length)),
          ],
          const SizedBox(height: 8),
          if (txns.initialLoading) LoadingView(label: l.loading),
          if (txns.error != null && txns.items.isEmpty) SizedBox(height: 240, child: ErrorView(error: txns.error!, onRetry: () => ref.read(transactionsProvider(key).notifier).refresh())),
          if (!txns.loading && txns.error == null && rows.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text(txns.items.isEmpty ? l.noTransactionsInPeriod : l.noTransactionsForFilter, textAlign: TextAlign.center, style: t.textTheme.bodyMedium)),
          if (rows.isNotEmpty) Card(child: Column(children: [for (final x in rows) TransactionTile(x)])),
          if (txns.error != null && txns.items.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: InlineBanner(message: FailureText.of(txns.error!))),
          if (txns.hasMore && txns.items.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 12), child: OutlinedButton(onPressed: txns.loading ? null : () => ref.read(transactionsProvider(key).notifier).loadMore(), child: txns.loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(l.loadMore))),
        ]),
      ),
    );
  }
}

/// An account statement for a period: opening and closing balances, totals and rows as the SACCO recorded them.
class AccountStatementScreen extends ConsumerStatefulWidget {
  const AccountStatementScreen({super.key, required this.accountId});
  final String accountId;
  @override
  ConsumerState<AccountStatementScreen> createState() => _StatementState();
}

class _StatementState extends ConsumerState<AccountStatementScreen> {
  late DateRange _range;
  @override
  void initState() {
    super.initState();
    final n = DateTime.now(), today = DateTime(n.year, n.month, n.day);
    _range = DateRange(today.subtract(const Duration(days: 30)), today);
  }

  Future<void> _pick() async {
    final n = DateTime.now();
    final r = await showDateRangePicker(context: context, firstDate: DateTime(n.year, n.month, n.day).subtract(const Duration(days: 799)), lastDate: DateTime(n.year, n.month, n.day), initialDateRange: DateTimeRange(start: _range.from, end: _range.to));
    if (r != null) setState(() => _range = DateRange(r.start, r.end));
  }

  @override
  Widget build(BuildContext context) {
    final l = tr(context), f = ref.formats(context), t = Theme.of(context);
    final key = (accountId: widget.accountId, range: _range);
    final st = ref.watch(statementProvider(key));
    return Scaffold(
      appBar: AppBar(title: Text(l.statement)),
      body: ListView(padding: Spacing.page, children: [
        OutlinedButton.icon(icon: const Icon(Icons.date_range), label: Text('${f.dates.date(_range.from)} – ${f.dates.date(_range.to)}'), onPressed: _pick),
        const SizedBox(height: 12),
        SizedBox(
          height: 520,
          child: AsyncBody<AccountStatement>(
            value: st,
            onRetry: () => ref.invalidate(statementProvider(key)),
            builder: (context, s) => ListView(children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.accountNumber, style: t.textTheme.titleMedium),
                    const SizedBox(height: 12),
                    Row(children: [Expanded(child: Figure(label: l.openingBalance, value: s.openingBalance)), Expanded(child: Figure(label: l.closingBalance, value: s.closingBalance))]),
                    const SizedBox(height: 12),
                    Row(children: [Expanded(child: Figure(label: l.totalIn, value: s.totalCredits)), Expanded(child: Figure(label: l.totalOut, value: s.totalDebits))]),
                  ]),
                ),
              ),
              const SizedBox(height: 12),
              if (s.transactions.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text(l.noTransactionsInPeriod, textAlign: TextAlign.center)) else Card(child: Column(children: [for (final x in s.transactions) TransactionTile(x)])),
            ]),
          ),
        ),
      ]),
    );
  }
}
