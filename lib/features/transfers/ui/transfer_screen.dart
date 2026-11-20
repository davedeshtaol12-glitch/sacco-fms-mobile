import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/ui/theme.dart';
import '../../../core/ui/widgets.dart';
import '../../finance/data/finance_models.dart';
import '../../finance/ui/finance_widgets.dart';
import '../../finance/data/finance_providers.dart';
import '../data/transfer_flow.dart';
import '../data/transfer_models.dart';
import '../transfer_text.dart';
import 'transfer_result.dart';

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
    final options = ref.watch(transferOptionsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text(TransferText.title), actions: [IconButton(tooltip: TransferText.history, icon: const Icon(Icons.history), onPressed: () => context.push('/transfers/history'))]),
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
    final s = ref.watch(transferFlowProvider);
    if (!_seeded) {
      _seeded = true;
      final from = widget.fromAccountId;
      if (from != null && o.sources.any((a) => a.id == from)) Future.microtask(() => ref.read(transferFlowProvider.notifier).select(source: from));
    }
    if (s.stage == FlowStage.result && s.result != null) {
      return TransferResultView(t: s.result!, checking: s.checking, error: s.error, onRefresh: () => ref.read(transferFlowProvider.notifier).checkStatus(), onAnother: () {
        _amount.clear();
        _reference.clear();
        ref.read(transferFlowProvider.notifier).reset();
        ref.invalidate(transferOptionsProvider);
        ref.invalidate(accountsProvider);
        ref.invalidate(dashboardProvider);
      });
    }
    if (s.stage == FlowStage.unknown) return _UnknownOutcome(state: s);
    if (!o.enabled) return const EmptyState(icon: Icons.block, title: TransferText.notAvailableTitle, message: TransferText.notAvailableMessage);
    if (!o.keyAllowed) return _PhoneBlocked(o: o);
    if (o.sources.isEmpty || !o.destinations.any((d) => o.sources.any((x) => x.id != d.id))) {
      return const EmptyState(icon: Icons.account_balance_wallet_outlined, title: TransferText.notAvailableTitle, message: TransferText.noEligible);
    }
    if (s.stage == FlowStage.review || s.stage == FlowStage.confirming) return _Review(state: s, credential: _credential);
    return _Form(o: o, state: s, amount: _amount, reference: _reference);
  }
}

class _PhoneBlocked extends StatelessWidget {
  const _PhoneBlocked({required this.o});
  final TransferOptions o;
  @override
  Widget build(BuildContext context) => EmptyState(icon: Icons.phonelink_lock_outlined, title: TransferText.phoneBlockedTitle, message: o.keyBlockMessage ?? 'Your SACCO has not verified this phone\'s key. Banking views still work.');
}

class _Form extends ConsumerWidget {
  const _Form({required this.o, required this.state, required this.amount, required this.reference});
  final TransferOptions o;
  final TransferFlowState state;
  final TextEditingController amount, reference;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.formats(context), flow = ref.read(transferFlowProvider.notifier), t = Theme.of(context);
    final busy = state.stage == FlowStage.quoting;
    final src = o.sources.where((a) => a.id == state.sourceId).firstOrNull;
    final dests = o.destinations.where((a) => a.id != state.sourceId).toList();
    String label(SavingsAccount a) => '${a.productName} · ${a.accountNumber}';
    return ListView(padding: Spacing.page, children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (o.dailyLimit != null) ...[
              Row(children: [Expanded(child: Text(TransferText.dailyLimit, style: t.textTheme.bodyMedium)), Text(f.m(o.dailyLimit!), style: t.textTheme.bodyMedium)]),
              Row(children: [Expanded(child: Text(TransferText.usedToday, style: t.textTheme.bodyMedium)), Text(f.m(o.usedToday), style: t.textTheme.bodyMedium)]),
              if (o.remainingToday != null) Row(children: [Expanded(child: Text(TransferText.remainingToday, style: t.textTheme.titleSmall)), Text(f.m(o.remainingToday!), style: t.textTheme.titleSmall)]),
            ] else
              Text('Your SACCO has not set a daily transfer limit.', style: t.textTheme.bodyMedium),
          ]),
        ),
      ),
      const SizedBox(height: Spacing.md),
      DropdownButtonFormField<String>(
        key: ValueKey('src-${state.sourceId}'),
        initialValue: state.sourceId,
        isExpanded: true,
        decoration: const InputDecoration(labelText: TransferText.from),
        items: [for (final a in o.sources) DropdownMenuItem(value: a.id, child: Text(label(a), overflow: TextOverflow.ellipsis))],
        onChanged: busy ? null : (v) => flow.select(source: v),
      ),
      if (src != null) Padding(padding: const EdgeInsets.only(top: 6, left: 4), child: Text('${TransferText.available}: ${f.m(src.availableBalance)}', style: t.textTheme.bodySmall)),
      const SizedBox(height: Spacing.md),
      DropdownButtonFormField<String>(
        key: ValueKey('dst-${state.destinationId}-${state.sourceId}'),
        initialValue: dests.any((a) => a.id == state.destinationId) ? state.destinationId : null,
        isExpanded: true,
        decoration: const InputDecoration(labelText: TransferText.to),
        items: [for (final a in dests) DropdownMenuItem(value: a.id, child: Text(label(a), overflow: TextOverflow.ellipsis))],
        onChanged: busy ? null : (v) => flow.select(destination: v),
      ),
      const SizedBox(height: Spacing.md),
      TextField(
        controller: amount,
        enabled: !busy,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
        decoration: const InputDecoration(labelText: TransferText.amount),
        onChanged: flow.setAmount,
      ),
      const SizedBox(height: Spacing.md),
      TextField(
        controller: reference,
        enabled: !busy,
        maxLength: 140,
        decoration: const InputDecoration(labelText: TransferText.reference),
        onChanged: flow.setReference,
      ),
      if (state.problem != null) Padding(padding: const EdgeInsets.only(bottom: Spacing.sm), child: Semantics(liveRegion: true, child: InlineBanner(message: TransferText.problem(state.problem!)))),
      if (state.error != null) Padding(padding: const EdgeInsets.only(bottom: Spacing.sm), child: Semantics(liveRegion: true, child: InlineBanner(message: state.error!))),
      const SizedBox(height: Spacing.sm),
      BusyButton(label: TransferText.review, busy: busy, onPressed: state.blocked ? null : () => flow.requestQuote(o)),
      const SizedBox(height: Spacing.sm),
      Text(TransferText.nothingMovedYet, style: t.textTheme.bodySmall, textAlign: TextAlign.center),
    ]);
  }
}

