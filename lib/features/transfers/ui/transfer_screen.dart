import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/ui/failure_text.dart';
import '../../../core/ui/theme.dart';
import '../../../core/ui/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../finance/data/finance_models.dart';
import '../../finance/data/finance_providers.dart';
import '../../finance/ui/finance_widgets.dart';
import '../data/transfer_flow.dart';
import '../data/transfer_models.dart';
import '../transfer_text.dart';
import 'transfer_result.dart';

AppLocalizations _l(BuildContext c) => AppLocalizations.of(c);

/// Own-account transfer: form, review and confirmation, result. All state lives in [transferFlowProvider]; the credential lives only in this screen's text field and is cleared the moment it is sent.
class TransferScreen extends ConsumerStatefulWidget {
  const TransferScreen({super.key, this.fromAccountId});

  /// Preselects the source account when the screen is opened from an account.
  final String? fromAccountId;
  @override
  ConsumerState<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends ConsumerState<TransferScreen> {
  final _amount = TextEditingController(), _reference = TextEditingController(), _credential = TextEditingController();
  Timer? _tick;
  bool _seeded = false;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && ref.read(transferFlowProvider).stage == FlowStage.review) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _credential.clear(); // the credential never outlives the screen
    _credential.dispose();
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = _l(context);
    final options = ref.watch(transferOptionsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.transferTitle), actions: [IconButton(tooltip: l.transferHistory, icon: const Icon(Icons.history), onPressed: () => context.push('/transfers/history'))]),
      body: SafeArea(
        child: AsyncBody<TransferOptions>(
          value: options,
          onRetry: () => ref.invalidate(transferOptionsProvider),
          builder: (context, o) => _body(context, o),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, TransferOptions o) {
    final l = _l(context);
    final s = ref.watch(transferFlowProvider);
    if (!_seeded) {
      _seeded = true;
      final from = widget.fromAccountId;
      if (from != null && o.sources.any((a) => a.id == from)) Future.microtask(() => ref.read(transferFlowProvider.notifier).select(source: from));
    }
    if (s.stage == FlowStage.result && s.result != null) {
      return TransferResultView(t: s.result!, checking: s.checking, error: TransferText.message(l, s), onRefresh: () => ref.read(transferFlowProvider.notifier).checkStatus(), onAnother: () {
        _amount.clear();
        _reference.clear();
        ref.read(transferFlowProvider.notifier).reset();
        ref.invalidate(transferOptionsProvider);
        ref.invalidate(accountsProvider);
        ref.invalidate(dashboardProvider);
      });
    }
    if (s.stage == FlowStage.unknown) return _UnknownOutcome(state: s);
    if (!o.enabled) return EmptyState(icon: Icons.block, title: l.transfersUnavailableTitle, message: l.transfersUnavailableMessage);
    if (!o.keyAllowed) return _PhoneBlocked(o: o);
    if (o.sources.isEmpty || !o.destinations.any((d) => o.sources.any((x) => x.id != d.id))) {
      return EmptyState(icon: Icons.account_balance_wallet_outlined, title: l.transfersUnavailableTitle, message: l.noEligibleAccounts);
    }
    if (s.stage == FlowStage.review || s.stage == FlowStage.confirming) return _Review(state: s, credential: _credential);
    return _Form(o: o, state: s, amount: _amount, reference: _reference);
  }
}

class _PhoneBlocked extends StatelessWidget {
  const _PhoneBlocked({required this.o});
  final TransferOptions o;
  @override
  Widget build(BuildContext context) {
    final l = _l(context);
    final m = o.keyBlockMessage;
    return EmptyState(icon: Icons.phonelink_lock_outlined, title: l.phoneBlockedTitle, message: m == null ? l.phoneBlockedDefault : (serverText(l, m) ?? m));
  }
}

