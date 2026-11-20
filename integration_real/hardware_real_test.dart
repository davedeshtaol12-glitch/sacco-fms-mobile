// Phase 7E-3A against the REAL Spring Boot API (packaged jar, isolated V53 database, development OUTBOX
// one-time codes): key protection levels, DER signatures, the hardware-key rule for money movement, the
// move from a software key to a hardware key, lost-device key blocking, and the immutable evidence of
// signed transfers. Run through integration_real/run_isolated.sh (it seeds first).
//
// IMPORTANT: the "hardware" key here is SIMULATED in Dart (a P-256 key whose protection level the test
// asserts, signing in ASN.1 DER like the Android Keystore and the Secure Enclave do). That exercises the
// app's registration, signing format and the SACCO's rules against the real server. It proves nothing about
// real hardware: that needs a device run.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sacco_fms_mobile/core/network/api_client.dart';
import 'package:sacco_fms_mobile/core/network/api_exception.dart';
import 'package:sacco_fms_mobile/core/security/active_device_signer.dart';
import 'package:sacco_fms_mobile/core/security/device_key_store.dart';
import 'package:sacco_fms_mobile/core/security/native_device_key_store.dart';
import 'package:sacco_fms_mobile/core/security/secure_store.dart';
import 'package:sacco_fms_mobile/core/security/session_store.dart';
import 'package:sacco_fms_mobile/features/auth/data/auth_repository.dart';
import 'package:sacco_fms_mobile/features/auth/data/hardware_upgrade.dart';

final env = Platform.environment;
String must(String k) => env[k] ?? (throw StateError('set $k'));
final apiUrl = Uri.parse(env['SACCO_REAL_API'] ?? 'http://127.0.0.1:18080');
const good = 'Sunrise-4829';

String sql(String q) {
  final r = Process.runSync('docker', ['exec', must('SACCO_REAL_PG'), 'psql', '-U', 'sacco', '-d', must('SACCO_REAL_DB'), '-Atc', q]);
  if (r.exitCode != 0) throw StateError(r.stderr as String);
  return (r.stdout as String).trim();
}

/// SQL that is expected to be refused; returns the database's error text.
String sqlRefused(String q) {
  final r = Process.runSync('docker', ['exec', must('SACCO_REAL_PG'), 'psql', '-U', 'sacco', '-d', must('SACCO_REAL_DB'), '-Atc', q]);
  expect(r.exitCode != 0 || (r.stderr as String).contains('ERROR'), isTrue, reason: 'the database must refuse: $q');
  return r.stderr as String;
}

/// DER-encodes a 64-byte r||s signature (what the platform key stores return).
Uint8List toDer(List<int> p1363) {
  List<int> i(List<int> v) {
    var b = v.sublist(v.indexWhere((x) => x != 0) < 0 ? 31 : v.indexWhere((x) => x != 0));
    if (b.first & 0x80 != 0) b = [0, ...b];
    return [0x02, b.length, ...b];
  }

  final body = [...i(p1363.sublist(0, 32)), ...i(p1363.sublist(32))];
  return Uint8List.fromList([0x30, body.length, ...body]);
}

/// A simulated hardware-backed key: signs in DER and reports [level].
class SimulatedHardwareKeys implements NativeKeys {
  SimulatedHardwareKeys(MemorySecureStore store, {this.level = 'TEE', this.availableOnPhone = true}) : _inner = DeviceKeyStore(store, platformPrefix: 'sim'), keyStore = store;
  final MemorySecureStore keyStore;
  final DeviceKeyStore _inner;
  final String level;
  bool availableOnPhone;
  final MemorySecureStore storeCopy = MemorySecureStore();
  @override
  Future<NativeKeyStatus> status() async => NativeKeyStatus(available: availableOnPhone, level: level);
  @override
  Future<DeviceIdentity> identity() async {
    final id = await _inner.identity();
    return DeviceIdentity(deviceId: id.deviceId, publicKeyBase64: id.publicKeyBase64, securityLevel: level);
  }

  /// A simulated key has no platform attestation: it registers without a chain, so the real server keeps it unverified (this run proves exactly that).
  @override
  Future<DeviceIdentity> identityWithAttestation(String? challenge) => identity();
  @override
  Future<void> markRegistered() async {}
  @override
  Future<bool> hasIdentity() => _inner.hasIdentity();
  @override
  Future<String> sign(String message) async => base64.encode(toDer(base64.decode(await _inner.sign(message))));
  @override
  Future<void> wipe() => _inner.wipe();
}

