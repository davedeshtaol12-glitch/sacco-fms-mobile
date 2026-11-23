import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/ui/theme.dart';
import '../../core/ui/widgets.dart';
import '../finance/data/finance_models.dart';
import '../finance/data/finance_providers.dart';
import '../finance/ui/finance_widgets.dart';

String loanStatusLabel(dynamic l, String s) => switch (s) { 'ACTIVE' => l.loanActive, 'CLOSED' => l.loanClosed, 'WRITTEN_OFF' => l.loanWrittenOff, _ => s };

/// The member's loans, active first, completed after, from `GET /loans`.
class LoansScreen extends ConsumerWidget {
  const LoansScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = tr(context);
    return Column(children: [
      Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 0), child: Semantics(header: true, child: Text(l.navLoans, style: Theme.of(context).textTheme.headlineSmall)))),
      Expanded(
        child: AsyncBody<List<Loan>>(
          value: ref.watch(loansProvider),
          onRetry: () => ref.invalidate(loansProvider),
          builder: (context, loans) {
            final active = loans.where((x) => x.isActive).toList(), done = loans.where((x) => !x.isActive).toList();
            return RefreshIndicator(
              onRefresh: () async => ref.refresh(loansProvider.future),
              child: loans.isEmpty
                  ? ListView(children: [SizedBox(height: 420, child: EmptyState(icon: Icons.request_quote_outlined, title: l.noLoansTitle, message: l.noLoansMessage))])
                  : ListView(padding: Spacing.page, physics: const AlwaysScrollableScrollPhysics(), children: [
                      if (active.isNotEmpty) SectionHeader(l.activeLoans),
                      for (final x in active) Padding(padding: const EdgeInsets.only(bottom: 12), child: LoanCard(x)),
                      if (done.isNotEmpty) SectionHeader(l.completedLoans),
                      for (final x in done) Padding(padding: const EdgeInsets.only(bottom: 12), child: LoanCard(x)),
                    ]),
            );
          },
        ),
      ),
    ]);
  }
}

class LoanCard extends ConsumerWidget {
  const LoanCard(this.loan, {super.key});
  final Loan loan;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = tr(context), f = ref.formats(context), t = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/loans/${loan.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(loan.productName, style: t.textTheme.titleMedium)),
              if (loan.isInArrears && loan.isActive) StatusChip(l.inArrears, warn: true) else StatusChip(loanStatusLabel(l, loan.status)),
            ]),
            Text(loan.loanNumber, style: t.textTheme.bodySmall),
            const SizedBox(height: 12),
            Row(children: [Expanded(child: Figure(label: l.outstandingPrincipal, value: loan.principalOutstanding, emphasis: true)), Expanded(child: Figure(label: l.loanPrincipal, value: loan.principal))]),
            if (loan.isActive && loan.nextDueDate != null && loan.nextDueAmount != null) ...[
              const SizedBox(height: 10),
              Text(l.nextDue(f.dates.date(loan.nextDueDate!), f.m(loan.nextDueAmount!)), style: t.textTheme.bodyMedium),
            ],
            if (loan.isActive && !loan.totalOverdue.isZero) ...[
              const SizedBox(height: 6),
              Text(l.overdueLine(f.m(loan.totalOverdue), loan.daysPastDue), style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.error, fontWeight: FontWeight.w600)),
            ],
          ]),
        ),
      ),
    );
  }
}

/// One loan: figures, arrears when there are any, then the schedule and the repayment history.
class LoanDetailScreen extends ConsumerWidget {
  const LoanDetailScreen({super.key, required this.loanId});
  final String loanId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = tr(context);
    final detail = ref.watch(loanDetailProvider(loanId));
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(title: Text(l.loan), bottom: TabBar(tabs: [Tab(text: l.schedule), Tab(text: l.repayments)])),
        body: AsyncBody<LoanDetail>(
          value: detail,
          onRetry: () => ref.invalidate(loanDetailProvider(loanId)),
          builder: (context, d) => Column(children: [
            ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.42), child: SingleChildScrollView(child: _Summary(d))),   // scrolls on its own at large text sizes
            Expanded(child: TabBarView(children: [_Schedule(loanId), _Repayments(loanId)])),
          ]),
        ),
      ),
    );
  }
}

