import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sacco_fms_mobile/core/network/api_client.dart';
import 'package:sacco_fms_mobile/core/network/api_exception.dart';
import 'package:sacco_fms_mobile/core/security/device_key_store.dart';
import 'package:sacco_fms_mobile/core/security/secure_store.dart';
import 'package:sacco_fms_mobile/core/security/session_store.dart';
import 'package:sacco_fms_mobile/features/auth/data/auth_models.dart';
import 'package:sacco_fms_mobile/features/auth/data/auth_repository.dart';

import '../support/fake_sacco.dart';

class Rig {
  Rig({FakeSacco? server, this.expired}) : server = server ?? FakeSacco() {
    adapter = FakeAdapter(this.server.handle);
    sessions = SessionStore(store);
    keys = DeviceKeyStore(store, platformPrefix: 'android');
    api = ApiClient(baseUrl: Uri.parse('https://api.example.org'), sessions: sessions, dio: Dio()..httpClientAdapter = adapter, onSessionExpired: expired);
    repo = AuthRepository(api: api, keys: keys, sessions: sessions, tenantCode: 'TestSacco', platform: 'ANDROID');
  }
  final FakeSacco server;
  final void Function()? expired;
  final MemorySecureStore store = MemorySecureStore();
  late final FakeAdapter adapter;
  late final SessionStore sessions;
  late final DeviceKeyStore keys;
  late final ApiClient api;
  late final AuthRepository repo;

  /// Enrols with a verified code, as the member would.
  Future<void> enrol() async {
    await repo.startEnrol('M-0001', '0911223344');
    final t = await repo.verifyCode(OtpFlow.enrol, 'c1', '123456');
    final r = await repo.completeEnrol(t, 'Sunrise-4829');
    expect(r.isActive, isTrue);
  }
}

