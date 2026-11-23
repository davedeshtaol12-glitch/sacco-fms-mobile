// Phase 7E-3B against the REAL Spring Boot API (packaged jar, isolated V54 database): the app's own transfer
// code (TransferRepository and the TransferFlow state machine) runs against the real server. Covers legitimate
// transfers with independent ledger reconciliation, pending approvals and rejections, replay, concurrency, lost
// responses, expired and forged proofs, forged key levels and other members' accounts.
//
// IMPORTANT: the "hardware" key is SIMULATED in Dart (see hardware_real_test.dart) and the isolated server runs
// with unverified keys allowed (HARDWARE_CLAIMED) because a simulated key carries no real attestation. The test
// that sets the production rule (HARDWARE) shows the server refusing such a key. Nothing here proves real
// hardware behaviour. Run through integration_real/run_isolated.sh.
import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sacco_fms_mobile/core/network/api_client.dart';
import 'package:sacco_fms_mobile/core/network/api_exception.dart';
import 'package:sacco_fms_mobile/features/transfers/data/transfer_flow.dart';
import 'package:sacco_fms_mobile/features/transfers/data/transfer_models.dart';
import 'package:sacco_fms_mobile/features/transfers/data/transfer_repository.dart';

import 'hardware_real_test.dart' show Phone, admin, apiUrl, good, ids, member, must, sql;

/// Drops a confirmation the way a failing mobile network does: before the server sees it, or after the server has processed it.
class DroppingAdapter implements HttpClientAdapter {
  DroppingAdapter(this.inner);
  final HttpClientAdapter inner;
  bool dropRequest = false, dropResponse = false;
  int confirmsSeen = 0;
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    final confirm = o.path.contains('/confirm');
    if (confirm) confirmsSeen++;
    if (confirm && dropRequest) {
      dropRequest = false;
      throw DioException.connectionError(requestOptions: o, reason: 'connection lost before the request was processed');
    }
    final r = await inner.fetch(o, body, cancel);
    if (confirm && dropResponse) {
      dropResponse = false;
      throw DioException.connectionError(requestOptions: o, reason: 'connection lost after the server answered');
    }
    return r;
  }

  @override
  void close({bool force = false}) => inner.close(force: force);
}

class Rig {
  Rig(this.phone, {DroppingAdapter? dropper}) {
    final adapter = dropper ?? DroppingAdapter(Dio().httpClientAdapter);
    dropping = adapter;
    api = ApiClient(baseUrl: apiUrl, sessions: phone.sessions, dio: Dio()..httpClientAdapter = adapter);
    repo = TransferRepository(api: api, signer: phone.signer);
    container = ProviderContainer(overrides: [transferRepositoryProvider.overrideWithValue(repo)]);
    container.listen(transferFlowProvider, (_, _) {});
  }
  final Phone phone;
  late final DroppingAdapter dropping;
  late final ApiClient api;
  late final TransferRepository repo;
  late final ProviderContainer container;
  TransferFlowState get state => container.read(transferFlowProvider);
  TransferFlow get flow => container.read(transferFlowProvider.notifier);

  Future<TransferOptions> options() => repo.options();

  /// The member's own form entries, through the app's own flow.
  Future<void> quote(String member, String from, String to, String amount, {String reference = ''}) async {
    final o = await options();
    flow.select(source: ids['$member-$from'], destination: ids['$member-$to']);
    flow.setAmount(amount);
    flow.setReference(reference);
    await flow.requestQuote(o);
    if (state.stage == FlowStage.review) flow.acknowledge(); // the member has read the final debit and continues
  }
}

int journals() => int.parse(sql('select count(*) from journal_entries'));
int transfers() => int.parse(sql('select count(*) from savings_transfers'));
double ledger(String accountId) => double.parse(sql("select coalesce(sum(l.credit-l.debit),0) from savings_transactions x join journal_lines l on l.journal_entry_id=x.journal_entry_id and l.tenant_id=x.tenant_id and l.account_id='${ids['liab']}' where x.savings_account_id='$accountId'"));

Future<Phone> enrolled(String m, String phone) async {
  await member(m, phone);
  final p = Phone(hardware: true, level: 'TEE');
  await p.enrol(m, phone);
  return p;
}

