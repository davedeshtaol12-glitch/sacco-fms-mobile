import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/ui/theme.dart';
import '../../core/ui/widgets.dart';
import '../finance/data/finance_models.dart';
import '../finance/data/finance_providers.dart';
import '../finance/ui/finance_widgets.dart';

String shareKindLabel(dynamic l, String k) => switch (k) {
      'SUBSCRIBE' => l.shareSubscribe,
      'PURCHASE' => l.sharePurchase,
      'TRANSFER_OUT' => l.shareTransferOut,
      'TRANSFER_IN' => l.shareTransferIn,
      'REDEEM' => l.shareRedeem,
      'CANCEL' => l.shareCancel,
      'REVERSAL' => l.kindReversal,
      _ => k.replaceAll('_', ' ').toLowerCase(),
    };

/// Share capital and dividends: `GET /shares` and `GET /dividends`.
class SharesScreen extends ConsumerWidget {
  const SharesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = tr(context), f = ref.formats(context), t = Theme.of(context);
    final shares = ref.watch(sharesProvider), divs = ref.watch(dividendsProvider);
    return Column(children: [
      Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 0), child: Semantics(header: true, child: Text(l.navShares, style: t.textTheme.headlineSmall)))),
      Expanded(
        child: AsyncBody<List<ShareHolding>>(
          value: shares,
          onRetry: () {
            ref.invalidate(sharesProvider);
            ref.invalidate(dividendsProvider);
          },
          builder: (context, list) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(dividendsProvider);
              return ref.refresh(sharesProvider.future).then((_) {});
            },
            child: list.isEmpty
                ? ListView(children: [SizedBox(height: 420, child: EmptyState(icon: Icons.pie_chart_outline, title: l.noSharesTitle, message: l.noSharesMessage))])
                : ListView(padding: Spacing.page, physics: const AlwaysScrollableScrollPhysics(), children: [
                    for (final h in list)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => context.push('/shares/${h.accountId}'),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(h.productName, style: t.textTheme.titleMedium),
                                Text(h.accountNumber, style: t.textTheme.bodySmall),
                                const SizedBox(height: 12),
                                Row(children: [Expanded(child: Figure(label: l.subscribedCapital, value: h.value, emphasis: true)), Expanded(child: _Count(label: l.sharesHeld, value: '${h.sharesHeld}'))]),
                                const SizedBox(height: 8),
                                Text(l.nominalPerShare(f.m(h.nominalValue)), style: t.textTheme.bodySmall),
                              ]),
                            ),
                          ),
                        ),
                      ),
                    SectionHeader(l.dividends),
                    AsyncBody<List<Dividend>>(
                      value: divs,
                      onRetry: () => ref.invalidate(dividendsProvider),
                      builder: (context, ds) => ds.isEmpty
                          ? Card(child: Padding(padding: const EdgeInsets.all(20), child: Text(l.noDividends)))
                          : Column(children: [for (final d in ds) _DividendTile(d)]),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(icon: const Icon(Icons.description_outlined), label: Text(l.statements), onPressed: () => context.push('/statements')),
                  ]),
          ),
        ),
      ),
    ]);
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Semantics(
        label: '$label: $value',
        excludeSemantics: true,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: Theme.of(context).textTheme.bodySmall), Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600))]),
      );
}

class _DividendTile extends ConsumerWidget {
  const _DividendTile(this.d);
  final Dividend d;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = tr(context), f = ref.formats(context);
    return Card(
      child: ListTile(
        title: Text('${d.kind == 'PATRONAGE' ? l.patronageRefund : l.dividend} · ${d.declarationCode}'),
        subtitle: Text('${f.dates.date(d.periodStart)} – ${f.dates.date(d.periodEnd)}\n${l.dividendFigures(f.m(d.amount), f.m(d.settled), f.m(d.outstanding))}'),
        isThreeLine: true,
        trailing: d.isHeld ? StatusChip(l.dividendHeld, warn: true) : null,
      ),
    );
  }
}

/// Transactions of one share account (`GET /shares/{id}/transactions`).
class ShareAccountScreen extends ConsumerWidget {
  const ShareAccountScreen({super.key, required this.accountId});
  final String accountId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = tr(context), f = ref.formats(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.shareTransactions)),
      body: AsyncBody<List<ShareTransaction>>(
        value: ref.watch(shareTransactionsProvider(accountId)),
        onRetry: () => ref.invalidate(shareTransactionsProvider(accountId)),
        builder: (context, list) => list.isEmpty
            ? EmptyState(icon: Icons.receipt_long_outlined, title: l.noShareTxnTitle, message: l.noShareTxnMessage)
            : ListView(padding: const EdgeInsets.all(16), children: [
                for (final x in list)
                  Card(
                    child: ListTile(
                      title: Text('${shareKindLabel(l, x.kind)} · ${l.sharesCount(x.shares)}'),
                      subtitle: Text('${f.dates.date(x.date)} · ${l.sharesAfterLine(x.sharesAfter)}'),
                      trailing: Text(f.m(x.amount), style: Theme.of(context).textTheme.titleSmall),
                    ),
                  ),
              ]),
      ),
    );
  }
}
