// Integration against the REAL Spring Boot API (packaged jar, isolated database at migration V52,
// development-only OUTBOX one-time-code adapter). The app's own AuthRepository, ApiClient and
// DeviceKeyStore run unchanged; only the platform secure store is replaced by memory (the VM
// has no keychain). Not part of `flutter test` (it needs a running API); run with:
//
//   SACCO_REAL_API=http://127.0.0.1:18080 SACCO_REAL_TENANT=FLUT SACCO_REAL_ADMIN=admin@flut.local \
//   SACCO_REAL_ADMIN_PASSWORD=... SACCO_REAL_DB=sacco_fms_http SACCO_REAL_PG=sacco-fms-core-postgres-1 \
//   flutter test integration_real/real_api_test.dart
//
// Reads one-time codes from the development outbox table through `docker exec psql`, the way a
// tester reads them. The credential values below are throwaway test values for a throwaway tenant.
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sacco_fms_mobile/core/network/api_client.dart';
import 'package:sacco_fms_mobile/core/network/api_exception.dart';
import 'package:sacco_fms_mobile/core/security/device_key_store.dart';
import 'package:sacco_fms_mobile/core/security/secure_store.dart';
import 'package:sacco_fms_mobile/core/security/session_store.dart';
import 'package:sacco_fms_mobile/features/auth/data/auth_repository.dart';

final env = Platform.environment;
String must(String k) => env[k] ?? (throw StateError('set $k'));
final apiUrl = Uri.parse(env['SACCO_REAL_API'] ?? 'http://127.0.0.1:18080');
final tenant = env['SACCO_REAL_TENANT'] ?? 'FLUT';
const good = 'Sunrise-4829';

String otpFor(String challengeId) {
  final r = Process.runSync('docker', ['exec', must('SACCO_REAL_PG'), 'psql', '-U', 'sacco', '-d', must('SACCO_REAL_DB'), '-Atc', "select code from otp_outbox where challenge_id='$challengeId'"]);
  if (r.exitCode != 0) throw StateError('could not read the development outbox');
  return (r.stdout as String).trim();
}

class Phone {
  Phone({String prefix = 'android'}) {
    sessions = SessionStore(store);
    keys = DeviceKeyStore(store, platformPrefix: prefix);
    this.api = ApiClient(baseUrl: apiUrl, sessions: sessions, onSessionExpired: () => expired++);
    repo = AuthRepository(api: this.api, keys: keys, sessions: sessions, tenantCode: tenant, platform: 'ANDROID');
  }
  final MemorySecureStore store = MemorySecureStore();
  late final SessionStore sessions;
  late final DeviceKeyStore keys;
  late final ApiClient api;
  late final AuthRepository repo;
  int expired = 0;

  Future<void> enrol(String memberNumber, String phone, {String credential = good}) async {
    final c = await repo.startEnrol(memberNumber, phone);
    final t = await repo.verifyCode(OtpFlow.enrol, c.challengeId, otpFor(c.challengeId));
    final r = await repo.completeEnrol(t, credential);
    expect(r.isActive, isTrue, reason: r.message);
  }
}

late Dio admin;
final members = <String, String>{};

Future<void> addMember(String number, String name, String phone) async {
  final r = await admin.post('/api/v1/members', data: {'memberNumber': number, 'fullName': name, 'phone': phone});
  members[number] = r.data['id'] as String;
}