/// Source, destination, clearing account and the ledger, recomputed independently of the app and of the API's own balances.
void reconcile({required String intentId, required String srcAccount, required String dstAccount, required double srcBefore, required double dstBefore, required double amount, double fee = 0}) {
  expect(ledger(srcAccount), closeTo(srcBefore - amount - fee, 0.001), reason: 'source recomputed from its ledger lines (amount plus charge)');
  expect(ledger(dstAccount), closeTo(dstBefore + amount, 0.001), reason: 'destination recomputed from its ledger lines');
  final out = sql("select out_journal_id from mobile_evidence where intent_id='$intentId' and out_journal_id is not null limit 1");
  final inn = sql("select in_journal_id from mobile_evidence where intent_id='$intentId' and in_journal_id is not null limit 1");
  expect(out, isNotEmpty);
  expect(inn, isNotEmpty);
  expect(double.parse(sql("select coalesce(sum(debit-credit),0) from journal_lines where journal_entry_id in ('$out','$inn')")), closeTo(0, 0.0001), reason: 'both journals balance');
  expect(double.parse(sql("select coalesce(sum(debit-credit),0) from journal_lines where journal_entry_id in ('$out','$inn') and account_id='${ids['clearing']}'")), closeTo(0, 0.0001), reason: 'the clearing account nets to zero across the transfer');
  expect(double.parse(sql("select coalesce(sum(credit),0) from journal_lines where journal_entry_id='$out' and account_id='${ids['clearing']}'")), closeTo(amount, 0.001), reason: 'the clearing account carried exactly the amount');
  expect(double.parse(sql('select coalesce(sum(debit-credit),0) from journal_lines')), closeTo(0, 0.0001), reason: 'the whole ledger balances');
}