class Phone {
  Phone({bool hardware = false, String level = 'TEE'}) {
    sessions = SessionStore(store);
    final soft = DeviceKeyStore(store, platformPrefix: 'android');
    final nativeKeys = SimulatedHardwareKeys(MemorySecureStore(), level: level, availableOnPhone: hardware);
    signer = ActiveDeviceSigner(store, software: soft, native: nativeKeys);
    api = ApiClient(baseUrl: apiUrl, sessions: sessions, onSessionExpired: () => expired++);
    auth = AuthRepository(api: api, keys: signer, sessions: sessions, tenantCode: 'FLUT', platform: 'ANDROID');
    native = nativeKeys;
  }
  final MemorySecureStore store = MemorySecureStore();
  late final SessionStore sessions;
  late final ActiveDeviceSigner signer;
  late final SimulatedHardwareKeys native;
  late final ApiClient api;
  late final AuthRepository auth;
  int expired = 0;

  Future<void> enrol(String member, String phone) async {
    final ch = await auth.startEnrol(member, phone);
    final t = await auth.verifyCode(OtpFlow.enrol, ch.challengeId, sql("select code from otp_outbox where challenge_id='${ch.challengeId}'"));
    expect((await auth.completeEnrol(t, good)).isActive, isTrue);
    await auth.login(member, good);
  }

  /// A raw authenticated call (the app has no transfer screens in this phase).
  Future<Response<dynamic>> call(String method, String path, [Object? body]) => Dio(BaseOptions(baseUrl: apiUrl.toString(), validateStatus: (s) => true)).request<dynamic>(path, data: body, options: Options(method: method, headers: {'authorization': 'Bearer ${sessions.accessToken}'}));

  Future<void> stepUp() async {
    final info = await auth.sessionInfo();
    final ch = (await call('POST', '/api/v1/mobile/device/challenge')).data as Map;
    final sig = await signer.sign(SignedMessages.stepUp(info.sessionId, info.deviceId, ch['nonce'] as String));
    expect((await call('POST', '/api/v1/mobile/device/verify', {'challengeId': ch['challengeId'], 'signature': sig})).statusCode, 200);
  }

  Future<Response<dynamic>> quote(String cid, String from, String to, String amount) => call('POST', '/api/v1/mobile/transfers/quote', {'clientRequestId': cid, 'sourceAccountId': from, 'destinationAccountId': to, 'amount': amount, 'reference': 'hw test'});
  Future<Response<dynamic>> confirm(Map q, {String credential = good, String? signText}) async => call('POST', '/api/v1/mobile/transfers/${q['intentId']}/confirm', {'signature': await signer.sign(signText ?? q['message'] as String), 'credential': credential});
}

late Dio admin;
final ids = <String, String>{};

String idOf(String q) => sql(q);

Future<void> member(String number, String phone, {String deposit = '1000.00'}) async {
  final r = await admin.post('/api/v1/members', data: {'memberNumber': number, 'fullName': 'Hardware $number', 'phone': phone});
  final m = r.data['id'] as String;
  for (final suffix in ['A', 'B']) {
    final a = await admin.post('/api/v1/savings/accounts', data: {'memberId': m, 'productId': ids['product'], 'accountNumber': '$number-$suffix', 'liabilityGlId': ids['liab'], 'interestExpenseGlId': ids['exp'], 'accruedInterestGlId': ids['accrued']});
    ids['$number-$suffix'] = a.data['id'] as String;
  }
  ids[number] = m;
  final d = await admin.post('/api/v1/savings/accounts/${ids['$number-A']}/deposits', data: {'amount': deposit, 'cashGlId': ids['cash'], 'idempotencyKey': 'hw-dep-$number'});
  expect(d.statusCode, 200, reason: '${d.data}');
}

Future<dynamic> staffJson(String path) async => (await admin.get(path)).data;