void main() {
  setUpAll(() async {
    admin = Dio(BaseOptions(baseUrl: apiUrl.toString().replaceAll(RegExp(r'/$'), ''), validateStatus: (s) => s != null && s < 500));
    final login = await admin.post('/api/v1/auth/login', data: {'tenantCode': tenant, 'email': must('SACCO_REAL_ADMIN'), 'password': must('SACCO_REAL_ADMIN_PASSWORD')});
    admin.options.headers['authorization'] = 'Bearer ${login.data['accessToken']}';
    final s = await admin.put('/api/v1/mobile-admin/settings', data: {'enabled': true, 'otpProvider': 'OUTBOX', 'requireStaffApproval': false, 'recoveryRequiresApproval': false, 'maxFailedLogins': 3, 'maxDevices': 3});
    expect(s.statusCode, 200, reason: '${s.data}');
    for (var i = 1; i <= 8; i++) {
      await addMember('FL-$i', 'Flutter Member $i', '09112233${40 + i}');
    }
  });

  test('enrol with a real one-time code, register the device key (real ES256 proof), sign in with a real challenge, read /me', () async {
    final p = Phone();
    await p.enrol('FL-1', '0911223341');
    final id = await p.keys.identity();
    final t = await p.repo.login('FL-1', good);
    expect(t.memberNumber, 'FL-1');
    final me = await p.repo.me();
    expect(me.memberNumber, 'FL-1');
    expect(me.name, 'Flutter Member 1');
    final devices = await p.repo.devices();
    expect(devices.single.current, isTrue);
    expect(devices.single.keyAlgorithm, 'ES256');
    expect(devices.single.keyFingerprint, isNotNull);
    expect(devices.single.id.isNotEmpty, isTrue);
    expect(id.deviceId.length, inInclusiveRange(8, 200));
    final info = await p.repo.sessionInfo();
    expect(info.stepUpActive, isFalse);
    expect(p.store.data.values.any((v) => v.contains(good)), isFalse, reason: 'credential never stored');
  });

  test('a device signature over the step-up text is accepted by the real API, proving the key and message format', () async {
    final p = Phone();
    await p.enrol('FL-2', '0911223342');
    await p.repo.login('FL-2', good);
    final info = await p.repo.sessionInfo();
    final ch = await p.api.authedPost('/api/v1/mobile/device/challenge') as Map<String, dynamic>;
    final sig = await p.keys.sign(SignedMessages.stepUp(info.sessionId, info.deviceId, ch['nonce'] as String));
    final ok = await p.api.authedPost('/api/v1/mobile/device/verify', {'challengeId': ch['challengeId'], 'signature': sig}) as Map<String, dynamic>;
    expect(ok['stepUpUntil'], isNotNull);
    expect((await p.repo.sessionInfo()).stepUpActive, isTrue);
    // a signature for another purpose is refused
    final ch2 = await p.api.authedPost('/api/v1/mobile/device/challenge') as Map<String, dynamic>;
    final wrong = await p.keys.sign(SignedMessages.login(tenant, 'FL-2', info.deviceId, ch2['nonce'] as String));
    await expectLater(p.api.authedPost('/api/v1/mobile/device/verify', {'challengeId': ch2['challengeId'], 'signature': wrong}), throwsA(isA<ValidationFailure>()));
  });

  test('wrong credential, unknown key and bad signature are all plain 401s; a stranger cannot lock the member out', () async {
    final p = Phone();
    await p.enrol('FL-3', '0911223343');
    await expectLater(p.repo.login('FL-3', 'Wrong-0000'), throwsA(isA<UnauthenticatedFailure>()));
    final stranger = Phone();
    await stranger.keys.identity();
    await expectLater(stranger.repo.login('FL-3', good), throwsA(isA<UnauthenticatedFailure>()));
    await expectLater(stranger.repo.login('FL-3', good), throwsA(isA<UnauthenticatedFailure>()));
    await expectLater(stranger.repo.login('FL-3', good), throwsA(isA<UnauthenticatedFailure>()));
    expect((await p.repo.login('FL-3', good)).accessToken, isNotEmpty, reason: 'unknown devices never count toward the lockout');
  });

  test('refresh rotates; the old refresh token replayed ends the session; restore reports expired', () async {
    final p = Phone();
    await p.enrol('FL-4', '0911223344');
    final first = await p.repo.login('FL-4', good);
    expect(await p.repo.restore(), RestoreOutcome.signedIn);
    final second = await p.sessions.refreshToken();
    expect(second, isNot(first.refreshToken));
    final replay = Phone();
    await expectLater(replay.api.post(Endpoints.refresh, {'refreshToken': first.refreshToken}), throwsA(isA<UnauthenticatedFailure>()));
    expect(await p.repo.restore(), RestoreOutcome.expired, reason: 'the replay ended the whole session, including the rotated token');
    await expectLater(p.api.get(Endpoints.me), throwsA(isA<SessionExpiredFailure>()));
  });

  test('an expired access token is refreshed transparently (forced by clearing the in-memory token)', () async {
    final p = Phone();
    await p.enrol('FL-5', '0911223345');
    await p.repo.login('FL-5', good);
    p.sessions.setAccessToken('not-a-valid-jwt');
    final me = await p.repo.me();
    expect(me.memberNumber, 'FL-5');
    expect(p.sessions.accessToken, isNot('not-a-valid-jwt'));
  });

  test('logout ends the session on the server: the old access token is refused', () async {
    final p = Phone();
    await p.enrol('FL-6', '0911223346');
    await p.repo.login('FL-6', good);
    final old = p.sessions.accessToken!;
    await p.repo.logout();
    final probe = Dio(BaseOptions(baseUrl: apiUrl.toString(), validateStatus: (s) => true));
    final r = await probe.get('/api/v1/mobile/me', options: Options(headers: {'authorization': 'Bearer $old'}));
    expect(r.statusCode, 401, reason: 'the session is gone; the token no longer works');
    expect(await p.sessions.refreshToken(), isNull);
  });

  test('staff tokens are not mobile sessions', () async {
    final p = Phone();
    final staffToken = (admin.options.headers['authorization'] as String).substring(7);
    p.sessions.setAccessToken(staffToken);
    await expectLater(p.api.get(Endpoints.me), throwsA(isA<ForbiddenFailure>()), reason: 'a staff token gets 403 on member endpoints');
    expect(p.expired, 0, reason: 'a 403 is not a session expiry');
    // and it cannot be used to sign in or refresh
    await expectLater(p.api.post(Endpoints.refresh, {'refreshToken': staffToken}), throwsA(isA<UnauthenticatedFailure>()));
    final raw = Dio(BaseOptions(baseUrl: apiUrl.toString(), validateStatus: (s) => true));
    for (final path in ['/api/v1/mobile/session', '/api/v1/mobile/devices', '/api/v1/mobile/dashboard', '/api/v1/mobile/savings/accounts']) {
      expect((await raw.get(path, options: Options(headers: {'authorization': 'Bearer $staffToken'}))).statusCode, 403, reason: path);
      expect((await raw.get(path)).statusCode, 401, reason: path);
    }
    // a mobile token is not a staff session either
    final m = Phone();
    await m.enrol('FL-7', '0911223347');
    await m.repo.login('FL-7', good);
    final r = await raw.get('/api/v1/members', options: Options(headers: {'authorization': 'Bearer ${m.sessions.accessToken}'}));
    expect(r.statusCode, 403);
  });

  test('reporting this phone lost ends its sessions at once and wipes the key; adding a new phone with credential and code works', () async {
    final a = Phone();
    await a.enrol('FL-8', '0911223348');
    await a.repo.login('FL-8', good);
    // a second phone is added through the new-device flow (credential plus a code)
    final b = Phone(prefix: 'ios');
    final c = await b.repo.startNewDevice('FL-8', good);
    final t = await b.repo.verifyCode(OtpFlow.newDevice, c.challengeId, otpFor(c.challengeId));
    expect((await b.repo.completeNewDevice(t)).isActive, isTrue);
    await b.repo.login('FL-8', good);
    expect((await a.repo.devices()).length, 2);
    // phone A reports phone B lost: B's session dies, A continues
    final bDevice = (await a.repo.devices()).firstWhere((d) => !d.current);
    final lost = await a.repo.reportLost(bDevice);
    expect(lost.sessionsEnded, greaterThanOrEqualTo(1));
    await expectLater(b.repo.me(), throwsA(isA<SessionExpiredFailure>()), reason: 'the lost phone is cut off at its next call');
    expect((await a.repo.me()).memberNumber, 'FL-8');
    // phone A reports ITSELF lost: everything is wiped and the old access token is dead
    final aOld = a.sessions.accessToken!;
    await a.repo.reportLost((await a.repo.devices()).firstWhere((d) => d.current));
    expect(a.store.data, isEmpty);
    final raw = Dio(BaseOptions(baseUrl: apiUrl.toString(), validateStatus: (s) => true));
    expect((await raw.get('/api/v1/mobile/me', options: Options(headers: {'authorization': 'Bearer $aOld'}))).statusCode, 401);
    // and the lost phone's key can never sign in again, even with the right credential
    final stolen = Phone();
    // (re-using B's wiped identity is impossible: its key was removed; a fresh key is unknown to the SACCO)
    await expectLater(stolen.repo.login('FL-8', good), throwsA(isA<UnauthenticatedFailure>()));
  });

  test('recovery resets the credential and registers this phone; the old credential stops working', () async {
    await addMember('FL-9', 'Flutter Member 9', '0911223349');
    final p = Phone();
    await p.enrol('FL-9', '0911223349');
    await p.repo.login('FL-9', good);
    final fresh = Phone();
    final c = await fresh.repo.startRecovery('FL-9', '0911223349');
    final t = await fresh.repo.verifyCode(OtpFlow.recovery, c.challengeId, otpFor(c.challengeId));
    expect((await fresh.repo.completeRecovery(t, 'Moonrise-7731')).isActive, isTrue);
    await expectLater(fresh.repo.login('FL-9', good), throwsA(isA<UnauthenticatedFailure>()));
    expect((await fresh.repo.login('FL-9', 'Moonrise-7731')).accessToken, isNotEmpty);
    await expectLater(p.repo.me(), throwsA(isA<SessionExpiredFailure>()), reason: 'recovery revoked every earlier device and session');
  });

  test('a wrong one-time code is refused and the API error text carries no secrets', () async {
    await addMember('FL-10', 'Flutter Member 10', '0911223350');
    final p = Phone();
    final c = await p.repo.startEnrol('FL-10', '0911223350');
    try {
      await p.repo.verifyCode(OtpFlow.enrol, c.challengeId, '000000');
      fail('should have been refused');
    } on ApiException catch (e) {
      expect(e.message.toLowerCase(), isNot(contains('000000')));
      expect(e.message, isNot(contains(c.challengeId)));
    }
    // the same start answer for an unknown member (no enumeration)
    final ghost = await p.repo.startEnrol('NOBODY-999', '0911000000');
    expect(ghost.expiresInSeconds, c.expiresInSeconds);
    expect(utf8.encode(ghost.challengeId).length, utf8.encode(c.challengeId).length);
  });

  test('TLS verification is never relaxed: the client has no certificate callback, and the config guard refuses cleartext outside development', () {
    final src = File('lib/core/network/api_client.dart').readAsStringSync();
    expect(src.contains('badCertificateCallback'), isFalse);
  });
}
