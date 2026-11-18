import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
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

import '../support/fake_native.dart';
import '../support/fake_sacco.dart';
import '../support/p256_verify.dart';

/// These tests use a SIMULATED platform key store (FakeNativePlatform). They prove how the app uses the
/// native channel: that only the public key and DER signatures cross it, how the protection level is
/// reported and enforced in the app's choices, and how a software-key phone moves to a hardware key. They do
/// not show that any real Keystore or Secure Enclave behaves that way: that needs a device run.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('native signer', () {
    test('the identity carries the platform key, its protection level and a device id; nothing private is stored by the app', () async {
      final p = FakeNativePlatform(level: 'STRONGBOX')..install();
      final store = MemorySecureStore();
      final id = await NativeDeviceKeyStore(store, platformPrefix: 'android').identity();
      expect(id.securityLevel, 'STRONGBOX');
      expect(id.isHardwareProtected, isTrue);
      expect(base64.decode(id.publicKeyBase64).length, 91);
      expect(RegExp(r'^android-[0-9a-f]{16}$').hasMatch(id.deviceId), isTrue);
      expect(store.data.keys.toSet(), {'device.native.id'}, reason: 'no key material of any kind in the app\'s storage');
      expect(p.has('org.saccofms.device.key.v1'), isTrue);
      final again = await NativeDeviceKeyStore(store, platformPrefix: 'android').identity();
      expect(again.publicKeyBase64, id.publicKeyBase64);
      expect(again.deviceId, id.deviceId);
      expect(p.generateCalls, 1, reason: 'the key is created once');
    });

    test('signatures are DER, verify against the registered key and bind the exact text', () async {
      FakeNativePlatform().install();
      final k = NativeDeviceKeyStore(MemorySecureStore());
      final id = await k.identity();
      final msg = SignedMessages.login('ABC', 'M-1', id.deviceId, 'nonce-1');
      final sig = base64.decode(await k.sign(msg));
      expect(sig[0], 0x30, reason: 'ASN.1 SEQUENCE');
      expect(sig.length, inInclusiveRange(60, 80), reason: 'the size the API accepts');
      expect(p256Verify(id.publicKeyBase64, msg, base64.encode(sig)), isTrue);
      expect(p256Verify(id.publicKeyBase64, '${msg}x', base64.encode(sig)), isFalse);
      expect(p256Verify(id.publicKeyBase64, SignedMessages.stepUp('s', id.deviceId, 'nonce-1'), base64.encode(sig)), isFalse, reason: 'a signature for one purpose is not valid for another');
      expect(p256Verify(id.publicKeyBase64, msg, base64.encode([...sig.sublist(0, sig.length - 1), sig.last ^ 1])), isFalse, reason: 'a damaged signature fails');
    });

    test('each protection level the platform reports is passed through; an unavailable platform is reported as such', () async {
      for (final level in ['TEE', 'STRONGBOX', 'SECURE_ENCLAVE', 'SOFTWARE']) {
        final p = FakeNativePlatform(level: level)..install();
        final id = await NativeDeviceKeyStore(MemorySecureStore()).identity();
        expect(id.securityLevel, level);
        expect(id.isHardwareProtected, level != 'SOFTWARE');
        expect(p.calls, contains('generate'));
      }
      FakeNativePlatform(available: false, level: 'SOFTWARE').install();
      final st = await NativeDeviceKeyStore(MemorySecureStore()).status();
      expect(st.available, isFalse);
      expect(st.hardware, isFalse);
      await expectLater(NativeDeviceKeyStore(MemorySecureStore()).identity(), throwsA(isA<PlatformException>()));
      const channel = MethodChannel('nothing.here');
      expect((await NativeDeviceKeyStore(MemorySecureStore(), channel: channel).status()).available, isFalse, reason: 'no plugin at all means unavailable, not a crash');
    });

    test('wipe removes the platform key and the id', () async {
      final p = FakeNativePlatform()..install();
      final store = MemorySecureStore();
      final k = NativeDeviceKeyStore(store);
      await k.identity();
      expect(await k.hasIdentity(), isTrue);
      await k.wipe();
      expect(p.has('org.saccofms.device.key.v1'), isFalse);
      expect(store.data, isEmpty);
      expect(await k.hasIdentity(), isFalse);
    });
  });

  group('which key an installation uses', () {
    ActiveDeviceSigner signer(MemorySecureStore s) => ActiveDeviceSigner(s, software: DeviceKeyStore(s, platformPrefix: 'android'), native: NativeDeviceKeyStore(s, platformPrefix: 'android'));

    test('a fresh phone with secure hardware uses the hardware key', () async {
      FakeNativePlatform(level: 'TEE').install();
      final s = MemorySecureStore();
      final id = await signer(s).identity();
      expect(id.securityLevel, 'TEE');
      expect(s.data['device.active'], 'native');
      expect(s.data.containsKey('device.key.d'), isFalse, reason: 'no software private key was ever made');
    });

    test('a phone without secure hardware (or where the platform reports software) uses a software key and says so; it is never presented as hardware', () async {
      for (final p in [FakeNativePlatform(available: false, level: 'SOFTWARE'), FakeNativePlatform(level: 'SOFTWARE')]) {
        p.install();
        final s = MemorySecureStore();
        final id = await signer(s).identity();
        expect(id.securityLevel, 'SOFTWARE');
        expect(id.isHardwareProtected, isFalse);
        expect(s.data['device.active'], 'software');
      }
    });

    test('an installation that already has a software key keeps it and it is reported as SOFTWARE, never silently as hardware', () async {
      final s = MemorySecureStore();
      final legacy = await DeviceKeyStore(s, platformPrefix: 'android').identity();
      FakeNativePlatform(level: 'TEE').install();
      final id = await signer(s).identity();
      expect(id.publicKeyBase64, legacy.publicKeyBase64, reason: 'the registered key is still the one in use');
      expect(id.securityLevel, 'SOFTWARE');
      expect(s.data['device.active'], 'software');
      expect(await signer(s).canUpgrade(), isTrue, reason: 'a hardware key could replace it');
    });

    test('the choice is stable across restarts', () async {
      final platform = FakeNativePlatform(level: 'TEE')..install();
      final s = MemorySecureStore();
      final a = await signer(s).identity();
      platform.available = false; // a later change in what the platform reports must not silently swap the key in use
      expect((await signer(s).identity()).deviceId, a.deviceId);
    });
  });

  group('moving a software-key phone to a hardware key', () {
    late FakeSacco server;
    late FakeNativePlatform platform;
    late MemorySecureStore store;
    late ActiveDeviceSigner signer;
    late AuthRepository repo;
    late FakeAdapter adapter;

    Future<void> setUpPhone({bool nativeAvailable = true}) async {
      server = FakeSacco();
      store = MemorySecureStore();
      platform = FakeNativePlatform(available: false, level: 'SOFTWARE')..install();
      signer = ActiveDeviceSigner(store, software: DeviceKeyStore(store, platformPrefix: 'android'), native: NativeDeviceKeyStore(store, platformPrefix: 'android'));
      adapter = FakeAdapter(server.handle);
      final sessions = SessionStore(store);
      repo = AuthRepository(api: ApiClient(baseUrl: Uri.parse('https://api.example.org'), sessions: sessions, dio: Dio()..httpClientAdapter = adapter), keys: signer, sessions: sessions, tenantCode: 'TestSacco', platform: 'ANDROID');
      // enrolled with a software key (as before hardware keys existed)
      await repo.startEnrol('M-0001', '0911223344');
      expect((await repo.completeEnrol(await repo.verifyCode(OtpFlow.enrol, 'c1', '123456'), 'Sunrise-4829')).isActive, isTrue);
      await repo.login('M-0001', 'Sunrise-4829');
      platform.available = nativeAvailable;
      platform.level = 'TEE';
    }

    test('the software registration reports SOFTWARE and the hardware registration reports its level; the software key is then gone', () async {
      await setUpPhone();
      expect(server.registeredLevel, 'SOFTWARE');
      final softwareKey = server.registeredKey;
      final up = HardwareUpgrade(auth: repo, signer: signer);
      expect(await up.needed(), isTrue);
      final ch = await up.start('M-0001', 'Sunrise-4829');
      final flow = await up.verify(ch.challengeId, '123456');
      await up.complete(flow, 'M-0001', 'Sunrise-4829');
      expect(server.registeredLevel, 'TEE');
      expect(server.registeredKey, isNot(softwareKey));
      expect(server.registeredKey, (await signer.identity()).publicKeyBase64, reason: 'the SACCO holds the hardware key');
      expect(await signer.activeKind(), 'native');
      expect(store.data.containsKey('device.key.d'), isFalse, reason: 'the software private key was deleted');
      expect(store.data.containsKey('session.refresh'), isTrue, reason: 'signed in again with the hardware key');
      expect(server.log.where((l) => l.startsWith('DELETE /api/v1/mobile/devices/')).length, 1, reason: 'the old software device was removed');
      expect(await up.needed(), isFalse);
      final sent = adapter.requests.where((r) => r.path == Endpoints.deviceComplete).single.data as Map;
      expect((sent['device'] as Map)['keySecurityLevel'], 'TEE');
      expect(platform.signCalls, greaterThanOrEqualTo(2), reason: 'registration proof and sign-in were signed by the platform key');
      // normal sign-in now uses the hardware key
      await repo.logout();
      expect((await repo.login('M-0001', 'Sunrise-4829')).accessToken, isNotEmpty);
    });

    test('a phone that cannot create a hardware key cannot upgrade and nothing changes', () async {
      await setUpPhone(nativeAvailable: false);
      final up = HardwareUpgrade(auth: repo, signer: signer);
      expect(await up.needed(), isFalse);
      await expectLater(up.start('M-0001', 'Sunrise-4829'), throwsA(isA<UpgradeUnavailable>()));
      expect(await signer.activeKind(), 'software');
      expect(store.data.containsKey('device.key.d'), isTrue);
      expect(server.registeredLevel, 'SOFTWARE');
    });

    test('a platform that only offers a software-level key is refused as an upgrade and its key is discarded', () async {
      await setUpPhone();
      platform.level = 'SOFTWARE';
      final up = HardwareUpgrade(auth: repo, signer: signer);
      await expectLater(up.start('M-0001', 'Sunrise-4829'), throwsA(isA<UpgradeUnavailable>()));
      expect(platform.has('org.saccofms.device.key.v1'), isFalse);
    });

    test('a wrong one-time code leaves the software key and the session untouched, and the member can try again', () async {
      await setUpPhone();
      final up = HardwareUpgrade(auth: repo, signer: signer);
      final ch = await up.start('M-0001', 'Sunrise-4829');
      await expectLater(up.verify(ch.challengeId, '000000'), throwsA(isA<ValidationFailure>()));
      expect(await signer.activeKind(), 'software');
      expect(store.data.containsKey('device.key.d'), isTrue);
      expect((await repo.me()).memberNumber, 'M-0001');
      final flow = await up.verify(ch.challengeId, '123456');
      await up.complete(flow, 'M-0001', 'Sunrise-4829');
      expect(await signer.activeKind(), 'native');
    });

    test('a wrong credential after the hardware key was registered does not delete the software key before the SACCO has the new one', () async {
      await setUpPhone();
      final up = HardwareUpgrade(auth: repo, signer: signer);
      final flow = await up.verify((await up.start('M-0001', 'Sunrise-4829')).challengeId, '123456');
      await expectLater(up.complete(flow, 'M-0001', 'Wrong-0000'), throwsA(isA<UnauthenticatedFailure>()));
      expect(server.registeredLevel, 'TEE', reason: 'the SACCO already holds the hardware key');
      expect(await signer.activeKind(), 'native', reason: 'the app now signs with it, so the member signs in again with the right credential');
      expect((await repo.login('M-0001', 'Sunrise-4829')).accessToken, isNotEmpty);
    });
  });
}