class _Summary extends ConsumerWidget {
  const _Summary(this.d);
  final LoanDetail d;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = tr(context), f = ref.formats(context), t = Theme.of(context), x = d.loan;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Expanded(child: Text('${x.productName} · ${x.loanNumber}', style: t.textTheme.titleMedium)), StatusChip(loanStatusLabel(l, x.status))]),
            const SizedBox(height: 12),
            Row(children: [Expanded(child: Figure(label: l.outstandingPrincipal, value: x.principalOutstanding, emphasis: true)), Expanded(child: Figure(label: l.loanPrincipal, value: x.principal))]),
            const SizedBox(height: 8),
            Text(l.loanTerms(f.dates.date(x.disbursementDate), f.dates.date(x.maturityDate), x.installments), style: t.textTheme.bodySmall),
            if (x.isActive && x.nextDueDate != null && x.nextDueAmount != null) ...[const SizedBox(height: 8), Text(l.nextDue(f.dates.date(x.nextDueDate!), f.m(x.nextDueAmount!)), style: t.textTheme.bodyMedium)],
            if (x.isActive && !x.payableNow.isZero) ...[const SizedBox(height: 4), Text(l.payableNow(f.m(x.payableNow)), style: t.textTheme.bodyMedium)],
            if (x.isActive && !d.arrears.totalOverdue.isZero) ...[
              const Divider(height: 24),
              Text(l.arrears, style: t.textTheme.titleSmall?.copyWith(color: t.colorScheme.error)),
              const SizedBox(height: 4),
              Text(l.arrearsSummary(d.arrears.daysPastDue, d.arrears.overdueInstallments), style: t.textTheme.bodySmall),
              const SizedBox(height: 8),
              Row(children: [Expanded(child: Figure(label: l.overduePrincipal, value: d.arrears.overduePrincipal)), Expanded(child: Figure(label: l.overdueInterest, value: d.arrears.overdueInterest))]),
              const SizedBox(height: 8),
              Row(children: [Expanded(child: Figure(label: l.penalties, value: d.arrears.penalties)), Expanded(child: Figure(label: l.totalOverdue, value: d.arrears.totalOverdue, warn: true))]),
            ],
          ]),
        ),
      ),
    );
  }
}

class _Schedule extends ConsumerWidget {
  const _Schedule(this.loanId);
  final String loanId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = tr(context), f = ref.formats(context), t = Theme.of(context);
    return AsyncBody<List<Installment>>(
      value: ref.watch(scheduleProvider(loanId)),
      onRetry: () => ref.invalidate(scheduleProvider(loanId)),
      builder: (context, list) => list.isEmpty
          ? Center(child: Text(l.noSchedule))
          : ListView(padding: const EdgeInsets.all(16), children: [
              for (final i in list)
                Card(
                  color: i.overdue ? t.colorScheme.errorContainer : null,
                  child: ListTile(
                    title: Text(l.installmentLine(i.number, f.dates.date(i.dueDate))),
                    subtitle: Text(l.installmentDetail(f.m(i.principalDue), f.m(i.interestDue), f.m(i.principalPaid), f.m(i.interestPaid))),
                    trailing: StatusChip(i.overdue ? l.overdueChip : installmentStatusLabel(l, i), warn: i.overdue),
                  ),
                ),
            ]),
    );
  }
}

String installmentStatusLabel(dynamic l, Installment i) => switch (i.status) {
      'PAID' => l.installmentPaid,
      'WAIVED' => l.installmentWaived,
      'SUPERSEDED' => l.installmentSuperseded,
      'OPEN' => (i.principalPaid.isZero && i.interestPaid.isZero) ? l.installmentUpcoming : l.installmentPartial,
      _ => i.status,
    };

class _Repayments extends ConsumerWidget {
  const _Repayments(this.loanId);
  final String loanId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = tr(context), f = ref.formats(context);
    return AsyncBody<List<Repayment>>(
      value: ref.watch(repaymentsProvider(loanId)),
      onRetry: () => ref.invalidate(repaymentsProvider(loanId)),
      builder: (context, list) => list.isEmpty
          ? EmptyState(icon: Icons.receipt_long_outlined, title: l.noRepaymentsTitle, message: l.noRepaymentsMessage)
          : ListView(padding: const EdgeInsets.all(16), children: [
              for (final r in list)
                Card(
                  child: ListTile(
                    title: Text(f.m(r.amount)),
                    subtitle: Text('${f.dates.date(r.paymentDate)} · ${l.repaymentSplit(f.m(r.principalPaid), f.m(r.interestPaid))}'),
                    trailing: r.status == 'REVERSED' ? StatusChip(l.reversed, warn: true) : null,
                  ),
                ),
            ]),
    );
  }
}
