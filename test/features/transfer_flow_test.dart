import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sacco_fms_mobile/app/router.dart';
import 'package:sacco_fms_mobile/core/config/app_config.dart';
import 'package:sacco_fms_mobile/core/format/money.dart';
import 'package:sacco_fms_mobile/core/network/api_client.dart';
import 'package:sacco_fms_mobile/core/network/api_exception.dart';
import 'package:sacco_fms_mobile/core/security/device_key_store.dart';
import 'package:sacco_fms_mobile/features/auth/data/auth_models.dart';
import 'package:sacco_fms_mobile/features/auth/presentation/auth_controller.dart';
import 'package:sacco_fms_mobile/features/finance/data/finance_models.dart';
import 'package:sacco_fms_mobile/features/transfers/data/transfer_flow.dart';
import 'package:sacco_fms_mobile/features/transfers/data/transfer_models.dart';
import 'package:sacco_fms_mobile/features/transfers/data/transfer_repository.dart';
import 'package:sacco_fms_mobile/features/transfers/data/transfer_rules.dart';

/// The transfer state machine against a scripted repository: every state the SACCO can report and every way a call can fail. Nothing here touches a network or a key.
class FakeRepo implements TransferRepository {
  final List<String> calls = [];
  final List<String> confirmCredentials = [];
  final List<String> requestIds = [];
  String deviceId = 'dev-1';
  Object? stepUpError, signError, quoteError;
  final List<Object> confirmScript = []; // each confirm pops one: a TransferTransaction to return or an exception to throw
  final List<Object> statusScript = [];
  DateTime expires = DateTime.now().add(const Duration(minutes: 2));
  String? quoteAmountOverride, quoteSourceNumberOverride, messageOverride;

  /// The charge the "SACCO" quotes, in cents (0 = an explicit zero fee), and overrides for the figures it states.
  int feeCents = 0;
  int? totalOverrideCents, creditedOverrideCents;

  @override
  ApiClient get api => throw UnimplementedError();
  @override
  DeviceSigner get signer => throw UnimplementedError();

  @override
  Future<TransferOptions> options() async => throw UnimplementedError();

  @override
  Future<TransferQuote> quote({required String clientRequestId, required String sourceId, required String destinationId, required String amount, String? reference}) async {
    calls.add('quote');
    requestIds.add(clientRequestId);
    if (quoteError != null) throw quoteError!;
    final ref = reference?.trim() ?? '';
    final shown = quoteAmountOverride ?? amount;
    final cents = TransferRules.parseCents(shown)!;
    final total = totalOverrideCents ?? cents + feeCents, credited = creditedOverrideCents ?? cents;
    final msg = messageOverride ?? 'SACCO-MOBILE-V2|TXN|t|e|$deviceId|intent-1|TRANSFER|$sourceId|$destinationId|$amount|${TransferRules.plain(feeCents)}|${TransferRules.plain(total)}|${TransferRules.plain(credited)}|${TransferRules.sha256Hex(ref)}|nonce-1|${expires.millisecondsSinceEpoch ~/ 1000}';
    return TransferQuote(
      intentId: 'intent-1',
      status: 'QUOTED',
      sourceAccountNumber: quoteSourceNumberOverride ?? (sourceId == 'a1' ? 'SAV-0001' : 'SAV-0002'),
      destinationAccountNumber: destinationId == 'a2' ? 'SAV-0002' : 'SAV-0001',
      amount: Money.cents(cents),
      fee: Money.cents(feeCents),
      totalDebit: Money.cents(total),
      amountCredited: Money.cents(credited),
      reference: ref.isEmpty ? null : ref,
      expiresAt: expires,
      message: msg,
      nonce: 'nonce-1',
      note: '',
    );
  }

  @override
  Future<SessionInfo> session() async => SessionInfo(sessionId: 's', deviceId: deviceId, stepUpActive: false);

