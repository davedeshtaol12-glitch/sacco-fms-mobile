import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/ui/theme.dart';
import '../../../core/ui/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../finance/ui/finance_widgets.dart';
import '../data/transfer_flow.dart';
import '../data/transfer_models.dart';
import '../transfer_text.dart';

AppLocalizations _l(BuildContext c) => AppLocalizations.of(c);

/// What the SACCO says happened to a transfer, in its own states. "Completed" is shown only for POSTED, which the SACCO reports only after it has written the transfer to its books.
class TransferResultView extends ConsumerWidget {
  const TransferResultView({super.key, required this.t, required this.checking, required this.error, required this.onRefresh, required this.onAnother});
  final TransferTransaction t;
  final bool checking;
  final String? error;
  final VoidCallback onRefresh, onAnother;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = _l(context), th = Theme.of(context), s = th.colorScheme;
    final st = t.status;
    final (icon, color) = switch (st) {
      TransferStatus.posted => (Icons.check_circle, s.primary),
      TransferStatus.pendingApproval || TransferStatus.submitted => (Icons.hourglass_top, s.tertiary),
      TransferStatus.reversed => (Icons.undo, s.tertiary),
      _ => (Icons.cancel_outlined, s.error),
    };
    return ListView(padding: Spacing.page, children: [
      Icon(icon, size: 64, color: color, semanticLabel: TransferText.statusTitle(l, st)),
      const SizedBox(height: Spacing.md),
      Semantics(header: true, liveRegion: true, child: Text(TransferText.statusTitle(l, st), style: th.textTheme.headlineSmall, textAlign: TextAlign.center)),
      const SizedBox(height: Spacing.sm),
      Text(TransferText.statusBody(l, t), style: th.textTheme.bodyLarge, textAlign: TextAlign.center),
      if (error != null) Padding(padding: const EdgeInsets.only(top: Spacing.md), child: InlineBanner(message: error!)),
      const SizedBox(height: Spacing.md),
      TransferDetails(t: t),
      const SizedBox(height: Spacing.lg),
      if (st.inFlight) ...[
        BusyButton(label: l.refresh, busy: checking, onPressed: onRefresh),
        const SizedBox(height: Spacing.sm),
      ],
      if (st.movedMoney) ...[
        BusyButton(label: l.viewReceipt, busy: false, onPressed: () => context.push('/transfers/history/${t.id}')),
        const SizedBox(height: Spacing.sm),
      ],
      BusyButton(label: l.newTransferAgain, busy: false, outlined: true, onPressed: onAnother),
      const SizedBox(height: Spacing.sm),
      BusyButton(label: l.transferHistory, busy: false, outlined: true, onPressed: () => context.push('/transfers/history')),
      const SizedBox(height: Spacing.sm),
      TextButton(onPressed: () => context.go('/savings'), child: Text(l.done)),
    ]);
  }
}

/// The facts of one transfer as the SACCO reports them, including the charge and the total once the SACCO has stated them.
class TransferDetails extends ConsumerWidget {
  const TransferDetails({super.key, required this.t});
  final TransferTransaction t;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = _l(context), th = Theme.of(context), f = ref.formats(context);
    Widget row(String k, String v, {bool strong = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Semantics(
            label: '$k: $v',
            excludeSemantics: true,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(flex: 4, child: Text(k, style: th.textTheme.bodyMedium)),
              Expanded(flex: 6, child: Text(v, textAlign: TextAlign.end, style: strong ? th.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700) : null)),
            ]),
          ),
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          row(l.fromAccount, t.sourceAccountNumber),
          row(l.toAccount, t.destinationAccountNumber),
          row(l.amountWord, f.m(t.amount)),
          if (t.fee != null) row(l.feeLabel, f.m(t.fee!)),
          if (t.totalDebit != null) row(l.totalDebitedLabel, f.m(t.totalDebit!), strong: true),
          if (t.reference != null && t.reference!.isNotEmpty) row(l.referenceLabel, t.reference!),
          if (t.receiptNumber != null && t.receiptNumber!.isNotEmpty) row(l.receiptNumberLabel, t.receiptNumber!),
          if (t.createdAt != null) row(l.startedLabel, f.dates.dateTime(t.createdAt!.toLocal())),
          if (t.confirmedAt != null) row(l.confirmedLabel, f.dates.dateTime(t.confirmedAt!.toLocal())),
        ]),
      ),
    );
  }
}

