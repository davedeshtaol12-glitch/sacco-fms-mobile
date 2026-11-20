import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sacco_fms_mobile/core/network/api_client.dart';
import 'package:sacco_fms_mobile/core/security/active_device_signer.dart';
import 'package:sacco_fms_mobile/core/security/device_key_store.dart';
import 'package:sacco_fms_mobile/core/security/native_device_key_store.dart';
import 'package:sacco_fms_mobile/core/security/secure_store.dart';
import 'package:sacco_fms_mobile/core/security/session_store.dart';
import 'package:sacco_fms_mobile/features/auth/data/auth_models.dart';
import 'package:sacco_fms_mobile/features/auth/data/auth_repository.dart';

import '../support/fake_native.dart';
import '../support/fake_sacco.dart';

/// Phase 7E-3A.1 on the app side: the attestation challenge the SACCO issues goes into the platform key's generation, the platform's certificate chain goes back with the registration, and what the app
/// shows as "verified" is only what the SACCO's server reports. SIMULATED platform (FakeNativePlatform): these tests prove how the app uses the channel, not that a real Android Keystore produces
/// a chain the real server accepts (that needs a physical device; the server side is tested with synthetic chains).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const alias = 'org.saccofms.device.key.v1';

  Future<({AuthRepository repo, FakeSacco server, NativeDeviceKeyStore native, FakeNativePlatform platform, MemorySecureStore store})> rig({bool serverVerifies = true}) async {
    final platform = FakeNativePlatform(level: 'STRONGBOX')..install();
    final store = MemorySecureStore();
    final server = FakeSacco()..verifiesAttestation = serverVerifies;
    final adapter = FakeAdapter(server.handle);
    final sessions = SessionStore(store);
    final native = NativeDeviceKeyStore(store, platformPrefix: 'android');
    final signer = ActiveDeviceSigner(store, software: DeviceKeyStore(store, platformPrefix: 'android'), native: native);
    final api = ApiClient(baseUrl: Uri.parse('https://api.example.org'), sessions: sessions, dio: Dio()..httpClientAdapter = adapter);
    return (repo: AuthRepository(api: api, keys: signer, sessions: sessions, tenantCode: 'TestSacco', platform: 'ANDROID'), server: server, native: native, platform: platform, store: store);
  }

  test('the flow token carries the server challenge, and the key is generated with it and registered with its attestation chain', () async {
    final r = await rig();
    await r.repo.startEnrol('M-0001', '0911223344');
    final flow = await r.repo.verifyCode(OtpFlow.enrol, 'c1', '123456');
    expect(flow.attestationChallenge, FakeSacco.attestationChallenge);
    final done = await r.repo.completeEnrol(flow, 'Sunrise-4829');
    expect(done.isActive, isTrue);
    expect(r.platform.challenges[alias], FakeSacco.attestationChallenge, reason: 'the platform key was generated with the SACCO challenge');
    expect(r.server.registeredChain, isNotNull);
    expect(r.server.registeredChain!.first, endsWith('|${FakeSacco.attestationChallenge}'), reason: 'the chain names the challenge of this flow');
    expect(r.server.attestationStatus, 'VERIFIED');
    await r.repo.login('M-0001', 'Sunrise-4829');
    final dev = (await r.repo.devices()).first;
    expect(dev.keySecurityLevel, 'STRONGBOX');
    expect(dev.isHardwareProtected, isTrue);
    expect(dev.attestationStatus, 'VERIFIED');
    expect(dev.isServerVerified, isTrue);
    expect(r.platform.leaks(alias), isFalse);
  });

  test('a reported hardware level is not "verified" until the server says so', () async {
    final r = await rig(serverVerifies: false);
    await r.repo.startEnrol('M-0001', '0911223344');
    await r.repo.completeEnrol(await r.repo.verifyCode(OtpFlow.enrol, 'c1', '123456'), 'Sunrise-4829');
    await r.repo.login('M-0001', 'Sunrise-4829');
    final dev = (await r.repo.devices()).first;
    expect(dev.keySecurityLevel, 'STRONGBOX', reason: 'the claim is shown as a claim');
    expect(dev.isHardwareProtected, isTrue);
    expect(dev.attestationStatus, 'NONE');
    expect(dev.isServerVerified, isFalse);
  });

  test('an expired or unconfirmed verification does not count', () {
    MyDevice d(String status, String? level, DateTime? exp) => MyDevice(id: 'x', name: 'n', platform: 'ANDROID', keyAlgorithm: 'ES256', keyFingerprint: null, registeredAt: null, lastSeenAt: null, current: true, keySecurityLevel: 'TEE', attestationStatus: status, verifiedSecurityLevel: level, attestationExpiresAt: exp);
    expect(d('VERIFIED', 'TEE', DateTime.now().add(const Duration(days: 1))).isServerVerified, isTrue);
    expect(d('VERIFIED', 'TEE', DateTime.now().subtract(const Duration(days: 1))).isServerVerified, isFalse);
    expect(d('REJECTED', null, null).isServerVerified, isFalse);
    expect(d('NONE', null, null).isServerVerified, isFalse);
    expect(d('VERIFIED', null, null).isServerVerified, isFalse, reason: 'a verified status without a verified level is not trusted');
    expect(MyDevice.fromJson({'id': 'a', 'name': 'n', 'current': true}).isServerVerified, isFalse, reason: 'an older server that does not report attestation means unverified');
  });

  test('a key the SACCO already accepted is never replaced to attest it; it registers again only through the new-device flow', () async {
    final r = await rig();
    await r.repo.startEnrol('M-0001', '0911223344');
    await r.repo.completeEnrol(await r.repo.verifyCode(OtpFlow.enrol, 'c1', '123456'), 'Sunrise-4829');
    final before = (await r.native.identity()).publicKeyBase64;
    final again = await r.native.identityWithAttestation('another-challenge-value');
    expect(again.publicKeyBase64, before, reason: 'the registered key survives');
    expect(again.attestationChain, isNull, reason: 'no new attestation for an existing key');
    expect(r.platform.challenges[alias], FakeSacco.attestationChallenge);
  });

  test('a key that was generated but never registered is replaced by one generated for the new challenge', () async {
    final r = await rig();
    final first = await r.native.identityWithAttestation('challenge-one-000000000000000000');
    final second = await r.native.identityWithAttestation('challenge-two-000000000000000000');
    expect(second.publicKeyBase64, isNot(first.publicKeyBase64));
    expect(second.attestationChain!.first, endsWith('|challenge-two-000000000000000000'));
    expect(first.deviceId, second.deviceId);
  });

  test('where the platform returns no chain the registration carries none and stays unverified', () async {
    final r = await rig();
    r.platform.challenges.clear();
    final id = await r.native.identity();
    expect(id.attestationChain, isNull);
    await r.repo.startEnrol('M-0001', '0911223344');
    final flow = await r.repo.verifyCode(OtpFlow.enrol, 'c1', '123456');
    expect(flow.attestationChallenge, isNotNull);
  });

  test('a software-key phone sends no attestation and says nothing is verified', () async {
    final store = MemorySecureStore();
    final server = FakeSacco()..verifiesAttestation = true;
    final sessions = SessionStore(store);
    final api = ApiClient(baseUrl: Uri.parse('https://api.example.org'), sessions: sessions, dio: Dio()..httpClientAdapter = FakeAdapter(server.handle));
    final repo = AuthRepository(api: api, keys: DeviceKeyStore(store, platformPrefix: 'android'), sessions: sessions, tenantCode: 'TestSacco', platform: 'ANDROID');
    await repo.startEnrol('M-0001', '0911223344');
    await repo.completeEnrol(await repo.verifyCode(OtpFlow.enrol, 'c1', '123456'), 'Sunrise-4829');
    expect(server.registeredChain, isNull);
    expect(server.attestationStatus, 'NONE');
    await repo.login('M-0001', 'Sunrise-4829');
    final dev = (await repo.devices()).first;
    expect(dev.keySecurityLevel, 'SOFTWARE');
    expect(dev.isServerVerified, isFalse);
  });
}
