import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../data/finance_models.dart';
import '../data/finance_providers.dart';
import 'finance_widgets.dart';

/// The member's combined statement for a period (`GET /statement`): savings statements, share
/// movements, loans with their repayments and dividends, exactly as the SACCO produced them.
class MemberStatementScreen extends ConsumerStatefulWidget {
  const MemberStatementScreen({super.key});
  @override
  ConsumerState<MemberStatementScreen> createState() => _State();
}

class _State extends ConsumerState<MemberStatementScreen> {
  late DateRange _range;
  @override
  void initState() {
    super.initState();
    final n = DateTime.now(), today = DateTime(n.year, n.month, n.day);
    _range = DateRange(today.subtract(const Duration(days: 90)), today);
  }

  Future<void> _pick() async {
    final n = DateTime.now();
    final r = await showDateRangePicker(context: context, firstDate: DateTime(n.year, n.month, n.day).subtract(const Duration(days: 799)), lastDate: DateTime(n.year, n.month, n.day), initialDateRange: DateTimeRange(start: _range.from, end: _range.to));
    if (r != null) setState(() => _range = DateRange(r.start, r.end));
  }

  @override
  Widget build(BuildContext context) {
    final l = tr(context), f = ref.formats(context), t = Theme.of(context), feat = ref.watch(appConfigProvider).features;
    return Scaffold(
      appBar: AppBar(title: Text(l.statements)),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(16), child: OutlinedButton.icon(icon: const Icon(Icons.date_range), label: Text('${f.dates.date(_range.from)} – ${f.dates.date(_range.to)}'), onPressed: _pick)),
        Expanded(
          child: AsyncBody<MemberStatement>(
            value: ref.watch(memberStatementProvider(_range)),
            onRetry: () => ref.invalidate(memberStatementProvider(_range)),
            builder: (context, s) => ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
              Text('${s.memberName} · ${l.memberNumberLine(s.memberNumber)}', style: t.textTheme.titleMedium),
              if (feat.savings) ...[
                SectionHeader(l.navSavings),
                if (s.savings.isEmpty) Text(l.noAccountsTitle),
                for (final a in s.savings)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(a.accountNumber, style: t.textTheme.titleSmall),
                        const SizedBox(height: 8),
                        Row(children: [Expanded(child: Figure(label: l.openingBalance, value: a.openingBalance)), Expanded(child: Figure(label: l.closingBalance, value: a.closingBalance))]),
                        const SizedBox(height: 8),
                        Row(children: [Expanded(child: Figure(label: l.totalIn, value: a.totalCredits)), Expanded(child: Figure(label: l.totalOut, value: a.totalDebits))]),
                        Text(l.transactionsInPeriod(a.transactions.length), style: t.textTheme.bodySmall),
                      ]),
                    ),
                  ),
              ],
              if (feat.loans) ...[
                SectionHeader(l.navLoans),
                if (s.loans.isEmpty) Text(l.noLoansTitle),
                for (final x in s.loans) Card(child: ListTile(title: Text('${x.productName} · ${x.loanNumber}'), subtitle: Text(l.outstandingLine(f.m(x.principalOutstanding))))),
                if (s.repayments.isNotEmpty) ...[
                  Padding(padding: const EdgeInsets.only(top: 8), child: Text(l.repayments, style: t.textTheme.titleSmall)),
                  for (final r in s.repayments) Card(child: ListTile(title: Text(f.m(r.amount)), subtitle: Text(f.dates.date(r.paymentDate)))),
                ],
              ],
              if (feat.shares) ...[
                SectionHeader(l.navShares),
                if (s.shares.isEmpty) Text(l.noSharesTitle),
                for (final h in s.shares) Card(child: ListTile(title: Text(h.productName), subtitle: Text(l.sharesHeldLine(h.sharesHeld, f.m(h.value))))),
                for (final x in s.shareTransactions) Card(child: ListTile(title: Text('${shareKindLabelFor(l, x.kind)} · ${l.sharesCount(x.shares)}'), subtitle: Text(f.dates.date(x.date)), trailing: Text(f.m(x.amount)))),
                if (s.dividends.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(l.dividends, style: t.textTheme.titleSmall)),
                for (final d in s.dividends) Card(child: ListTile(title: Text('${l.dividend} · ${d.declarationCode}'), subtitle: Text(l.dividendFigures(f.m(d.amount), f.m(d.settled), f.m(d.outstanding))))),
              ],
            ]),
          ),
        ),
      ]),
    );
  }
}

String shareKindLabelFor(dynamic l, String k) => switch (k) { 'SUBSCRIBE' => l.shareSubscribe, 'PURCHASE' => l.sharePurchase, 'TRANSFER_OUT' => l.shareTransferOut, 'TRANSFER_IN' => l.shareTransferIn, 'REDEEM' => l.shareRedeem, 'CANCEL' => l.shareCancel, _ => k.replaceAll('_', ' ').toLowerCase() };