void main() {
  test('enrolment registers this phone\'s public key with a proof that verifies, and never stores the credential', () async {
    final rig = Rig();
    await rig.enrol();
    final id = await rig.keys.identity();
    expect(rig.server.registeredKey, id.publicKeyBase64, reason: 'the registered key is this device\'s key');
    expect(rig.server.deviceId, id.deviceId);
    final sent = rig.adapter.requests.firstWhere((r) => r.path == Endpoints.enrollComplete).data as Map;
    expect((sent['device'] as Map)['keyAlgorithm'], 'ES256');
    expect((sent['device'] as Map)['platform'], 'ANDROID');
    expect(rig.store.data.values.any((v) => v.contains('Sunrise-4829')), isFalse, reason: 'the credential is never stored');
  });

  test('a wrong one-time code is a validation failure and nothing is registered', () async {
    final rig = Rig();
    await rig.repo.startEnrol('M-0001', '0911223344');
    await expectLater(rig.repo.verifyCode(OtpFlow.enrol, 'c1', '000000'), throwsA(isA<ValidationFailure>()));
    expect(rig.server.registeredKey, isNull);
  });

  test('sign-in signs the server challenge with the device key and the credential; the session is stored securely', () async {
    final rig = Rig();
    await rig.enrol();
    final t = await rig.repo.login('M-0001', 'Sunrise-4829');
    expect(t.accessToken, startsWith('access-'));
    expect(rig.sessions.accessToken, t.accessToken);
    expect(await rig.sessions.refreshToken(), t.refreshToken);
    expect(rig.store.data.values, contains(t.refreshToken));
    expect(rig.store.data.values, isNot(contains(t.accessToken)), reason: 'the access token is memory only');
    final login = rig.adapter.requests.firstWhere((r) => r.path == Endpoints.login).data as Map;
    expect(login['tenantCode'], 'TestSacco');
    expect(login.containsKey('signature'), isTrue);
    expect(rig.server.usedNonces, hasLength(1));
  });

  test('sign-in refusals: wrong credential and an unknown device are plain 401s and nothing is stored', () async {
    final rig = Rig();
    await rig.enrol();
    await expectLater(rig.repo.login('M-0001', 'Wrong-0000'), throwsA(isA<UnauthenticatedFailure>()));
    expect(await rig.sessions.refreshToken(), isNull);
    expect(rig.sessions.accessToken, isNull);
    expect(rig.server.failedLogins, 1);
    // a phone whose key the SACCO does not know cannot sign in even with the right credential
    final stranger = Rig(server: rig.server);
    await stranger.keys.identity();
    await expectLater(stranger.repo.login('M-0001', 'Sunrise-4829'), throwsA(isA<UnauthenticatedFailure>()));
  });

  test('a signature is bound to the challenge: replaying a login request is refused', () async {
    final rig = Rig();
    await rig.enrol();
    await rig.repo.login('M-0001', 'Sunrise-4829');
    final sent = rig.adapter.requests.firstWhere((r) => r.path == Endpoints.login).data as Map<String, dynamic>;
    await expectLater(rig.api.post(Endpoints.login, sent), throwsA(isA<UnauthenticatedFailure>()), reason: 'the nonce was used once');
  });

  test('restore resumes by rotating the refresh token; a replayed old token ends the session', () async {
    final rig = Rig();
    await rig.enrol();
    final first = await rig.repo.login('M-0001', 'Sunrise-4829');
    expect(await rig.repo.restore(), RestoreOutcome.signedIn);
    final second = await rig.sessions.refreshToken();
    expect(second, isNot(first.refreshToken));
    // replaying the first token (as a thief or a racing second copy would) is refused and kills the session
    await expectLater(rig.api.post(Endpoints.refresh, {'refreshToken': first.refreshToken}), throwsA(isA<UnauthenticatedFailure>()));
    expect(rig.server.sessionEnded, isTrue);
    expect(await rig.repo.restore(), RestoreOutcome.expired, reason: 'the legitimate client must sign in again');
    expect(await rig.sessions.refreshToken(), isNull);
  });

  test('restore without a stored session reports none and does not call the server', () async {
    final rig = Rig();
    expect(await rig.repo.restore(), RestoreOutcome.noSession);
    expect(rig.adapter.requests, isEmpty);
  });

  test('an access token the server no longer honours is refreshed transparently', () async {
    final rig = Rig();
    await rig.enrol();
    await rig.repo.login('M-0001', 'Sunrise-4829');
    rig.server.accessToken = 'rotated-elsewhere';
    final me = await rig.repo.me();
    expect(me.memberNumber, 'M-0001');
    expect(rig.server.refreshCalls, 1, reason: "one refresh, then the retry succeeded");
  });

  test('logout ends the server session and clears the local one, even when offline', () async {
    final rig = Rig();
    await rig.enrol();
    await rig.repo.login('M-0001', 'Sunrise-4829');
    await rig.repo.logout();
    expect(rig.server.sessionEnded, isTrue);
    expect(await rig.sessions.refreshToken(), isNull);
    await rig.repo.login('M-0001', 'Sunrise-4829');
    rig.server.offline = true;
    await rig.repo.logout();
    expect(await rig.sessions.refreshToken(), isNull, reason: 'cleared locally even though the server was unreachable');
    expect(rig.sessions.accessToken, isNull);
    expect(await rig.keys.hasIdentity(), isTrue, reason: 'the device stays registered after a normal sign-out');
  });

  test('logout everywhere clears this phone', () async {
    final rig = Rig();
    await rig.enrol();
    await rig.repo.login('M-0001', 'Sunrise-4829');
    expect(await rig.repo.logoutEverywhere(), 1);
    expect(await rig.sessions.refreshToken(), isNull);
  });

  test('reporting THIS phone lost or removing it wipes its key, id and the remembered member; another phone leaves them', () async {
    final rig = Rig();
    await rig.enrol();
    await rig.repo.login('M-0001', 'Sunrise-4829');
    final list = await rig.repo.devices();
    expect(list.firstWhere((d) => d.current).id, 'dev-this');
    final r = await rig.repo.reportLost(list.firstWhere((d) => !d.current));
    expect(r.credentialChangeRecommended, isTrue);
    expect(await rig.keys.hasIdentity(), isTrue);
    expect(await rig.sessions.memberNumber(), 'M-0001');
    await rig.repo.reportLost(list.firstWhere((d) => d.current));
    expect(rig.store.data, isEmpty, reason: 'key, device id, refresh token and member number are all gone');
    expect(await rig.repo.canSignIn(), isFalse);
    // the same applies to removing it
    final rig2 = Rig();
    await rig2.enrol();
    await rig2.repo.login('M-0001', 'Sunrise-4829');
    await rig2.repo.removeDevice((await rig2.repo.devices()).firstWhere((d) => d.current));
    expect(rig2.store.data, isEmpty);
  });

  test('a revoked device cannot use its old session: the next call is a session-expired failure and the app is told', () async {
    var told = 0;
    final rig = Rig(expired: () => told++);
    await rig.enrol();
    await rig.repo.login('M-0001', 'Sunrise-4829');
    rig.server.deviceRevoked = true;
    rig.server.sessionEnded = true;
    await expectLater(rig.repo.me(), throwsA(isA<SessionExpiredFailure>()));
    expect(told, 1);
  });

  test('credential change reports a wrong current credential as a 401 failure', () async {
    final rig = Rig();
    await rig.enrol();
    await rig.repo.login('M-0001', 'Sunrise-4829');
    expect((await rig.repo.changeCredential('Sunrise-4829', 'Moonrise-7731')).status, 'ACTIVE');
    await expectLater(rig.repo.changeCredential('wrong-current', 'Moonrise-7731'), throwsA(isA<UnauthenticatedFailure>()));
  });

  test('recovery and new-device flows register this phone\'s key with a valid proof', () async {
    final rig = Rig();
    await rig.repo.startRecovery('M-0001', '0911223344');
    final t = await rig.repo.verifyCode(OtpFlow.recovery, 'c2', '123456');
    expect((await rig.repo.completeRecovery(t, 'NewCredential-9910')).isActive, isTrue);
    expect(rig.server.registeredKey, (await rig.keys.identity()).publicKeyBase64);
    final rig2 = Rig();
    await rig2.repo.startNewDevice('M-0001', 'Sunrise-4829');
    final t2 = await rig2.repo.verifyCode(OtpFlow.newDevice, 'c2', '123456');
    expect((await rig2.repo.completeNewDevice(t2)).isActive, isTrue);
    expect(rig2.server.registeredKey, (await rig2.keys.identity()).publicKeyBase64);
  });

  test('secrets never print: models redact toString', () {
    expect(const TokenPair(accessToken: 'a', refreshToken: 'r', expiresInSeconds: 1, memberNumber: 'm').toString(), 'TokenPair[redacted]');
    expect(const FlowToken(flowToken: 'f', registrationNonce: 'n', expiresInSeconds: 1).toString(), 'FlowToken[redacted]');
    expect(const SignInChallenge(challengeId: 'c', nonce: 'n').toString(), 'SignInChallenge[redacted]');
    expect(const OtpChallenge(challengeId: 'c', expiresInSeconds: 1).toString(), 'OtpChallenge[redacted]');
  });
}