class _Form extends ConsumerWidget {
  const _Form({required this.o, required this.state, required this.amount, required this.reference});
  final TransferOptions o;
  final TransferFlowState state;
  final TextEditingController amount, reference;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = _l(context), f = ref.formats(context), flow = ref.read(transferFlowProvider.notifier), t = Theme.of(context);
    final busy = state.stage == FlowStage.quoting;
    final src = o.sources.where((a) => a.id == state.sourceId).firstOrNull;
    final dests = o.destinations.where((a) => a.id != state.sourceId).toList();
    String label(SavingsAccount a) => '${a.productName} · ${a.accountNumber}';
    final message = TransferText.message(l, state);
    return ListView(padding: Spacing.page, children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (o.dailyLimit != null) ...[
              Row(children: [Expanded(child: Text(l.dailyLimitLabel, style: t.textTheme.bodyMedium)), Text(f.m(o.dailyLimit!), style: t.textTheme.bodyMedium)]),
              Row(children: [Expanded(child: Text(l.usedTodayLabel, style: t.textTheme.bodyMedium)), Text(f.m(o.usedToday), style: t.textTheme.bodyMedium)]),
              if (o.remainingToday != null) Row(children: [Expanded(child: Text(l.remainingTodayLabel, style: t.textTheme.titleSmall)), Text(f.m(o.remainingToday!), style: t.textTheme.titleSmall)]),
            ] else
              Text(l.noDailyLimit, style: t.textTheme.bodyMedium),
          ]),
        ),
      ),
      const SizedBox(height: Spacing.md),
      DropdownButtonFormField<String>(
        key: ValueKey('src-${state.sourceId}'),
        initialValue: state.sourceId,
        isExpanded: true,
        decoration: InputDecoration(labelText: l.fromAccount),
        items: [for (final a in o.sources) DropdownMenuItem(value: a.id, child: Text(label(a), overflow: TextOverflow.ellipsis))],
        onChanged: busy ? null : (v) => flow.select(source: v),
      ),
      if (src != null) Padding(padding: const EdgeInsets.only(top: 6, left: 4), child: Text('${l.availableLabel}: ${f.m(src.availableBalance)}', style: t.textTheme.bodySmall)),
      const SizedBox(height: Spacing.md),
      DropdownButtonFormField<String>(
        key: ValueKey('dst-${state.destinationId}-${state.sourceId}'),
        initialValue: dests.any((a) => a.id == state.destinationId) ? state.destinationId : null,
        isExpanded: true,
        decoration: InputDecoration(labelText: l.toAccount),
        items: [for (final a in dests) DropdownMenuItem(value: a.id, child: Text(label(a), overflow: TextOverflow.ellipsis))],
        onChanged: busy ? null : (v) => flow.select(destination: v),
      ),
      const SizedBox(height: Spacing.md),
      TextField(
        controller: amount,
        enabled: !busy,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
        decoration: InputDecoration(labelText: l.amountEtb),
        onChanged: flow.setAmount,
      ),
      const SizedBox(height: Spacing.md),
      TextField(
        controller: reference,
        enabled: !busy,
        maxLength: 140,
        decoration: InputDecoration(labelText: l.referenceOptional),
        onChanged: flow.setReference,
      ),
      if (state.problem != null) Padding(padding: const EdgeInsets.only(bottom: Spacing.sm), child: Semantics(liveRegion: true, child: InlineBanner(message: TransferText.problem(l, state.problem!)))),
      if (message != null) Padding(padding: const EdgeInsets.only(bottom: Spacing.sm), child: Semantics(liveRegion: true, child: InlineBanner(message: message))),
      const SizedBox(height: Spacing.sm),
      BusyButton(label: l.reviewTransfer, busy: busy, onPressed: state.blocked ? null : () => flow.requestQuote(o)),
      const SizedBox(height: Spacing.sm),
      Text(l.nothingMovedYet, style: t.textTheme.bodySmall, textAlign: TextAlign.center),
    ]);
  }
}

