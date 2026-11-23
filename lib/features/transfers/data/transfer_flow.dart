import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/network/api_exception.dart';
import '../../finance/data/finance_models.dart';
import 'transfer_models.dart';
import 'transfer_repository.dart';
import 'transfer_rules.dart';

final transferRepositoryProvider = Provider<TransferRepository>((ref) => TransferRepository(api: ref.watch(apiClientProvider), signer: ref.watch(deviceKeyStoreProvider)));

/// Whether this member and this phone may transfer now, with the eligible accounts and limits, from the SACCO's own answer.
final transferOptionsProvider = FutureProvider.autoDispose<TransferOptions>((ref) {
  ref.watch(dataEpochProvider);
  return ref.watch(transferRepositoryProvider).options();
});

final transferHistoryProvider = FutureProvider.autoDispose.family<Page<TransferTransaction>, int>((ref, page) {
  ref.watch(dataEpochProvider);
  return ref.watch(transferRepositoryProvider).history(page: page);
});

final transferStatusProvider = FutureProvider.autoDispose.family<TransferTransaction, String>((ref, id) {
  ref.watch(dataEpochProvider);
  return ref.watch(transferRepositoryProvider).status(id);
});

final transferReceiptProvider = FutureProvider.autoDispose.family<TransferReceipt, String>((ref, id) {
  ref.watch(dataEpochProvider);
  return ref.watch(transferRepositoryProvider).receipt(id);
});

/// Where the member is in a transfer. `unknown` means a confirmation was sent and its outcome could not be learned: nothing may be sent again until the original intent's status has been read.
enum FlowStage { form, quoting, review, confirming, result, unknown }

enum ConfirmPhase { stepUp, signing, submitting }

/// Problems the flow itself reports (as opposed to text the SACCO sent); the screens say them in the member's language.
enum FlowIssue { quoteMismatch, credentialRejected, stepUpExpired, expired, signFailed, unknownOutcome, statusFailed, sessionEnded, notSubmitted }

class TransferFlowState {
  const TransferFlowState({
    this.stage = FlowStage.form,
    this.sourceId,
    this.destinationId,
    this.amountText = '',
    this.reference = '',
    this.requestId,
    this.requestKey,
    this.quote,
    this.phase,
    this.result,
    this.error,
    this.issue,
    this.blocked = false,
    this.problem,
    this.checking = false,
    this.intentId,
    this.reviewed = false,
  });

  final FlowStage stage;
  final String? sourceId, destinationId;
  final String amountText, reference;

  /// The idempotency key of this attempt and the details it belongs to: asking again for the same details reuses it, so a lost response never creates a second intent.
  final String? requestId, requestKey;
  final TransferQuote? quote;
  final ConfirmPhase? phase;
  final TransferTransaction? result;
  final String? error;
  final FlowIssue? issue;

  /// The SACCO's server will not let this phone (or this installation) move money: no retry will help.
  final bool blocked;
  final TransferFormProblem? problem;
  final bool checking;

  /// The intent whose outcome is being learned (stage unknown).
  final String? intentId;

  /// The member has looked at the final debit and chosen to continue: only then is the credential asked for.
  final bool reviewed;

  TransferFlowState copyWith({
    FlowStage? stage,
    String? sourceId,
    String? destinationId,
    String? amountText,
    String? reference,
    String? requestId,
    String? requestKey,
    TransferQuote? quote,
    ConfirmPhase? phase,
    TransferTransaction? result,
    String? error,
    FlowIssue? issue,
    bool? blocked,
    TransferFormProblem? problem,
    bool? checking,
    String? intentId,
    bool? reviewed,
    bool clearError = false,
    bool clearProblem = false,
    bool clearQuote = false,
    bool clearRequest = false,
    bool clearPhase = false,
    bool clearResult = false,
  }) =>
      TransferFlowState(
        stage: stage ?? this.stage,
        sourceId: sourceId ?? this.sourceId,
        destinationId: destinationId ?? this.destinationId,
        amountText: amountText ?? this.amountText,
        reference: reference ?? this.reference,
        requestId: clearRequest ? null : requestId ?? this.requestId,
        requestKey: clearRequest ? null : requestKey ?? this.requestKey,
        quote: clearQuote ? null : quote ?? this.quote,
        phase: clearPhase ? null : phase ?? this.phase,
        result: clearResult ? null : result ?? this.result,
        error: error ?? (clearError ? null : this.error),
        issue: issue ?? (clearError ? null : this.issue),
        blocked: blocked ?? this.blocked,
        problem: clearProblem ? null : problem ?? this.problem,
        checking: checking ?? this.checking,
        intentId: intentId ?? this.intentId,
        reviewed: reviewed ?? this.reviewed,
      );

  @override
  String toString() => 'TransferFlowState[redacted]';
}