  @override
  Future<SessionInfo> stepUp() async {
    calls.add('stepUp');
    if (stepUpError != null) throw stepUpError!;
    return SessionInfo(sessionId: 's', deviceId: deviceId, stepUpActive: true);
  }

  @override
  Future<String> sign(String message) async {
    calls.add('sign');
    if (signError != null) throw signError!;
    return 'sig';
  }

  @override
  Future<TransferTransaction> confirm(String intentId, {required String signature, required String credential}) async {
    calls.add('confirm:$intentId');
    confirmCredentials.add(credential);
    final next = confirmScript.removeAt(0);
    if (next is TransferTransaction) return next;
    throw next;
  }

  @override
  Future<TransferTransaction> status(String id) async {
    calls.add('status:$id');
    final next = statusScript.removeAt(0);
    if (next is TransferTransaction) return next;
    throw next;
  }

  @override
  Future<void> cancel(String intentId) async => calls.add('cancel:$intentId');

  @override
  Future<Page<TransferTransaction>> history({int page = 0, int size = 25}) async => throw UnimplementedError();
  @override
  Future<TransferReceipt> receipt(String id) async => throw UnimplementedError();
}

TransferTransaction tx(String status, {String? failure}) => TransferTransaction(
    id: 'intent-1', statusText: status, amount: const Money.cents(25000), sourceAccountNumber: 'SAV-0001', destinationAccountNumber: 'SAV-0002', reference: null, receiptNumber: status == 'POSTED' ? 'TX-1' : null, createdAt: null, confirmedAt: null, expiresAt: null, sourceBalanceAfter: null, awaitingApproval: status == 'PENDING_APPROVAL', failureCode: failure, message: null);

SavingsAccount acct(String id, String no, double available, {String status = 'ACTIVE', bool debit = true, bool credit = true}) => SavingsAccount(
    id: id, accountNumber: no, productName: 'Savings', status: status, balance: Money.cents((available * 100).round()), heldAmount: const Money.cents(0), availableBalance: Money.cents((available * 100).round()), canDebit: debit, canCredit: credit, openedAt: null);

TransferOptions opts({double daily = 5000, double used = 0}) => TransferOptions(
      enabled: true,
      stepUpActive: false,
      intentSeconds: 120,
      dailyLimit: Money.cents((daily * 100).round()),
      usedToday: Money.cents((used * 100).round()),
      remainingToday: Money.cents(((daily - used) * 100).round()),
      accounts: [acct('a1', 'SAV-0001', 1000), acct('a2', 'SAV-0002', 50), acct('a3', 'SAV-0003', 10, status: 'FROZEN', debit: false, credit: false)],
      keySecurityLevel: 'TEE',
      minKeySecurity: 'HARDWARE',
      keyAllowed: true,
      attestationStatus: 'VERIFIED',
      verifiedKeyLevel: 'TEE',
      keyBlockCode: null,
      keyBlockMessage: null,
    );