class _Review extends ConsumerWidget {
  const _Review({required this.state, required this.credential});
  final TransferFlowState state;
  final TextEditingController credential;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = state.quote!, f = ref.formats(context), flow = ref.read(transferFlowProvider.notifier), t = Theme.of(context);
    final busy = state.stage == FlowStage.confirming;
    final expired = !DateTime.now().isBefore(q.expiresAt);
    final left = q.expiresAt.difference(DateTime.now());
    Widget row(String k, String v, {bool strong = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Semantics(
            label: '$k: $v',
            excludeSemantics: true,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(flex: 4, child: Text(k, style: t.textTheme.bodyMedium)),
              Expanded(flex: 6, child: Text(v, textAlign: TextAlign.end, style: strong ? t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700) : t.textTheme.bodyLarge)),
            ]),
          ),
        );
    void submit() {
      final c = credential.text;
      credential.clear(); // read once, cleared at once: it is sent and never kept
      flow.confirm(c);
    }

    return ListView(padding: Spacing.page, children: [
      Semantics(header: true, child: Text('Check your transfer', style: t.textTheme.titleLarge)),
      const SizedBox(height: Spacing.sm),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            row(TransferText.from, q.sourceAccountNumber),
            row(TransferText.to, q.destinationAccountNumber),
            row(TransferText.amount.replaceAll(' (ETB)', ''), f.m(q.amount), strong: true),
            if (q.reference != null && q.reference!.isNotEmpty) row(TransferText.referenceLabel, q.reference!),
            row(TransferText.expiresAt, expired ? 'Expired' : '${f.dates.dateTime(q.expiresAt.toLocal())} (${left.inSeconds}s)'),
          ]),
        ),
      ),
      const SizedBox(height: Spacing.sm),
      Text(TransferText.feesNote, style: t.textTheme.bodySmall),
      Text(TransferText.nothingMovedYet, style: t.textTheme.bodySmall),
      const SizedBox(height: Spacing.md),
      if (state.error != null) Padding(padding: const EdgeInsets.only(bottom: Spacing.md), child: Semantics(liveRegion: true, child: InlineBanner(message: state.error!))),
      if (expired) ...[
        InlineBanner(message: 'This quote has expired. Nothing has moved.', isError: false, icon: Icons.timer_off_outlined),
        const SizedBox(height: Spacing.md),
        BusyButton(label: TransferText.newQuote, busy: false, onPressed: flow.edit),
      ] else ...[
        SecretField(controller: credential, label: TransferText.credential, textInputAction: TextInputAction.done, onSubmitted: busy || state.blocked ? null : (_) => submit()),
        const SizedBox(height: Spacing.md),
        if (busy) Padding(padding: const EdgeInsets.only(bottom: Spacing.sm), child: Semantics(liveRegion: true, child: Text(TransferText.phase(state.phase), textAlign: TextAlign.center, style: t.textTheme.bodyMedium))),
        BusyButton(label: TransferText.confirm, busy: busy, onPressed: state.blocked ? null : submit),
        const SizedBox(height: Spacing.sm),
        BusyButton(label: TransferText.edit, busy: false, outlined: true, onPressed: busy ? null : flow.edit),
      ],
    ]);
  }
}

class _UnknownOutcome extends ConsumerWidget {
  const _UnknownOutcome({required this.state});
  final TransferFlowState state;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flow = ref.read(transferFlowProvider.notifier), t = Theme.of(context);
    return ListView(padding: Spacing.page, children: [
      const Icon(Icons.help_outline, size: 56),
      const SizedBox(height: Spacing.md),
      Semantics(header: true, child: Text('We are not sure this transfer went through', style: t.textTheme.titleLarge, textAlign: TextAlign.center)),
      const SizedBox(height: Spacing.md),
      Semantics(liveRegion: true, child: InlineBanner(message: state.error ?? FlowMessages.unknownOutcome, isError: false, icon: Icons.info_outline)),
      const SizedBox(height: Spacing.lg),
      BusyButton(label: TransferText.checkStatus, busy: state.checking, onPressed: flow.checkStatus),
      const SizedBox(height: Spacing.sm),
      BusyButton(label: TransferText.history, busy: false, outlined: true, onPressed: () => context.push('/transfers/history')),
    ]);
  }
}