class _Review extends ConsumerWidget {
  const _Review({required this.state, required this.credential});
  final TransferFlowState state;
  final TextEditingController credential;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = _l(context), q = state.quote!, f = ref.formats(context), flow = ref.read(transferFlowProvider.notifier), t = Theme.of(context), sc = t.colorScheme;
    final busy = state.stage == FlowStage.confirming;
    final expired = !DateTime.now().isBefore(q.expiresAt);
    final left = q.expiresAt.difference(DateTime.now());
    final message = TransferText.message(l, state);
    Widget row(String k, String v, {bool strong = false, String? note}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Semantics(
            label: '$k: $v${note == null ? '' : ', $note'}',
            excludeSemantics: true,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(flex: 4, child: Text(k, style: t.textTheme.bodyMedium)),
                Expanded(flex: 6, child: Text(v, textAlign: TextAlign.end, style: strong ? t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700) : t.textTheme.bodyLarge)),
              ]),
              if (note != null) Align(alignment: AlignmentDirectional.centerEnd, child: Text(note, style: t.textTheme.bodySmall)),
            ]),
          ),
        );
    void submit() {
      final c = credential.text;
      credential.clear(); // read once, cleared at once: it is sent and never kept
      flow.confirm(c);
    }

    return ListView(padding: Spacing.page, children: [
      Semantics(header: true, child: Text(l.reviewHeading, style: t.textTheme.titleLarge)),
      const SizedBox(height: Spacing.sm),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            row(l.fromAccount, q.sourceAccountNumber),
            row(l.toAccount, q.destinationAccountNumber),
            row(l.amountWord, f.m(q.amount), strong: true),
            row(l.feeLabel, f.m(q.fee), note: q.fee.isZero ? l.feeNone : null),
            for (final c in q.charges) Padding(padding: const EdgeInsets.only(left: 12), child: row(c.waived ? l.feeBreakdownWaived(c.code) : c.code, f.m(c.total))),
            const Divider(height: 24),
            // the final debit, stated before any credential is asked for
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: sc.primaryContainer, borderRadius: BorderRadius.circular(12)),
              child: Semantics(
                label: '${l.reviewFinalDebit}: ${f.m(q.totalDebit)}',
                excludeSemantics: true,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l.reviewFinalDebit, style: t.textTheme.titleSmall?.copyWith(color: sc.onPrimaryContainer)),
                  const SizedBox(height: 4),
                  FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(f.m(q.totalDebit), style: t.textTheme.headlineSmall?.copyWith(color: sc.onPrimaryContainer, fontWeight: FontWeight.w800))),
                ]),
              ),
            ),
            row(l.reviewCredited, f.m(q.amountCredited)),
            if (q.reference != null && q.reference!.isNotEmpty) row(l.referenceLabel, q.reference!),
            row(l.validUntil, expired ? l.expiredWord : '${f.dates.dateTime(q.expiresAt.toLocal())} (${l.secondsLeft(left.inSeconds)})'),
          ]),
        ),
      ),
      const SizedBox(height: Spacing.sm),
      Text(l.quoteChargesNote, style: t.textTheme.bodySmall),
      Text(l.nothingMovedYet, style: t.textTheme.bodySmall),
      const SizedBox(height: Spacing.md),
      if (message != null) Padding(padding: const EdgeInsets.only(bottom: Spacing.md), child: Semantics(liveRegion: true, child: InlineBanner(message: message))),
      if (expired) ...[
        InlineBanner(message: l.quoteExpiredBanner, isError: false, icon: Icons.timer_off_outlined),
        const SizedBox(height: Spacing.md),
        BusyButton(label: l.getNewQuote, busy: false, onPressed: flow.edit),
      ] else if (!state.reviewed) ...[
        Text(l.reviewFirstHint, style: t.textTheme.bodyMedium),
        const SizedBox(height: Spacing.md),
        BusyButton(label: l.continueToConfirm, busy: false, onPressed: flow.acknowledge),
        const SizedBox(height: Spacing.sm),
        BusyButton(label: l.changeDetails, busy: false, outlined: true, onPressed: flow.edit),
      ] else ...[
        SecretField(controller: credential, label: l.mobileCredential, textInputAction: TextInputAction.done, onSubmitted: busy || state.blocked ? null : (_) => submit()),
        const SizedBox(height: Spacing.md),
        if (busy) Padding(padding: const EdgeInsets.only(bottom: Spacing.sm), child: Semantics(liveRegion: true, child: Text(TransferText.phase(l, state.phase), textAlign: TextAlign.center, style: t.textTheme.bodyMedium))),
        BusyButton(label: l.confirmTransfer, busy: busy, onPressed: state.blocked ? null : submit),
        const SizedBox(height: Spacing.sm),
        BusyButton(label: l.changeDetails, busy: false, outlined: true, onPressed: busy ? null : flow.edit),
      ],
    ]);
  }
}

class _UnknownOutcome extends ConsumerWidget {
  const _UnknownOutcome({required this.state});
  final TransferFlowState state;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = _l(context), flow = ref.read(transferFlowProvider.notifier), t = Theme.of(context);
    return ListView(padding: Spacing.page, children: [
      const Icon(Icons.help_outline, size: 56),
      const SizedBox(height: Spacing.md),
      Semantics(header: true, child: Text(l.unknownOutcomeTitle, style: t.textTheme.titleLarge, textAlign: TextAlign.center)),
      const SizedBox(height: Spacing.md),
      Semantics(liveRegion: true, child: InlineBanner(message: TransferText.message(l, state) ?? l.flowUnknownOutcome, isError: false, icon: Icons.info_outline)),
      const SizedBox(height: Spacing.lg),
      BusyButton(label: l.checkStatus, busy: state.checking, onPressed: flow.checkStatus),
      const SizedBox(height: Spacing.sm),
      BusyButton(label: l.transferHistory, busy: false, outlined: true, onPressed: () => context.push('/transfers/history')),
    ]);
  }
}