void main() {
  late FakeRepo repo;
  late ProviderContainer c;
  late TransferFlow flow;
  TransferFlowState st() => c.read(transferFlowProvider);

  setUp(() {
    repo = FakeRepo();
    c = ProviderContainer(overrides: [transferRepositoryProvider.overrideWithValue(repo)]);
    addTearDown(c.dispose);
    c.listen(transferFlowProvider, (_, _) {});
    flow = c.read(transferFlowProvider.notifier);
  });

  /// Fills the form with a valid transfer of 250.00 and asks for the quote.
  Future<void> quoted({String amount = '250.00', String ref = ''}) async {
    flow.select(source: 'a1', destination: 'a2');
    flow.setAmount(amount);
    flow.setReference(ref);
    await flow.requestQuote(opts());
    expect(st().stage, FlowStage.review, reason: st().error ?? '${st().problem}');
    flow.acknowledge(); // the member has read the final debit and continues to the credential
  }

  group('quote', () {
    test('a valid request is quoted and offered for review; nothing is confirmed', () async {
      await quoted(ref: ' rent ');
      expect(repo.calls, ['quote']);
      expect(st().quote!.intentId, 'intent-1');
      expect(st().quote!.reference, 'rent', reason: 'the reference is trimmed before it is hashed and sent');
    });

    test('every local validation problem is reported without asking the SACCO', () async {
      Future<TransferFormProblem?> try_(String? s, String? d, String amount, {String ref = '', TransferOptions? o}) async {
        c.invalidate(transferFlowProvider);
        c.listen(transferFlowProvider, (_, _) {});
        final f = c.read(transferFlowProvider.notifier);
        f.select(source: s, destination: d);
        f.setAmount(amount);
        f.setReference(ref);
        await f.requestQuote(o ?? opts());
        return c.read(transferFlowProvider).problem;
      }

      expect(await try_(null, 'a2', '10'), TransferFormProblem.noSource);
      expect(await try_('a1', null, '10'), TransferFormProblem.noDestination);
      expect(await try_('a1', 'a1', '10'), TransferFormProblem.sameAccount);
      expect(await try_('a1', 'a2', 'abc'), TransferFormProblem.badAmount);
      expect(await try_('a1', 'a2', '10.999'), TransferFormProblem.badAmount);
      expect(await try_('a1', 'a2', '0'), TransferFormProblem.zeroAmount);
      expect(await try_('a3', 'a2', '10'), TransferFormProblem.sourceNotAllowed);
      expect(await try_('a1', 'a3', '10'), TransferFormProblem.destinationNotAllowed);
      expect(await try_('a2', 'a1', '50.01'), TransferFormProblem.insufficient);
      expect(await try_('a1', 'a2', '600', o: opts(daily: 1000, used: 500)), TransferFormProblem.overDailyLimit);
      expect(await try_('a1', 'a2', '10', ref: 'x' * 141), TransferFormProblem.referenceTooLong);
      expect(repo.calls, isEmpty, reason: 'nothing was sent to the SACCO');
    });

    test('a quote that does not match what was asked is never signed', () async {
      for (final bad in <void Function()>[() => repo.quoteAmountOverride = '999.00', () => repo.quoteSourceNumberOverride = 'SAV-9999', () => repo.messageOverride = 'SACCO-MOBILE-V1|TXN|t|e|dev-1|intent-1|TRANSFER|a1|a2|1.00|x|nonce-1|1']) {
        c.invalidate(transferFlowProvider);
        c.listen(transferFlowProvider, (_, _) {});
        repo.quoteAmountOverride = repo.quoteSourceNumberOverride = repo.messageOverride = null;
        bad();
        repo.calls.clear();
        final f = c.read(transferFlowProvider.notifier);
        f.select(source: 'a1', destination: 'a2');
        f.setAmount('250.00');
        await f.requestQuote(opts());
        expect(c.read(transferFlowProvider).stage, FlowStage.form);
        expect(c.read(transferFlowProvider).issue, FlowIssue.quoteMismatch);
        expect(repo.calls, ['quote', 'cancel:intent-1'], reason: 'the stray intent is cancelled and no key or step-up is used');
      }
    });

    test('asking again for the same details reuses the idempotency key; changed details get a new one', () async {
      repo.quoteError = const NetworkFailure();
      flow.select(source: 'a1', destination: 'a2');
      flow.setAmount('250.00');
      await flow.requestQuote(opts());
      expect(st().stage, FlowStage.form);
      expect(st().error, isNotNull);
      await flow.requestQuote(opts());
      expect(repo.requestIds[0], repo.requestIds[1], reason: 'a lost response cannot create a second intent');
      flow.setAmount('251.00');
      await flow.requestQuote(opts());
      expect(repo.requestIds[2], isNot(repo.requestIds[0]));
    });

    test('a refusal by the SACCO (a phone it does not accept) stops the form', () async {
      repo.quoteError = const ForbiddenFailure('KEY_NOT_ATTESTED: this phone\'s key has not been verified');
      flow.select(source: 'a1', destination: 'a2');
      flow.setAmount('10');
      await flow.requestQuote(opts());
      expect(st().blocked, isTrue);
      expect(st().error, contains('KEY_NOT_ATTESTED'));
    });

    test('changing the details cancels the intent and starts a new attempt', () async {
      await quoted();
      flow.edit();
      expect(st().stage, FlowStage.form);
      expect(st().requestId, isNull);
      await Future<void>.delayed(Duration.zero);
      expect(repo.calls, contains('cancel:intent-1'));
    });
  });

  group('confirmation', () {
    test('step-up, signature and one confirmation, then the SACCO\'s POSTED is shown', () async {
      await quoted();
      repo.confirmScript.add(tx('POSTED'));
      await flow.confirm('Sunrise-4829');
      expect(repo.calls, ['quote', 'stepUp', 'sign', 'confirm:intent-1']);
      expect(repo.confirmCredentials, ['Sunrise-4829']);
      expect(st().stage, FlowStage.result);
      expect(st().result!.status, TransferStatus.posted);
      expect(st().toString(), isNot(contains('Sunrise')), reason: 'the credential is nowhere in the state');
    });

    test('a transfer waiting for approval is not shown as completed', () async {
      await quoted();
      repo.confirmScript.add(tx('PENDING_APPROVAL'));
      await flow.confirm('Sunrise-4829');
      expect(st().result!.status, TransferStatus.pendingApproval);
      expect(st().result!.status.movedMoney, isFalse);
      expect(st().result!.status.inFlight, isTrue);
      // an approver acts; the next status read says POSTED
      repo.statusScript.add(tx('POSTED'));
      await flow.checkStatus();
      expect(st().result!.status, TransferStatus.posted);
    });

    test('FAILED and REJECTED are final and not posted', () async {
      await quoted();
      repo.confirmScript.add(tx('FAILED', failure: 'INSUFFICIENT_FUNDS'));
      await flow.confirm('Sunrise-4829');
      expect(st().result!.status, TransferStatus.failed);
      expect(st().result!.status.movedMoney, isFalse);
      expect(st().result!.failureCode, 'INSUFFICIENT_FUNDS');
      flow.reset();
      await quoted();
      repo.confirmScript.add(tx('REJECTED'));
      await flow.confirm('Sunrise-4829');
      expect(st().result!.status, TransferStatus.rejected);
    });

    test('SUBMITTED means processing, not posted', () async {
      await quoted();
      repo.confirmScript.add(tx('SUBMITTED'));
      await flow.confirm('Sunrise-4829');
      expect(st().result!.status.inFlight, isTrue);
      expect(st().result!.status.movedMoney, isFalse);
    });

    test('an unknown status word is treated as not completed', () async {
      await quoted();
      repo.confirmScript.add(tx('SOMETHING_NEW'));
      await flow.confirm('Sunrise-4829');
      expect(st().result!.status, TransferStatus.unknown);
      expect(st().result!.status.movedMoney, isFalse);
    });

    test('a wrong credential returns to the review, the same intent stays valid and the call is not repeated by the app', () async {
      await quoted();
      repo.confirmScript.add(const UnauthenticatedFailure('The confirmation is not valid'));
      await flow.confirm('wrong');
      expect(st().stage, FlowStage.review);
      expect(st().issue, FlowIssue.credentialRejected);
      expect(repo.confirmCredentials, ['wrong'], reason: 'sent once');
      repo.confirmScript.add(tx('POSTED'));
      await flow.confirm('Sunrise-4829');
      expect(repo.calls.where((x) => x.startsWith('confirm')).toList(), ['confirm:intent-1', 'confirm:intent-1'], reason: 'the same intent, by the member\'s own second attempt');
      expect(st().result!.status, TransferStatus.posted);
    });

    test('a locked sign-in (429) is shown and nothing is repeated', () async {
      await quoted();
      repo.confirmScript.add(const RateLimitedFailure('Too many failed attempts. Try again later'));
      await flow.confirm('x');
      expect(st().stage, FlowStage.review);
      expect(st().error, contains('Too many'));
      expect(repo.calls.where((x) => x.startsWith('confirm')).length, 1);
    });

    test('a step-up the SACCO does not accept returns to the review', () async {
      await quoted();
      repo.confirmScript.add(const ForbiddenFailure('STEP_UP_REQUIRED: prove the device key'));
      await flow.confirm('Sunrise-4829');
      expect(st().stage, FlowStage.review);
      expect(st().issue, FlowIssue.stepUpExpired);
      expect(st().blocked, isFalse);
    });

    test('a phone the SACCO does not accept (unverified, revoked, iPhone) is blocked for good', () async {
      for (final code in ['KEY_NOT_ATTESTED', 'ATTESTATION_REVOKED', 'ATTESTATION_EXPIRED', 'KEY_NOT_HARDWARE_PROTECTED', 'IOS_NOT_SUPPORTED', 'ATTESTATION_REJECTED']) {
        c.invalidate(transferFlowProvider);
        c.listen(transferFlowProvider, (_, _) {});
        flow = c.read(transferFlowProvider.notifier);
        await quoted();
        repo.confirmScript.add(ForbiddenFailure('$code: money cannot be moved from this phone'));
        await flow.confirm('Sunrise-4829');
        expect(st().blocked, isTrue, reason: code);
        expect(st().error, contains(code));
        expect(st().stage, FlowStage.review);
      }
    });

    test('insufficient funds or a limit at confirmation is shown and nothing moved', () async {
      await quoted();
      repo.confirmScript.add(const ValidationFailure('Insufficient funds: the available balance is not enough'));
      await flow.confirm('Sunrise-4829');
      expect(st().stage, FlowStage.review);
      expect(st().error, contains('Insufficient'));
    });

    test('an expired quote (410) reads the intent and shows what the SACCO says', () async {
      await quoted();
      repo.confirmScript.add(const GoneFailure('This quote has expired'));
      repo.statusScript.add(tx('EXPIRED'));
      await flow.confirm('Sunrise-4829');
      expect(repo.calls.last, 'status:intent-1');
      expect(st().stage, FlowStage.result);
      expect(st().result!.status, TransferStatus.expired);
    });

    test('a quote that has already expired locally is not sent', () async {
      repo.expires = DateTime.now().subtract(const Duration(seconds: 1));
      flow.select(source: 'a1', destination: 'a2');
      flow.setAmount('10');
      await flow.requestQuote(opts());
      flow.acknowledge();
      await flow.confirm('Sunrise-4829');
      expect(repo.calls, ['quote'], reason: 'no step-up, no signature, no confirmation');
      expect(st().issue, FlowIssue.expired);
    });

    test('an already-submitted intent (409) is resolved by reading its status', () async {
      await quoted();
      repo.confirmScript.add(const ConflictFailure('This transfer was already submitted'));
      repo.statusScript.add(tx('SUBMITTED'));
      await flow.confirm('Sunrise-4829');
      expect(st().result!.status, TransferStatus.submitted);
      repo.statusScript.add(tx('POSTED'));
      await flow.checkStatus();
      expect(st().result!.status, TransferStatus.posted);
    });

    test('two quick taps send one confirmation', () async {
      await quoted();
      repo.confirmScript.add(tx('POSTED'));
      final a = flow.confirm('Sunrise-4829');
      final b = flow.confirm('Sunrise-4829');
      await Future.wait([a, b]);
      expect(repo.calls.where((x) => x.startsWith('confirm')).length, 1);
    });

    test('an empty credential sends nothing', () async {
      await quoted();
      await flow.confirm('');
      expect(repo.calls, ['quote']);
    });
  });

  group('failures before the confirmation is sent', () {
    test('a failed step-up sends no confirmation', () async {
      await quoted();
      repo.stepUpError = const NetworkFailure();
      await flow.confirm('Sunrise-4829');
      expect(repo.calls, ['quote', 'stepUp']);
      expect(st().stage, FlowStage.review);
      expect(st().error, isNotNull);
    });

    test('a signing failure sends no confirmation', () async {
      await quoted();
      repo.signError = StateError('no key');
      await flow.confirm('Sunrise-4829');
      expect(repo.calls, ['quote', 'stepUp', 'sign']);
      expect(st().issue, FlowIssue.signFailed);
    });

    test('a text that names another device is never signed', () async {
      await quoted();
      repo.deviceId = 'some-other-device';
      await flow.confirm('Sunrise-4829');
      expect(repo.calls, ['quote', 'stepUp']);
      expect(st().issue, FlowIssue.quoteMismatch);
    });
  });

  group('ambiguous outcomes', () {
    test('a dropped connection is never retried: the original intent\'s status decides, and POSTED is shown only if the SACCO says so', () async {
      await quoted();
      repo.confirmScript.add(const NetworkFailure());
      repo.statusScript.add(tx('POSTED'));
      await flow.confirm('Sunrise-4829');
      expect(repo.calls.where((x) => x.startsWith('confirm')).length, 1, reason: 'no automatic second confirmation');
      expect(repo.calls.last, 'status:intent-1');
      expect(st().result!.status, TransferStatus.posted);
    });

    test('when the status cannot be read either, nothing can be sent again and a new transfer cannot be started', () async {
      await quoted();
      repo.confirmScript.add(const NetworkFailure());
      repo.statusScript.add(const NetworkFailure());
      await flow.confirm('Sunrise-4829');
      expect(st().stage, FlowStage.unknown);
      expect(st().issue, FlowIssue.statusFailed);
      flow.reset();
      expect(st().stage, FlowStage.unknown, reason: 'a new attempt is refused until the outcome is known');
      await flow.confirm('Sunrise-4829');
      expect(repo.calls.where((x) => x.startsWith('confirm')).length, 1);
      repo.statusScript.add(tx('PENDING_APPROVAL'));
      await flow.checkStatus();
      expect(st().stage, FlowStage.result);
      expect(st().result!.status, TransferStatus.pendingApproval);
    });

    test('if the SACCO says the intent was never submitted, only the same intent can be confirmed again (never a new one)', () async {
      await quoted();
      repo.confirmScript.add(const ServerFailure());
      repo.statusScript.add(tx('QUOTED'));
      await flow.confirm('Sunrise-4829');
      expect(st().stage, FlowStage.review);
      expect(st().issue, FlowIssue.notSubmitted);
      repo.confirmScript.add(tx('POSTED'));
      await flow.confirm('Sunrise-4829');
      expect(repo.calls.where((x) => x == 'quote').length, 1, reason: 'no new quote was requested');
      expect(repo.calls.where((x) => x.startsWith('confirm')).toList(), ['confirm:intent-1', 'confirm:intent-1']);
    });

    test('a session that ends during the confirmation leaves the outcome unknown and sends nothing more', () async {
      await quoted();
      repo.confirmScript.add(const SessionExpiredFailure());
      await flow.confirm('Sunrise-4829');
      expect(st().stage, FlowStage.unknown);
      expect(st().issue, FlowIssue.sessionEnded);
      expect(repo.calls.where((x) => x.startsWith('confirm')).length, 1);
      expect(repo.calls.where((x) => x.startsWith('status')), isEmpty);
    });
  });

  group('routing', () {
    test('the transfer routes are closed unless the installation turns the module on, and need a signed-in member', () {
      expect(redirectFor(const SignedIn('M'), '/transfers'), '/home');
      expect(redirectFor(const SignedIn('M'), '/transfers/history', features: const Features(transfers: false)), '/home');
      expect(redirectFor(const SignedIn('M'), '/transfers', features: const Features(transfers: true)), isNull);
      expect(redirectFor(const SignedIn('M'), '/transfers', features: const Features(transfers: true, savings: false)), '/home');
      expect(redirectFor(const SignedOut(), '/transfers', features: const Features(transfers: true)), '/welcome');
      expect(Features.fromJson(null).transfers, isFalse, reason: 'off by default');
      expect(Features.fromJson({'savings': true}).transfers, isFalse);
      expect(Features.fromJson({'transfers': true}).transfers, isTrue);
    });
  });

  group('rules', () {
    test('amounts are parsed in whole cents without floating point', () {
      expect(TransferRules.parseCents('250'), 25000);
      expect(TransferRules.parseCents('250.5'), 25050);
      expect(TransferRules.parseCents('1,250.05'), 125005);
      expect(TransferRules.parseCents('0.07'), 7);
      expect(TransferRules.parseCents('.5'), isNull);
      expect(TransferRules.parseCents('1.234'), isNull);
      expect(TransferRules.parseCents('-5'), isNull);
      expect(TransferRules.parseCents('1e3'), isNull);
      expect(TransferRules.parseCents(''), isNull);
      expect(TransferRules.plain(25000), '250.00');
      expect(TransferRules.plain(7), '0.07');
      expect(TransferRules.plain(125005), '1250.05');
    });

    test('idempotency keys are 32 hex characters and differ', () {
      final a = TransferRules.newRequestId(), b = TransferRules.newRequestId();
      expect(a, matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(a, isNot(b));
    });

    test('the text to sign is checked field by field', () {
      final q = TransferQuote(intentId: 'i', status: 'QUOTED', sourceAccountNumber: 'S1', destinationAccountNumber: 'S2', amount: const Money.cents(1250), reference: 'r', expiresAt: DateTime.fromMillisecondsSinceEpoch(1800000000000, isUtc: true), message: 'SACCO-MOBILE-V2|TXN|t|e|d|i|TRANSFER|a1|a2|12.50|2.00|14.50|12.50|${TransferRules.sha256Hex('r')}|n|1800000000', nonce: 'n', note: '', fee: const Money.cents(200), totalDebit: const Money.cents(1450), amountCredited: const Money.cents(1250));
      String? check(TransferQuote x, {String? device = 'd'}) => TransferRules.checkQuote(x, sourceId: 'a1', destinationId: 'a2', sourceNumber: 'S1', destinationNumber: 'S2', cents: 1250, reference: 'r', deviceId: device);
      expect(check(q), isNull);
      expect(check(q, device: 'x'), 'device');
      TransferQuote with_(String message) => TransferQuote(intentId: 'i', status: 'QUOTED', sourceAccountNumber: 'S1', destinationAccountNumber: 'S2', amount: const Money.cents(1250), fee: const Money.cents(200), totalDebit: const Money.cents(1450), amountCredited: const Money.cents(1250), reference: 'r', expiresAt: q.expiresAt, message: message, nonce: 'n', note: '');
      expect(check(with_(q.message.replaceFirst('|12.50|', '|12.51|'))), 'amount');
      expect(check(with_(q.message.replaceFirst('|a2|', '|a9|'))), 'accounts');
      expect(check(with_(q.message.replaceFirst('|TRANSFER|', '|WITHDRAW|'))), 'format');
      expect(check(with_(q.message.replaceFirst('|i|TRANSFER', '|j|TRANSFER'))), 'intent');
      expect(check(with_(q.message.replaceFirst('|n|', '|m|'))), 'nonce');
      expect(check(with_(q.message.replaceFirst('|1800000000', '|1800000001'))), 'expiry');
      expect(check(with_(q.message.replaceFirst(TransferRules.sha256Hex('r'), TransferRules.sha256Hex('other')))), 'reference');
      expect(check(with_('garbage')), 'format');
      // the charge, the total and the amount credited are part of the signed text and must agree with the quote and with each other
      expect(check(with_(q.message.replaceFirst('|2.00|', '|0.00|'))), 'charges');
      expect(check(with_(q.message.replaceFirst('|14.50|', '|12.50|'))), 'charges');
      final parts = q.message.split('|')..[12] = '99.00';
      expect(check(with_(parts.join('|'))), 'charges');
      TransferQuote figures(int fee, int total, int credited) => TransferQuote(intentId: 'i', status: 'QUOTED', sourceAccountNumber: 'S1', destinationAccountNumber: 'S2', amount: const Money.cents(1250), fee: Money.cents(fee), totalDebit: Money.cents(total), amountCredited: Money.cents(credited), reference: 'r', expiresAt: q.expiresAt, message: q.message, nonce: 'n', note: '');
      expect(check(figures(200, 1400, 1250)), 'charges', reason: 'a total that is not the amount plus the charge');
      expect(check(figures(200, 1450, 1200)), 'charges', reason: 'the destination must receive the amount');
      expect(check(figures(-1, 1249, 1250)), 'charges', reason: 'a negative charge');
    });
  });

  group('financial transparency', () {
    test('a fee-bearing quote is reviewed, then the credential is asked for, and the SACCO\'s figures are what is signed', () async {
      repo.feeCents = 575;
      flow.select(source: 'a1', destination: 'a2');
      flow.setAmount('250.00');
      await flow.requestQuote(opts());
      expect(st().stage, FlowStage.review);
      expect(st().quote!.fee.cents, 575);
      expect(st().quote!.totalDebit.cents, 25575);
      expect(st().quote!.amountCredited.cents, 25000);
      expect(st().reviewed, isFalse, reason: 'the final debit is shown before any credential is asked for');
      await flow.confirm('Sunrise-4829');
      expect(repo.calls, ['quote'], reason: 'confirming before reviewing sends nothing, not even a step-up');
      flow.acknowledge();
      expect(st().reviewed, isTrue);
      repo.confirmScript.add(tx('POSTED'));
      await flow.confirm('Sunrise-4829');
      expect(repo.calls, ['quote', 'stepUp', 'sign', 'confirm:intent-1']);
    });

    test('a zero fee is stated explicitly as zero', () async {
      await quoted();
      expect(st().quote!.fee.cents, 0);
      expect(st().quote!.fee.isZero, isTrue);
      expect(st().quote!.totalDebit.cents, st().quote!.amount.cents);
    });

    test('a quote whose figures do not add up is never offered for confirmation', () async {
      repo.feeCents = 500;
      repo.totalOverrideCents = 25000; // the SACCO says the total is the amount, but states a charge
      flow.select(source: 'a1', destination: 'a2');
      flow.setAmount('250.00');
      await flow.requestQuote(opts());
      expect(st().stage, FlowStage.form);
      expect(st().issue, FlowIssue.quoteMismatch);
      expect(repo.calls, ['quote', 'cancel:intent-1']);
    });

    test('changing the details after the review withdraws the acknowledgement', () async {
      await quoted();
      flow.edit();
      expect(st().reviewed, isFalse);
      expect(st().stage, FlowStage.form);
    });

    test('a charge that changed after the quote ends as FAILED and nothing posts; only a new quote can continue', () async {
      repo.feeCents = 500;
      await quoted();
      repo.confirmScript.add(const ConflictFailure('CHARGES_CHANGED: the charges changed after the quote'));
      repo.statusScript.add(tx('FAILED', failure: 'CHARGES_CHANGED'));
      await flow.confirm('Sunrise-4829');
      expect(st().stage, FlowStage.result);
      expect(st().result!.status, TransferStatus.failed);
      expect(st().result!.failureCode, 'CHARGES_CHANGED');
      expect(st().result!.status.movedMoney, isFalse);
      flow.reset();
      expect(st().stage, FlowStage.form, reason: 'a new attempt (a new quote) is allowed');
    });
  });
}