/// A transfer's current status (re-read from the SACCO) with its receipt once it is posted.
class TransferDetailScreen extends ConsumerWidget {
  const TransferDetailScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = _l(context), th = Theme.of(context), f = ref.formats(context);
    final value = ref.watch(transferStatusProvider(id));
    return Scaffold(
      appBar: AppBar(title: Text(l.transferWord)),
      body: SafeArea(
        child: AsyncBody<TransferTransaction>(
          value: value,
          onRetry: () => ref.invalidate(transferStatusProvider(id)),
          builder: (context, t) {
            final r = t.status.movedMoney ? ref.watch(transferReceiptProvider(id)) : null;
            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(transferReceiptProvider(id));
                return ref.refresh(transferStatusProvider(id).future).then((_) {});
              },
              child: ListView(padding: Spacing.page, physics: const AlwaysScrollableScrollPhysics(), children: [
                Semantics(header: true, liveRegion: true, child: Text(TransferText.statusTitle(l, t.status), style: th.textTheme.headlineSmall)),
                const SizedBox(height: Spacing.sm),
                Text(TransferText.statusBody(l, t), style: th.textTheme.bodyLarge),
                const SizedBox(height: Spacing.md),
                TransferDetails(t: t),
                if (t.status.inFlight) Padding(padding: const EdgeInsets.only(top: Spacing.md), child: BusyButton(label: l.refresh, busy: value.isLoading, onPressed: () => ref.invalidate(transferStatusProvider(id)))),
                if (r != null) ...[
                  SectionHeader(l.receiptHeading),
                  r.when(
                    loading: () => const Padding(padding: EdgeInsets.all(16), child: LoadingView()),
                    error: (e, _) => InlineBanner(message: FailureText.ofContext(context, e)),
                    data: (x) => Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          _line(th, l.receiptNumberLabel, x.receiptNumber),
                          _line(th, l.amountWord, f.m(x.amount)),
                          _line(th, l.feeLabel, f.m(x.fee)),
                          _line(th, l.totalDebitedLabel, f.m(x.totalDebited)),
                          _line(th, l.fromAccount, x.fromAccount),
                          if (x.toAccount != null) _line(th, l.toAccount, x.toAccount!),
                          if (x.reference != null && x.reference!.isNotEmpty) _line(th, l.referenceLabel, x.reference!),
                          if (x.postedAt != null) _line(th, l.postedLabel, f.dates.dateTime(x.postedAt!.toLocal())),
                          if (x.balanceAfter != null) _line(th, l.balanceAfterTransfer, f.m(x.balanceAfter!)),
                        ]),
                      ),
                    ),
                  ),
                ],
              ]),
            );
          },
        ),
      ),
    );
  }

  Widget _line(ThemeData th, String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Semantics(label: '$k: $v', excludeSemantics: true, child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 4, child: Text(k, style: th.textTheme.bodyMedium)), Expanded(flex: 6, child: Text(v, textAlign: TextAlign.end))])),
      );
}

/// The member's own transfers, newest first, including those waiting for approval.
class TransferHistoryScreen extends ConsumerStatefulWidget {
  const TransferHistoryScreen({super.key});
  @override
  ConsumerState<TransferHistoryScreen> createState() => _TransferHistoryScreenState();
}

class _TransferHistoryScreenState extends ConsumerState<TransferHistoryScreen> {
  int _pages = 1;
  @override
  Widget build(BuildContext context) {
    final l = _l(context), f = ref.formats(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.transferHistory)),
      body: SafeArea(
        child: AsyncBody(
          value: ref.watch(transferHistoryProvider(0)),
          onRetry: () => ref.invalidate(transferHistoryProvider(0)),
          builder: (context, first) {
            if (first.items.isEmpty) return EmptyState(icon: Icons.swap_horiz, title: l.emptyHistoryTitle, message: l.emptyHistoryMessage);
            final tiles = <Widget>[];
            var more = first.hasMore;
            for (var p = 0; p < _pages; p++) {
              final page = p == 0 ? first : ref.watch(transferHistoryProvider(p)).value;
              if (page == null) {
                tiles.add(const Padding(padding: EdgeInsets.all(16), child: LoadingView()));
                more = false;
                break;
              }
              more = page.hasMore;
              for (final t in page.items) {
                tiles.add(ListTile(
                  title: Text('${f.m(t.amount)} · ${TransferText.statusTitle(l, t.status)}'),
                  subtitle: Text('${t.sourceAccountNumber} → ${t.destinationAccountNumber}${t.createdAt == null ? '' : '\n${f.dates.dateTime(t.createdAt!.toLocal())}'}'),
                  isThreeLine: t.createdAt != null,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/transfers/history/${t.id}'),
                ));
              }
            }
            return RefreshIndicator(
              onRefresh: () async {
                for (var p = 0; p < _pages; p++) {
                  ref.invalidate(transferHistoryProvider(p));
                }
              },
              child: ListView(physics: const AlwaysScrollableScrollPhysics(), children: [...tiles, if (more) Padding(padding: const EdgeInsets.all(16), child: BusyButton(label: l.loadMore, busy: false, outlined: true, onPressed: () => setState(() => _pages++)))]),
            );
          },
        ),
      ),
    );
  }
}