class TransferFlow extends Notifier<TransferFlowState> {
  @override
  TransferFlowState build() => const TransferFlowState();

  TransferRepository get _repo => ref.read(transferRepositoryProvider);

  void select({String? source, String? destination}) {
    if (state.stage != FlowStage.form) return;
    state = state.copyWith(sourceId: source, destinationId: destination, clearProblem: true, clearError: true);
  }

  void setAmount(String v) {
    if (state.stage != FlowStage.form) return;
    state = state.copyWith(amountText: v, clearProblem: true);
  }

  void setReference(String v) {
    if (state.stage != FlowStage.form) return;
    state = state.copyWith(reference: v, clearProblem: true);
  }

  /// Step 1: ask the SACCO to quote. Nothing moves. The reply is checked against what was asked before it is offered for confirmation.
  Future<void> requestQuote(TransferOptions options) async {
    if (state.stage != FlowStage.form) return;
    final problem = TransferRules.validate(options: options, sourceId: state.sourceId, destinationId: state.destinationId, amountText: state.amountText, reference: state.reference);
    if (problem != null) {
      state = state.copyWith(problem: problem, clearError: true);
      return;
    }
    final cents = TransferRules.parseCents(state.amountText)!;
    final ref = state.reference.trim();
    final key = '${state.sourceId}|${state.destinationId}|$cents|$ref';
    final id = state.requestKey == key && state.requestId != null ? state.requestId! : TransferRules.newRequestId();
    final src = options.accounts.firstWhere((a) => a.id == state.sourceId), dst = options.accounts.firstWhere((a) => a.id == state.destinationId);
    state = state.copyWith(stage: FlowStage.quoting, requestId: id, requestKey: key, blocked: false, clearError: true, clearProblem: true);
    try {
      final q = await _repo.quote(clientRequestId: id, sourceId: src.id, destinationId: dst.id, amount: TransferRules.plain(cents), reference: ref.isEmpty ? null : ref);
      final bad = TransferRules.checkQuote(q, sourceId: src.id, destinationId: dst.id, sourceNumber: src.accountNumber, destinationNumber: dst.accountNumber, cents: cents, reference: ref);
      if (bad != null) {
        _cancelQuietly(q.intentId);
        state = state.copyWith(stage: FlowStage.form, issue: FlowIssue.quoteMismatch, clearRequest: true);
        return;
      }
      state = state.copyWith(stage: FlowStage.review, quote: q, reviewed: false);
    } on ApiException catch (e) {
      state = state.copyWith(stage: FlowStage.form, error: e.message, blocked: _isBlock(e));
    }
  }

  /// Back from the review to the form: the intent is cancelled (best effort) and a later quote starts a new attempt.
  void edit() {
    final q = state.quote;
    if (state.stage != FlowStage.review) return;
    if (q != null) _cancelQuietly(q.intentId);
    state = state.copyWith(stage: FlowStage.form, clearQuote: true, clearRequest: true, clearError: true, reviewed: false);
  }

  /// The member has read the amount, the charge and the total that will be debited and continues to confirmation.
  void acknowledge() {
    if (state.stage != FlowStage.review || state.quote == null) return;
    state = state.copyWith(reviewed: true, clearError: true);
  }

  /// Step 2: fresh device-key step-up, signature over the quote's exact text, then the confirmation with the credential. The credential is an argument only: it is not stored, logged or kept in state.
  /// The confirmation is sent **at most once per call and never repeated automatically**; whatever happens, the next move depends on the original intent's own status.
  Future<void> confirm(String credential) async {
    final q = state.quote;
    if (q == null || state.stage != FlowStage.review || !state.reviewed || credential.isEmpty) return;
    if (!DateTime.now().isBefore(q.expiresAt)) {
      state = state.copyWith(issue: FlowIssue.expired);
      return;
    }
    state = state.copyWith(stage: FlowStage.confirming, phase: ConfirmPhase.stepUp, blocked: false, clearError: true);   // synchronous: a second tap finds the stage already changed
    final src = state.sourceId!, dst = state.destinationId!;
    final cents = TransferRules.parseCents(state.amountText)!;
    final ref = state.reference.trim();
    final srcNo = q.sourceAccountNumber, dstNo = q.destinationAccountNumber;
    String signature;
    try {
      final session = await _repo.stepUp();
      final bad = TransferRules.checkQuote(q, sourceId: src, destinationId: dst, sourceNumber: srcNo, destinationNumber: dstNo, cents: cents, reference: ref, deviceId: session.deviceId);
      if (bad != null) {
        state = state.copyWith(stage: FlowStage.review, clearPhase: true, issue: FlowIssue.quoteMismatch);
        return;
      }
      state = state.copyWith(phase: ConfirmPhase.signing);
      signature = await _repo.sign(q.message);
    } on ApiException catch (e) {
      state = state.copyWith(stage: FlowStage.review, clearPhase: true, clearError: true, error: e is UnauthenticatedFailure ? null : e.message, issue: e is UnauthenticatedFailure ? FlowIssue.stepUpExpired : null, blocked: _isBlock(e));
      return;
    } catch (_) {
      state = state.copyWith(stage: FlowStage.review, clearPhase: true, issue: FlowIssue.signFailed);
      return;
    }
    state = state.copyWith(phase: ConfirmPhase.submitting);
    try {
      _apply(await _repo.confirm(q.intentId, signature: signature, credential: credential));
    } on ApiException catch (e) {
      await _afterConfirmFailure(e, q);
    }
  }