void main() {
  setUpAll(() async {
    admin = Dio(BaseOptions(baseUrl: apiUrl.toString().replaceAll(RegExp(r'/$'), ''), validateStatus: (s) => s != null && s < 500));
    final l = await admin.post('/api/v1/auth/login', data: {'tenantCode': 'FLUT', 'email': must('SACCO_REAL_ADMIN'), 'password': must('SACCO_REAL_ADMIN_PASSWORD')});
    admin.options.headers['authorization'] = 'Bearer ${l.data['accessToken']}';
    ids['product'] = sql("select id from financial_products where code='ORD'");
    for (final e in {'cash': '1000', 'liab': '2000', 'exp': '5000', 'accrued': '2100'}.entries) {
      ids[e.key] = sql("select id from gl_accounts where account_code='${e.value}'");
    }
    final gl = await admin.post('/api/v1/ledger/accounts', data: {'accountCode': '2900', 'name': 'Transfer clearing', 'accountType': 'LIABILITY'});
    ids['clearing'] = gl.data['id'] as String;
    final s = await admin.put('/api/v1/mobile-admin/banking-settings', data: {'memberTransfersEnabled': true, 'transferClearingGlId': ids['clearing'], 'transferMinKeySecurity': 'HARDWARE_CLAIMED', 'transferDailyLimit': '5000.00'});
    expect(s.statusCode, 200, reason: '${s.data}');
    expect(s.data['transferMinKeySecurity'], 'HARDWARE_CLAIMED');
    await member('HW-1', '0922000001');
    await member('HW-2', '0922000002');
    await member('HW-3', '0922000003');
    await member('HW-4', '0922000004');
  });

  test('a hardware-level key registers with its level, DER signatures are accepted for registration and sign-in, and the SACCO reports the level back', () async {
    final p = Phone(hardware: true, level: 'STRONGBOX');
    await p.enrol('HW-1', '0922000001');
    expect(await p.signer.activeKind(), 'native');
    final devices = await p.auth.devices();
    expect(devices.single.keySecurityLevel, 'STRONGBOX');
    expect(devices.single.keySecuritySource, 'CLIENT_ASSERTED');
    expect(devices.single.isHardwareProtected, isTrue);
    expect(sql("select key_security_level || '/' || key_security_source from mobile_devices where device_hash is not null and enrollment_id=(select id from mobile_enrollments where member_id='${ids['HW-1']}')"), 'STRONGBOX/CLIENT_ASSERTED');
    final opts = (await p.call('GET', '/api/v1/mobile/transfers/options')).data as Map;
    expect(opts['keySecurityLevel'], 'STRONGBOX');
    expect(opts['keyAllowed'], isTrue);
    expect(p.store.data.keys.where((k) => k.startsWith('device.key')), isEmpty, reason: 'no software private key exists on a hardware-key phone');
  });

  test('a software key reads but never moves money: the SACCO refuses with KEY_NOT_HARDWARE_PROTECTED and nothing is posted', () async {
    final p = Phone(hardware: false);
    await p.enrol('HW-2', '0922000002');
    expect((await p.auth.devices()).single.keySecurityLevel, 'SOFTWARE');
    expect((await p.call('GET', '/api/v1/mobile/dashboard')).statusCode, 200, reason: 'read-only banking works');
    final opts = (await p.call('GET', '/api/v1/mobile/transfers/options')).data as Map;
    expect(opts['keyAllowed'], isFalse);
    final journals = sql('select count(*) from journal_entries');
    await p.stepUp();
    final q = await p.quote('sw-1', ids['HW-2-A']!, ids['HW-2-B']!, '10.00');
    expect(q.statusCode, 403);
    expect(q.data.toString(), contains('KEY_NOT_HARDWARE_PROTECTED'));
    expect(sql('select count(*) from journal_entries'), journals);
    expect(sql("select count(*) from mobile_transaction_intents where member_id='${ids['HW-2']}'"), '0');
  });

  test('a signed transfer from a hardware key posts, and its evidence ties member, device key, exact details, signature, credential check, transfer and journals together', () async {
    final p = Phone(hardware: true, level: 'TEE');
    await p.enrol('HW-3', '0922000003');
    await p.stepUp();
    final q = (await p.quote('hw-1', ids['HW-3-A']!, ids['HW-3-B']!, '125.50')).data as Map;
    final done = await p.confirm(q);
    expect(done.statusCode, 200, reason: '${done.data}');
    expect(done.data['status'], 'POSTED');
    final intent = q['intentId'] as String;
    final rows = (await staffJson('/api/v1/mobile-admin/evidence?intentId=$intent') as Map)['items'] as List;
    expect(rows.map((r) => (r as Map)['entryType'] == 'OUTCOME' ? r['outcome'] : r['entryType']).toList(), ['AUTH_ACCEPTED', 'SUBMITTED', 'POSTED']);
    final auth = rows.first as Map;
    final dev = (await p.auth.devices()).single;
    expect(auth['memberId'], ids['HW-3']);
    expect(auth['keyFingerprint'].toString().substring(0, 16), dev.keyFingerprint);
    expect(auth['keySecurityLevel'], 'TEE');
    expect(auth['signedMessage'], q['message']);
    expect(auth['signatureVerified'], isTrue);
    expect(auth['credentialCheck'], 'PASSED');
    expect(jsonDecode(auth['canonicalDetails'] as String)['amount'], '125.50');
    final out = rows.last as Map;
    expect(out['transferId'], sql("select id from savings_transfers where idempotency_key='MOB:$intent'"));
    expect(out['outJournalId'], isNotNull);
    expect(out['inJournalId'], isNotNull);
    expect(rows.toString().contains(good), isFalse, reason: 'the credential is never in evidence');
    final v = await staffJson('/api/v1/mobile-admin/evidence/verify') as Map;
    expect(v['ok'], isTrue, reason: '$v');
    // the database refuses to rewrite evidence or an intent
    expect(sqlRefused("update mobile_evidence set note='x' where intent_id='$intent'"), contains('append-only'));
    expect(sqlRefused("delete from mobile_evidence where intent_id='$intent'"), contains('append-only'));
    expect(sqlRefused("update mobile_transaction_intents set amount=1 where id='$intent'"), contains('immutable'));
    expect(sqlRefused("update mobile_transaction_intents set status='QUOTED' where id='$intent'"), contains('cannot move'));
  });

  test('replay and misuse: a signature of one intent is useless for another, a wrong credential is refused and recorded, nothing is posted', () async {
    final p = Phone(hardware: true);
    await p.enrol('HW-4', '0922000004');
    await p.stepUp();
    final q1 = (await p.quote('rp-1', ids['HW-4-A']!, ids['HW-4-B']!, '20.00')).data as Map;
    final q2 = (await p.quote('rp-2', ids['HW-4-A']!, ids['HW-4-B']!, '20.00')).data as Map;
    final journals = sql('select count(*) from journal_entries');
    expect((await p.confirm(q1, signText: q2['message'] as String)).statusCode, 401, reason: 'the other intent\'s signature');
    expect((await p.confirm(q1, credential: 'Wrong-0000')).statusCode, 401);
    expect(sql('select count(*) from journal_entries'), journals);
    final refused = ((await staffJson('/api/v1/mobile-admin/evidence?intentId=${q1['intentId']}') as Map)['items'] as List).map((r) => (r as Map)['refusalReason']).toList();
    expect(refused, ['SIGNATURE', 'CREDENTIAL']);
    expect((await p.confirm(q1)).data['status'], 'POSTED');
    final again = await p.confirm(q1);
    expect(again.statusCode, 409, reason: 'the used authorisation cannot be replayed: ${again.data}');
    final replay = ((await staffJson('/api/v1/mobile-admin/evidence?intentId=${q1['intentId']}') as Map)['items'] as List).last as Map;
    expect(replay['refusalReason'], 'REPLAY');
    expect(sql("select count(*) from savings_transfers where idempotency_key like 'MOB:%' and created_by is not null and source_account_id='${ids['HW-4-A']}'"), '1');
    // not enough money: refused by the engine after a valid authorisation, with no posting and the outcome recorded
    await p.stepUp();
    final big = (await p.quote('rp-3', ids['HW-4-A']!, ids['HW-4-B']!, '900.00')).data as Map;
    expect((await p.call('POST', '/api/v1/mobile/transfers/quote', {'clientRequestId': 'rp-4', 'sourceAccountId': ids['HW-4-A'], 'destinationAccountId': ids['HW-4-B'], 'amount': '99999.00'})).statusCode, 400);
    expect((await admin.post('/api/v1/savings/accounts/${ids['HW-4-A']}/withdrawals', data: {'amount': '800.00', 'cashGlId': ids['cash'], 'idempotencyKey': 'hw-wd-4'})).statusCode, 200);
    final j = sql('select count(*) from journal_entries');
    final failed = await p.confirm(big);
    expect(failed.data['status'], 'FAILED');
    expect(sql('select count(*) from journal_entries'), j, reason: 'a refused transfer posts nothing');
    expect(((await staffJson('/api/v1/mobile-admin/evidence?intentId=${big['intentId']}') as Map)['items'] as List).last['outcome'], 'FAILED');
  });

  test('a software-key phone moves to a hardware key through the new-device flow; the old key is removed and the hardware key can then authorise a transfer', () async {
    await member('HW-5', '0922000005');
    final p = Phone(hardware: false);
    await p.enrol('HW-5', '0922000005');
    expect((await p.auth.devices()).single.keySecurityLevel, 'SOFTWARE');
    final softwareFp = sql("select key_fingerprint from mobile_devices where enrollment_id=(select id from mobile_enrollments where member_id='${ids['HW-5']}') and status='ACTIVE'");
    // the same phone (same storage) now offers a hardware key
    p.native.availableOnPhone = true;
    final up = HardwareUpgrade(auth: p.auth, signer: p.signer);
    expect(await up.needed(), isTrue);
    final ch = await up.start('HW-5', good);
    final flow = await up.verify(ch.challengeId, sql("select code from otp_outbox where challenge_id='${ch.challengeId}'"));
    await up.complete(flow, 'HW-5', good);
    expect(await up.signer.activeKind(), 'native');
    expect(p.store.data.keys.where((k) => k.startsWith('device.key')), isEmpty, reason: 'the software private key was deleted');
    final devices = await p.auth.devices();
    expect(devices.single.keySecurityLevel, 'TEE', reason: 'the software device was retired on the server');
    expect(sql("select count(*) from mobile_devices where enrollment_id=(select id from mobile_enrollments where member_id='${ids['HW-5']}') and key_fingerprint='$softwareFp' and status='ACTIVE'"), '0');
    // the hardware key now authorises a transfer
    await p.stepUp();
    final q = (await p.quote('mg-1', ids['HW-5-A']!, ids['HW-5-B']!, '15.00')).data as Map;
    final done = await p.confirm(q);
    expect(done.statusCode, 200, reason: '${done.data}');
    expect(done.data['status'], 'POSTED');
  });

  test('a device reported lost can never register its key again, and its sessions end at once', () async {
    await member('HW-6', '0922000006');
    final p = Phone(hardware: true);
    await p.enrol('HW-6', '0922000006');
    final id = await p.signer.identity();
    final thief = SimulatedHardwareKeys(MemorySecureStore()..data.addAll(p.native.keyStore.data)); // whoever holds the phone still has the key
    final dev = (await p.auth.devices()).single;
    await p.auth.reportLost(dev);
    await expectLater(p.auth.me(), throwsA(isA<ApiException>()));
    // a new phone of the same member tries to register the lost phone's public key
    final other = Phone(hardware: false);
    final ch = await other.auth.startNewDevice('HW-6', good);
    final flow = await other.auth.verifyCode(OtpFlow.newDevice, ch.challengeId, sql("select code from otp_outbox where challenge_id='${ch.challengeId}'"));
    // sign the registration proof with the lost key (the thief has the phone) and register it under another device id
    final proof = await thief.sign(SignedMessages.register('device-after-lost-1', flow.registrationNonce));
    final r = await Dio(BaseOptions(baseUrl: apiUrl.toString(), validateStatus: (s) => true)).post('/api/v1/mobile/public/devices/complete', data: {
      'flowToken': flow.flowToken,
      'device': {'deviceId': 'device-after-lost-1', 'name': 'Stolen', 'platform': 'ANDROID', 'keyAlgorithm': 'ES256', 'publicKey': id.publicKeyBase64, 'proof': proof, 'keySecurityLevel': 'TEE'},
    });
    expect(r.statusCode, 409, reason: '${r.data}');
  });

  test('under the default rule a reported hardware level is not enough: the real server verifies attestation, and a simulated key has none, so money cannot move', () async {
    await member('HW-7', '0922000007');
    final set = await admin.put('/api/v1/mobile-admin/banking-settings', data: {'transferMinKeySecurity': 'HARDWARE'});
    expect(set.statusCode, 200, reason: '${set.data}');
    expect(set.data['effectiveMinKeySecurity'], 'HARDWARE');
    try {
      final p = Phone(hardware: true, level: 'STRONGBOX');
      await p.enrol('HW-7', '0922000007');
      final dev = (await p.auth.devices()).single;
      expect(dev.keySecurityLevel, 'STRONGBOX', reason: 'the claim is recorded as a claim');
      expect(dev.attestationStatus, 'NONE');
      expect(dev.isServerVerified, isFalse);
      final opts = (await p.call('GET', '/api/v1/mobile/transfers/options')).data as Map;
      expect(opts['keyAllowed'], isFalse);
      expect(opts['keyBlockCode'], 'KEY_NOT_ATTESTED');
      final journals = sql('select count(*) from journal_entries');
      await p.stepUp();
      final q = await p.quote('att-1', ids['HW-7-A']!, ids['HW-7-B']!, '10.00');
      expect(q.statusCode, 403);
      expect(q.data.toString(), contains('KEY_NOT_ATTESTED'));
      expect(sql('select count(*) from journal_entries'), journals);
      expect((await p.call('GET', '/api/v1/mobile/dashboard')).statusCode, 200, reason: 'read-only banking continues');
      expect(sql("select attestation_status || '/' || coalesce(verified_security_level, 'none') from mobile_devices where enrollment_id=(select id from mobile_enrollments where member_id='${ids['HW-7']}')"), 'NONE/none');
    } finally {
      await admin.put('/api/v1/mobile-admin/banking-settings', data: {'transferMinKeySecurity': 'HARDWARE_CLAIMED'});
    }
  });
}