void main() {
  setUpAll(() async {
    admin = Dio(BaseOptions(baseUrl: apiUrl.toString().replaceAll(RegExp(r'/$'), ''), validateStatus: (s) => s != null && s < 500));
    final l = await admin.post('/api/v1/auth/login', data: {'tenantCode': 'FLUT', 'email': must('SACCO_REAL_ADMIN'), 'password': must('SACCO_REAL_ADMIN_PASSWORD')});
    admin.options.headers['authorization'] = 'Bearer ${l.data['accessToken']}';
    ids['product'] = sql("select id from financial_products where code='ORD'");
    for (final e in {'cash': '1000', 'liab': '2000', 'exp': '5000', 'accrued': '2100'}.entries) {
      ids[e.key] = sql("select id from gl_accounts where account_code='${e.value}'");
    }
    var clearing = sql("select id from gl_accounts where account_code='2900'");
    if (clearing.isEmpty) {
      clearing = (await admin.post('/api/v1/ledger/accounts', data: {'accountCode': '2900', 'name': 'Transfer clearing', 'accountType': 'LIABILITY'})).data['id'] as String;
    }
    ids['clearing'] = clearing;
    final s = await admin.put('/api/v1/mobile-admin/banking-settings', data: {'memberTransfersEnabled': true, 'transferClearingGlId': clearing, 'transferMinKeySecurity': 'HARDWARE_CLAIMED', 'transferDailyLimit': '5000.00', 'transferIntentSeconds': 30});
    expect(s.statusCode, 200, reason: '${s.data}');
    expect(s.data['transfersAllowedOnInstallation'], isTrue);
  });

  test('a transfer made through the app\'s own flow posts exactly once and reconciles against the ledger, the clearing account and the evidence', () async {
    final p = await enrolled('TR-1', '0933000001');
    final r = Rig(p);
    final a = ids['TR-1-A']!, b = ids['TR-1-B']!;
    final j0 = journals(), t0 = transfers();
    await r.quote('TR-1', 'A', 'B', '125.50', reference: 'rent share');
    expect(r.state.stage, FlowStage.review, reason: r.state.error);
    await r.flow.confirm(good);
    expect(r.state.stage, FlowStage.result, reason: r.state.error);
    final t = r.state.result!;
    expect(t.status, TransferStatus.posted);
    expect(t.receiptNumber, isNotNull);
    expect(journals(), j0 + 2);
    expect(transfers(), t0 + 1);
    reconcile(intentId: t.id, srcAccount: a, dstAccount: b, srcBefore: 1000, dstBefore: 0, amount: 125.50);
    final acc = await p.api.get('/api/v1/mobile/savings/accounts/$a', auth: true) as Map;
    expect(acc['balance'], 874.5, reason: 'the API\'s balance agrees with the recomputed ledger');
    final receipt = await r.repo.receipt(t.id);
    expect(receipt.totalDebited.cents, 12550);
    expect(receipt.fee.cents, 0);
    expect(receipt.reference, 'rent share');
    expect(sql("select count(*) from mobile_evidence where intent_id='${t.id}' and entry_type='AUTH_ACCEPTED'"), '1');
    expect(sql("select outcome from mobile_evidence where intent_id='${t.id}' and entry_type='OUTCOME' order by seq desc limit 1"), 'POSTED');
    expect(((await admin.get('/api/v1/mobile-admin/evidence/verify')).data as Map)['ok'], isTrue);
    final hist = await r.repo.history();
    expect(hist.items.first.status, TransferStatus.posted);
  });

  test('replay and concurrency: simultaneous confirmations of one intent post once, and a later replay is refused', () async {
    final p = await enrolled('TR-2', '0933000002');
    final r = Rig(p);
    final j0 = journals(), t0 = transfers();
    await r.repo.stepUp();
    final q = await r.repo.quote(clientRequestId: 'tr2-q1', sourceId: ids['TR-2-A']!, destinationId: ids['TR-2-B']!, amount: '40.00');
    final sig = await r.repo.sign(q.message);
    final results = await Future.wait([for (var i = 0; i < 4; i++) r.repo.confirm(q.intentId, signature: sig, credential: good).then<Object>((v) => v, onError: (Object e) => e)]);
    final ok = results.whereType<TransferTransaction>().toList();
    expect(ok.length, 1, reason: 'exactly one of the simultaneous confirmations succeeds: $results');
    expect(ok.single.status, TransferStatus.posted);
    expect(results.whereType<ApiException>().length, 3);
    expect(journals(), j0 + 2);
    expect(transfers(), t0 + 1);
    await expectLater(r.repo.confirm(q.intentId, signature: sig, credential: good), throwsA(isA<ConflictFailure>()));
    expect(journals(), j0 + 2, reason: 'the replay posted nothing');
    // the same clientRequestId returns the same intent, and a different body with it is refused
    final again = await r.repo.quote(clientRequestId: 'tr2-q1', sourceId: ids['TR-2-A']!, destinationId: ids['TR-2-B']!, amount: '40.00');
    expect(again.intentId, q.intentId);
    await expectLater(r.repo.quote(clientRequestId: 'tr2-q1', sourceId: ids['TR-2-A']!, destinationId: ids['TR-2-B']!, amount: '41.00'), throwsA(isA<ConflictFailure>()));
    reconcile(intentId: q.intentId, srcAccount: ids['TR-2-A']!, dstAccount: ids['TR-2-B']!, srcBefore: 1000, dstBefore: 0, amount: 40);
  });

  test('refused confirmations never post: wrong credential, forged text, no step-up, wrong device proof', () async {
    final p = await enrolled('TR-3', '0933000003');
    final r = Rig(p);
    final j0 = journals(), t0 = transfers();
    // no step-up on this session yet
    final q0 = await r.repo.quote(clientRequestId: 'tr3-q0', sourceId: ids['TR-3-A']!, destinationId: ids['TR-3-B']!, amount: '10.00');
    final s0 = await r.repo.sign(q0.message);
    await expectLater(r.repo.confirm(q0.intentId, signature: s0, credential: good), throwsA(isA<ForbiddenFailure>().having((e) => e.message, 'message', startsWith('STEP_UP_REQUIRED'))));
    await r.repo.stepUp();
    // wrong credential
    await expectLater(r.repo.confirm(q0.intentId, signature: s0, credential: 'not-the-credential'), throwsA(isA<UnauthenticatedFailure>()));
    // a signature over a text with a different amount
    final forged = await r.repo.sign(q0.message.replaceFirst('|10.00|', '|1000.00|'));
    await expectLater(r.repo.confirm(q0.intentId, signature: forged, credential: good), throwsA(isA<UnauthenticatedFailure>()));
    // a signature made by another phone's key
    final other = Phone(hardware: true, level: 'TEE');
    final foreign = await other.signer.sign(q0.message);
    await expectLater(r.repo.confirm(q0.intentId, signature: foreign, credential: good), throwsA(isA<UnauthenticatedFailure>()));
    expect(journals(), j0);
    expect(transfers(), t0);
    expect(sql("select status from mobile_transaction_intents where id='${q0.intentId}'"), 'QUOTED', reason: 'refused confirmations do not consume the intent');
    expect(sql("select count(*) from mobile_evidence where intent_id='${q0.intentId}' and entry_type='AUTH_REFUSED'"), isNot('0'));
    // and the right one still works once
    expect((await r.repo.confirm(q0.intentId, signature: s0, credential: good)).status, TransferStatus.posted);
    expect(journals(), j0 + 2);
  });

  test('an expired quote cannot be confirmed (the server\'s clock decides), and nothing posts', () async {
    final p = await enrolled('TR-4', '0933000004');
    final r = Rig(p);
    final j0 = journals();
    await r.quote('TR-4', 'A', 'B', '5.00');
    expect(r.state.stage, FlowStage.review, reason: r.state.error);
    await Future<void>.delayed(const Duration(seconds: 32));
    // the app's own clock check refuses first; to prove the server's refusal, call it directly with a valid proof
    await r.repo.stepUp();
    final q = r.state.quote!;
    await expectLater(r.repo.confirm(q.intentId, signature: await r.repo.sign(q.message), credential: good), throwsA(isA<GoneFailure>()));
    await r.flow.confirm(good);
    expect(r.state.error != null || r.state.issue != null, isTrue);
    expect(journals(), j0);
  }, timeout: const Timeout(Duration(seconds: 120)));

  test('a forged key level cannot move money under the production rule: the server verifies attestation, a simulated key has none', () async {
    final p = await enrolled('TR-5', '0933000005');
    final r = Rig(p);
    final j0 = journals(), t0 = transfers();
    expect((await admin.put('/api/v1/mobile-admin/banking-settings', data: {'transferMinKeySecurity': 'HARDWARE'})).statusCode, 200);
    try {
      final o = await r.options();
      expect(o.keySecurityLevel, 'TEE', reason: 'the app claims hardware');
      expect(o.keyAllowed, isFalse);
      expect(o.canTransfer, isFalse);
      expect(o.keyBlockCode, 'KEY_NOT_ATTESTED');
      await r.quote('TR-5', 'A', 'B', '10.00');
      expect(r.state.blocked, isTrue);
      expect(r.state.error, contains('KEY_NOT_ATTESTED'));
      expect(sql("select count(*) from mobile_transaction_intents where member_id='${ids['TR-5']}'"), '0');
      expect(journals(), j0);
      expect(transfers(), t0);
      expect((await p.call('GET', '/api/v1/mobile/dashboard')).statusCode, 200, reason: 'read-only banking continues');
    } finally {
      await admin.put('/api/v1/mobile-admin/banking-settings', data: {'transferMinKeySecurity': 'HARDWARE_CLAIMED'});
    }
  });

  test('accounts that are not the member\'s are indistinguishable from unknown ones, and the switch off refuses everything', () async {
    final p = await enrolled('TR-6', '0933000006');
    final r = Rig(p);
    final j0 = journals();
    await expectLater(r.repo.quote(clientRequestId: 'tr6-x', sourceId: ids['TR-1-A']!, destinationId: ids['TR-6-B']!, amount: '1.00'), throwsA(isA<NotFoundFailure>()));
    await expectLater(r.repo.quote(clientRequestId: 'tr6-y', sourceId: ids['TR-6-A']!, destinationId: ids['TR-1-B']!, amount: '1.00'), throwsA(isA<NotFoundFailure>()));
    await expectLater(r.repo.quote(clientRequestId: 'tr6-z', sourceId: ids['TR-6-A']!, destinationId: ids['TR-6-B']!, amount: '999999.00'), throwsA(isA<ValidationFailure>()));
    expect(sql("select count(*) from mobile_transaction_intents where member_id='${ids['TR-6']}'"), '0');
    expect(journals(), j0);
    expect((await admin.put('/api/v1/mobile-admin/banking-settings', data: {'memberTransfersEnabled': false})).statusCode, 200);
    try {
      expect((await r.options()).enabled, isFalse);
      await expectLater(r.repo.quote(clientRequestId: 'tr6-off', sourceId: ids['TR-6-A']!, destinationId: ids['TR-6-B']!, amount: '1.00'), throwsA(isA<ForbiddenFailure>()));
    } finally {
      await admin.put('/api/v1/mobile-admin/banking-settings', data: {'memberTransfersEnabled': true});
    }
    expect(journals(), j0);
  });

  test('a response lost after the server posted: the app never resends, reads the original intent, and shows POSTED exactly once', () async {
    final p = await enrolled('TR-7', '0933000007');
    final r = Rig(p);
    final j0 = journals(), t0 = transfers();
    await r.quote('TR-7', 'A', 'B', '33.00');
    expect(r.state.stage, FlowStage.review, reason: r.state.error);
    r.dropping.dropResponse = true;
    await r.flow.confirm(good);
    expect(r.dropping.confirmsSeen, 1, reason: 'one confirmation left the phone');
    expect(r.state.stage, FlowStage.result, reason: '${r.state.stage} ${r.state.error}');
    expect(r.state.result!.status, TransferStatus.posted);
    expect(journals(), j0 + 2);
    expect(transfers(), t0 + 1);
    reconcile(intentId: r.state.result!.id, srcAccount: ids['TR-7-A']!, dstAccount: ids['TR-7-B']!, srcBefore: 1000, dstBefore: 0, amount: 33);
  });

  test('a request lost before the server saw it: the status says not submitted, and the same intent (never a new one) can be confirmed', () async {
    final p = await enrolled('TR-8', '0933000008');
    final r = Rig(p);
    final j0 = journals();
    await r.quote('TR-8', 'A', 'B', '12.00');
    final intent = r.state.quote!.intentId;
    r.dropping.dropRequest = true;
    await r.flow.confirm(good);
    expect(r.state.stage, FlowStage.review);
    expect(r.state.issue, FlowIssue.notSubmitted);
    expect(journals(), j0, reason: 'nothing posted');
    await r.flow.confirm(good);
    expect(r.state.result!.status, TransferStatus.posted);
    expect(r.state.result!.id, intent);
    expect(sql("select count(*) from mobile_transaction_intents where member_id='${ids['TR-8']}'"), '1', reason: 'one intent for the whole story');
    expect(journals(), j0 + 2);
  });

  test('charges: the quote states the SACCO\'s fee schedule, the device signs it, the engine charges exactly that, and a changed charge refuses the transfer', () async {
    var income = sql("select id from gl_accounts where account_code='4100'");
    if (income.isEmpty) income = (await admin.post('/api/v1/ledger/accounts', data: {'accountCode': '4100', 'name': 'Fee income', 'accountType': 'INCOME'})).data['id'] as String;
    final sch = await admin.post('/api/v1/fees/schedules', data: {'code': 'TRF', 'name': 'Transfer fee', 'appliesTo': 'SAVINGS_TRANSFER', 'method': 'FIXED', 'fixedAmount': '5.00', 'incomeGlId': income, 'effectiveFrom': DateTime.now().subtract(const Duration(days: 1)).toIso8601String().substring(0, 10)});
    expect(sch.statusCode, 200, reason: '${sch.data}');
    final p = await enrolled('TR-10', '0933000010');
    final r = Rig(p);
    final j0 = journals();
    await r.quote('TR-10', 'A', 'B', '100.00');
    expect(r.state.stage, FlowStage.review, reason: r.state.error);
    final q = r.state.quote!;
    expect(q.fee.cents, 500, reason: 'the charge comes from the fee schedule, not from the app');
    expect(q.totalDebit.cents, 10500);
    expect(q.amountCredited.cents, 10000);
    expect(q.message, startsWith('SACCO-MOBILE-V2|TXN|'));
    await r.flow.confirm(good);
    expect(r.state.result!.status, TransferStatus.posted, reason: r.state.error);
    final t = r.state.result!;
    reconcile(intentId: t.id, srcAccount: ids['TR-10-A']!, dstAccount: ids['TR-10-B']!, srcBefore: 1000, dstBefore: 0, amount: 100, fee: 5);
    final receipt = await r.repo.receipt(t.id);
    expect(receipt.fee.cents, 500);
    expect(receipt.totalDebited.cents, 10500);
    expect(double.parse(sql("select coalesce(sum(credit-debit),0) from journal_lines where account_id='$income'")), closeTo(5.0, 0.001), reason: 'the fee income account holds exactly the charge');
    expect(journals(), greaterThan(j0));
    // a charge that changes after the quote: the transfer is refused and nothing posts
    r.flow.reset();
    final j1 = journals();
    await r.quote('TR-10', 'A', 'B', '50.00');
    expect(r.state.quote!.fee.cents, 500);
    final sch2 = await admin.post('/api/v1/fees/schedules', data: {'code': 'TRF2', 'name': 'Second fee', 'appliesTo': 'SAVINGS_TRANSFER', 'method': 'FIXED', 'fixedAmount': '2.00', 'incomeGlId': income, 'effectiveFrom': DateTime.now().subtract(const Duration(days: 1)).toIso8601String().substring(0, 10)});
    expect(sch2.statusCode, 200, reason: '${sch2.data}');
    final intent = r.state.quote!.intentId;
    await r.flow.confirm(good);
    expect(r.state.stage, FlowStage.result, reason: '${r.state.stage} ${r.state.error}');
    expect(r.state.result!.status, TransferStatus.failed);
    expect(r.state.result!.failureCode, 'CHARGES_CHANGED');
    expect(journals(), j1, reason: 'a refused transfer posts nothing');
    expect(sql("select status from mobile_transaction_intents where id='$intent'"), 'FAILED');
    expect(ledger(ids['TR-10-A']!), closeTo(895, 0.001));
    r.flow.reset();
    await r.quote('TR-10', 'A', 'B', '50.00');
    expect(r.state.quote!.fee.cents, 700, reason: 'a new quote shows the new charges');
    // the later tests in this run assume no charges: both schedules are deactivated
    for (final c in ['TRF', 'TRF2']) {
      final id = sql("select id from fee_schedules where code='$c'");
      expect((await admin.post('/api/v1/fees/schedules/$id/deactivate')).statusCode, 200);
    }
  });

  test('approval policy: a transfer waits (no money, no journal), is POSTED after approval, and a rejected one never posts', () async {
    final pol = await admin.post('/api/v1/approvals/policies', data: {'requestType': 'SAVINGS_TRANSFER', 'name': 'Transfers', 'minAmount': '0', 'effectiveFrom': DateTime.now().subtract(const Duration(days: 1)).toIso8601String().substring(0, 10), 'levels': [{'approverRole': 'TENANT_ADMIN', 'requiredApprovals': 1}]});
    expect(pol.statusCode, 200, reason: '${pol.data}');
    final p = await enrolled('TR-9', '0933000009');
    final r = Rig(p);
    final j0 = journals();
    // pending, then approved
    await r.quote('TR-9', 'A', 'B', '70.00');
    await r.flow.confirm(good);
    expect(r.state.result!.status, TransferStatus.pendingApproval, reason: r.state.error);
    expect(r.state.result!.status.movedMoney, isFalse);
    expect(journals(), j0, reason: 'nothing is posted while waiting');
    expect(ledger(ids['TR-9-A']!), closeTo(1000, 0.001));
    final intent1 = r.state.result!.id;
    final ap1 = sql("select approval_request_id from mobile_transaction_intents where id='$intent1'");
    expect(ap1, isNotEmpty);
    // an approver other than the system actor decides (admin2 logs in separately)
    final admin2 = Dio(BaseOptions(baseUrl: apiUrl.toString().replaceAll(RegExp(r'/$'), ''), validateStatus: (s) => s != null && s < 500));
    final l2 = await admin2.post('/api/v1/auth/login', data: {'tenantCode': 'FLUT', 'email': 'admin2@flut.local', 'password': must('SACCO_REAL_ADMIN_PASSWORD')});
    admin2.options.headers['authorization'] = 'Bearer ${l2.data['accessToken']}';
    final ok = await admin2.post('/api/v1/approvals/$ap1/approve', data: {'comment': 'ok'});
    expect(ok.statusCode, 200, reason: '${ok.data}');
    await r.flow.checkStatus();
    expect(r.state.result!.status, TransferStatus.posted);
    expect(journals(), j0 + 2);
    reconcile(intentId: intent1, srcAccount: ids['TR-9-A']!, dstAccount: ids['TR-9-B']!, srcBefore: 1000, dstBefore: 0, amount: 70);
    // pending, then rejected
    r.flow.reset();
    await r.quote('TR-9', 'A', 'B', '20.00');
    await r.flow.confirm(good);
    expect(r.state.result!.status, TransferStatus.pendingApproval);
    final ap2 = sql("select approval_request_id from mobile_transaction_intents where id='${r.state.result!.id}'");
    final rej = await admin2.post('/api/v1/approvals/$ap2/reject', data: {'comment': 'not now'});
    expect(rej.statusCode, 200, reason: '${rej.data}');
    await r.flow.checkStatus();
    expect(r.state.result!.status, TransferStatus.rejected);
    expect(journals(), j0 + 2, reason: 'a rejected transfer posts nothing');
    expect(ledger(ids['TR-9-A']!), closeTo(930, 0.001));
    expect(ledger(ids['TR-9-B']!), closeTo(70, 0.001));
    expect(((await admin.get('/api/v1/mobile-admin/evidence/verify')).data as Map)['ok'], isTrue);
  });

}