  Future<void> _afterConfirmFailure(ApiException e, TransferQuote q) async {
    final id = q.intentId;
    switch (e) {
      case UnauthenticatedFailure():
        if (e.message.toLowerCase().contains('not valid')) {
          state = state.copyWith(stage: FlowStage.review, clearPhase: true, issue: FlowIssue.credentialRejected);
        } else {
          await _learn(id); // the session may have lapsed: read the intent (this call refreshes the session itself)
        }
      case ForbiddenFailure():
        if (e.message.startsWith('STEP_UP_REQUIRED')) {
          state = state.copyWith(stage: FlowStage.review, clearPhase: true, issue: FlowIssue.stepUpExpired);
        } else if (e.message.contains('another session')) {
          state = state.copyWith(stage: FlowStage.review, clearPhase: true, error: e.message, blocked: true);
        } else {
          state = state.copyWith(stage: FlowStage.review, clearPhase: true, error: e.message, blocked: true);
        }
      case GoneFailure():
        await _learn(id);
      case ConflictFailure():
        await _learn(id);
      case ValidationFailure() || NotFoundFailure() || RateLimitedFailure():
        state = state.copyWith(stage: FlowStage.review, clearPhase: true, error: e.message);
      case SessionExpiredFailure():
        state = state.copyWith(stage: FlowStage.unknown, clearPhase: true, intentId: id, issue: FlowIssue.sessionEnded);
      case NetworkFailure() || ServerFailure() || TlsFailure() || UnavailableFailure():
        state = state.copyWith(stage: FlowStage.unknown, clearPhase: true, intentId: id, issue: FlowIssue.unknownOutcome);
        await checkStatus();
    }
  }

  /// Reads the original intent's status (the only safe thing to do after an ambiguous failure) and moves to what the SACCO reports.
  Future<void> _learn(String id) async {
    state = state.copyWith(stage: FlowStage.unknown, clearPhase: true, intentId: id, checking: true);
    try {
      _apply(await _repo.status(id));
    } on SessionExpiredFailure {
      state = state.copyWith(checking: false, issue: FlowIssue.sessionEnded);
    } on ApiException {
      state = state.copyWith(checking: false, issue: FlowIssue.statusFailed);
    }
  }

  /// "Check status" after an ambiguous failure, or a refresh of a transfer that is still being processed.
  Future<void> checkStatus() async {
    final id = state.intentId ?? state.result?.id ?? state.quote?.intentId;
    if (id == null || state.checking) return;
    if (state.stage == FlowStage.result) {
      state = state.copyWith(checking: true);
      try {
        _apply(await _repo.status(id));
      } on ApiException catch (e) {
        state = state.copyWith(checking: false, error: e.message);
      }
      return;
    }
    await _learn(id);
  }

  void _apply(TransferTransaction t) {
    switch (t.status) {
      case TransferStatus.quoted:
        // Not submitted: the same intent may be confirmed again, only while it is valid. Never a new intent.
        final q = state.quote;
        final live = q != null && DateTime.now().isBefore(q.expiresAt);
        state = state.copyWith(stage: FlowStage.review, clearPhase: true, checking: false, issue: live ? FlowIssue.notSubmitted : FlowIssue.expired);
      case TransferStatus.submitted || TransferStatus.pendingApproval || TransferStatus.posted || TransferStatus.failed || TransferStatus.rejected || TransferStatus.expired || TransferStatus.reversed || TransferStatus.unknown:
        state = state.copyWith(stage: FlowStage.result, result: t, clearPhase: true, checking: false, clearError: true, intentId: t.id);
    }
  }

  bool _isBlock(ApiException e) => e is ForbiddenFailure;

  void _cancelQuietly(String intentId) {
    _repo.cancel(intentId).catchError((Object _) {});
  }

  /// Starts over (a new attempt, a new idempotency key). Refused while a confirmation's outcome is unknown.
  void reset() {
    if (state.stage == FlowStage.unknown || state.stage == FlowStage.confirming) return;
    state = const TransferFlowState();
  }
}

final transferFlowProvider = NotifierProvider.autoDispose<TransferFlow, TransferFlowState>(TransferFlow.new);
