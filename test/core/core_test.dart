import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sacco_fms_mobile/core/config/app_config.dart';
import 'package:sacco_fms_mobile/core/network/api_client.dart';
import 'package:sacco_fms_mobile/core/network/api_exception.dart';
import 'package:sacco_fms_mobile/core/security/device_key_store.dart';
import 'package:sacco_fms_mobile/core/security/secure_store.dart';
import 'package:sacco_fms_mobile/core/security/session_store.dart';

import '../support/fake_sacco.dart';
import '../support/p256_verify.dart';

Map<String, dynamic> cfg({String env = 'production', String url = 'https://api.example-sacco.org', String tenant = 'ABC', Object? branding}) => {
      'environment': env,
      'apiBaseUrl': url,
      'tenantCode': tenant,
      'branding': branding ?? {'name': 'Example SACCO', 'shortName': 'EX', 'primaryColor': '#112233', 'secondaryColor': '#AABBCC'},
    };

void main() {
  group('installation configuration', () {
    test('a production installation needs https and carries the SACCO\'s own branding', () {
      final c = AppConfig.fromJson(cfg(), releaseMode: true);
      expect(c.environment, AppEnvironment.production);
      expect(c.apiBaseUrl.scheme, 'https');
      expect(c.branding.name, 'Example SACCO');
      expect(c.isDevelopment, isFalse);
    });
    test('plain http is refused outside development and for any non-loopback host', () {
      expect(() => AppConfig.fromJson(cfg(url: 'http://api.example-sacco.org'), releaseMode: true), throwsA(isA<ConfigException>()));
      expect(() => AppConfig.fromJson(cfg(env: 'staging', url: 'http://localhost:8080'), releaseMode: false), throwsA(isA<ConfigException>()));
      expect(() => AppConfig.fromJson(cfg(env: 'development', url: 'http://192.168.1.20:8080'), releaseMode: false), throwsA(isA<ConfigException>()));
      expect(() => AppConfig.fromJson(cfg(env: 'development', url: 'http://evil.example'), releaseMode: false), throwsA(isA<ConfigException>()));
      expect(AppConfig.fromJson(cfg(env: 'development', url: 'http://10.0.2.2:8080'), releaseMode: false).isDevelopment, isTrue);
      expect(AppConfig.fromJson(cfg(env: 'development', url: 'http://localhost:8080'), releaseMode: false).apiBaseUrl.host, 'localhost');
    });
    test('a release build refuses a development installation, so the development outbox cannot meet real members', () {
      expect(() => AppConfig.fromJson(cfg(env: 'development', url: 'http://10.0.2.2:8080'), releaseMode: true), throwsA(isA<ConfigException>()));
    });
    test('invalid files are rejected', () {
      for (final bad in [
        cfg(url: 'ftp://x.example'),
        cfg(url: 'https://user:pw@api.example'),
        cfg(url: 'https://api.example/?token=1'),
        cfg(url: 'not a url'),
        cfg(tenant: ''),
        cfg(tenant: 'bad code!'),
        cfg(env: 'qa'),
        cfg(branding: {'name': '', 'shortName': 'X', 'primaryColor': '#112233', 'secondaryColor': '#AABBCC'}),
        cfg(branding: {'name': 'N', 'shortName': 'X', 'primaryColor': 'red', 'secondaryColor': '#AABBCC'}),
      ]) {
        expect(() => AppConfig.fromJson(bad, releaseMode: true), throwsA(anyOf(isA<ConfigException>(), isA<FormatException>())), reason: jsonEncode(bad));
      }
    });
    test('the shipped files are valid: the development file loads in debug and the example is a valid production file', () {
      final dev = jsonDecode(File('assets/config/development.json').readAsStringSync()) as Map<String, dynamic>;
      expect(AppConfig.fromJson(dev, releaseMode: false).isDevelopment, isTrue);
      expect(() => AppConfig.fromJson(dev, releaseMode: true), throwsA(isA<ConfigException>()));
      final ex = jsonDecode(File('assets/config/installation.example.json').readAsStringSync()) as Map<String, dynamic>;
      // the example is a template: it is a valid production file only once the SACCO has replaced the placeholders
      expect(() => AppConfig.fromJson(ex, releaseMode: true), throwsA(isA<ConfigException>()));
      final filled = Map<String, dynamic>.from(ex)..['apiBaseUrl'] = 'https://api.pilot-sacco.org'..['tenantCode'] = 'PILOT1';
      expect(AppConfig.fromJson(filled, releaseMode: true).environment, AppEnvironment.production);
    });
    test('release gates: a release can never run a development installation, the example placeholders, plain http or member transfers', () {
      final base = jsonDecode(File('assets/config/installation.example.json').readAsStringSync()) as Map<String, dynamic>
        ..['apiBaseUrl'] = 'https://api.pilot-sacco.org'
        ..['tenantCode'] = 'PILOT1';
      expect(() => AppConfig.fromJson({...base, 'environment': 'development', 'apiBaseUrl': 'http://10.0.2.2:8080'}, releaseMode: true), throwsA(isA<ConfigException>()), reason: 'development outbox of one-time codes');
      expect(() => AppConfig.fromJson({...base, 'apiBaseUrl': 'http://api.pilot-sacco.org'}, releaseMode: true), throwsA(isA<ConfigException>()), reason: 'plain http');
      expect(() => AppConfig.fromJson({...base, 'features': {'transfers': true}}, releaseMode: true), throwsA(isA<ConfigException>()), reason: 'production transfers');
      expect(() => AppConfig.fromJson({...base, 'environment': 'staging', 'features': {'transfers': true}}, releaseMode: true), returnsNormally, reason: 'an isolated staging installation may test transfers (the server still gates them)');
      expect(AppConfig.fromJson(base, releaseMode: true).features.transfers, isFalse);
    });
  });

  group('device key and signed messages', () {
    test('messages are exactly the texts of docs/MOBILE_API.md', () {
      expect(SignedMessages.register('dev-1', 'N1'), 'SACCO-MOBILE-V1|REGISTER|dev-1|N1');
      expect(SignedMessages.login('abc', 'M-1', 'dev-1', 'N2'), 'SACCO-MOBILE-V1|LOGIN|ABC|M-1|dev-1|N2');
      expect(SignedMessages.stepUp('s1', 'dev-1', 'N3'), 'SACCO-MOBILE-V1|STEPUP|s1|dev-1|N3');
    });
    test('the identity is created once, is a valid P-256 SPKI and persists in the secure store', () async {
      final store = MemorySecureStore();
      final a = await DeviceKeyStore(store, platformPrefix: 'android').identity();
      final b = await DeviceKeyStore(store, platformPrefix: 'android').identity();
      expect(b.deviceId, a.deviceId);
      expect(b.publicKeyBase64, a.publicKeyBase64);
      expect(RegExp(r'^android-[0-9a-f]{16}$').hasMatch(a.deviceId), isTrue);
      expect(RegExp(r'^[A-Za-z0-9._:-]{8,200}$').hasMatch(a.deviceId), isTrue, reason: 'the API\'s device id rule');
      final spki = base64.decode(a.publicKeyBase64);
      expect(spki.length, 91);
      expect(spki.sublist(0, 27), [0x30, 0x59, 0x30, 0x13, 0x06, 0x07, 0x2a, 0x86, 0x48, 0xce, 0x3d, 0x02, 0x01, 0x06, 0x08, 0x2a, 0x86, 0x48, 0xce, 0x3d, 0x03, 0x01, 0x07, 0x03, 0x42, 0x00, 0x04]);
      expect(store.data.keys.toSet(), {'device.id', 'device.key.d', 'device.key.x', 'device.key.y'}, reason: 'everything lives in the secure store and nothing else is written');
    });
    test('signatures verify against the exported public key and only for the signed text', () async {
      final keys = DeviceKeyStore(MemorySecureStore());
      final id = await keys.identity();
      final msg = SignedMessages.login('ABC', 'M-1', id.deviceId, 'nonce-1');
      final sig = await keys.sign(msg);
      expect(base64.decode(sig).length, 64, reason: 'r||s, a form the API accepts');
      expect(p256Verify(id.publicKeyBase64, msg, sig), isTrue);
      expect(p256Verify(id.publicKeyBase64, '${msg}x', sig), isFalse);
      expect(p256Verify(id.publicKeyBase64, SignedMessages.stepUp('s', id.deviceId, 'nonce-1'), sig), isFalse, reason: 'a signature for one purpose is not valid for another');
      final other = await DeviceKeyStore(MemorySecureStore()).identity();
      expect(p256Verify(other.publicKeyBase64, msg, sig), isFalse, reason: 'another key does not verify');
      expect(await keys.sign(msg), isNot(sig), reason: 'signatures are randomised, never a fixed value');
    });
    test('wipe removes the key and the id; a new identity is a different key', () async {
      final store = MemorySecureStore();
      final keys = DeviceKeyStore(store);
      final a = await keys.identity();
      expect(await keys.hasIdentity(), isTrue);
      await keys.wipe();
      expect(store.data, isEmpty);
      expect(await keys.hasIdentity(), isFalse);
      final b = await keys.identity();
      expect(b.publicKeyBase64, isNot(a.publicKeyBase64));
      expect(b.deviceId, isNot(a.deviceId));
    });
  });

  group('session store', () {
    test('only the refresh token and member number are persisted; the access token stays in memory', () async {
      final store = MemorySecureStore();
      final s = SessionStore(store);
      await s.save(accessToken: 'ACCESS', refreshToken: 'REFRESH', memberNumber: 'M-1');
      expect(s.accessToken, 'ACCESS');
      expect(store.data.values, containsAll(['REFRESH', 'M-1']));
      expect(store.data.values, isNot(contains('ACCESS')));
      await s.clearSession();
      expect(s.accessToken, isNull);
      expect(await s.refreshToken(), isNull);
      expect(await s.memberNumber(), 'M-1', reason: 'remembered to prefill sign-in');
      await s.clearAll();
      expect(store.data, isEmpty);
    });
  });

  group('API client', () {
    ApiClient client(FakeAdapter a, SessionStore s, {void Function()? onExpired}) => ApiClient(baseUrl: Uri.parse('https://api.example.org'), sessions: s, dio: Dio()..httpClientAdapter = a, onSessionExpired: onExpired);

    test('errors map to the right failures', () async {
      final codes = {400: ValidationFailure, 401: UnauthenticatedFailure, 403: ForbiddenFailure, 404: NotFoundFailure, 409: ConflictFailure, 429: RateLimitedFailure, 503: UnavailableFailure, 500: ServerFailure};
      for (final e in codes.entries) {
        final c = client(FakeAdapter((o) => jsonBody(e.key, {'error': 'text ${e.key}', 'message': 'text ${e.key}'})), SessionStore(MemorySecureStore()));
        await expectLater(c.post('/x', {}), throwsA(predicate((x) => x.runtimeType == e.value)), reason: '${e.key}');
      }
      final withText = client(FakeAdapter((o) => jsonBody(409, {'message': 'The device limit is reached'})), SessionStore(MemorySecureStore()));
      await expectLater(withText.post('/x', {}), throwsA(isA<ConflictFailure>().having((e) => e.message, 'message', 'The device limit is reached')));
    });
    test('connection problems and untrusted certificates are told apart and never bypassed', () async {
      final offline = client(FakeAdapter((o) => throw DioException.connectionError(requestOptions: o, reason: 'x')), SessionStore(MemorySecureStore()));
      await expectLater(offline.post('/x', {}), throwsA(isA<NetworkFailure>()));
      final timeout = client(FakeAdapter((o) => throw DioException.connectionTimeout(requestOptions: o, timeout: const Duration(seconds: 1))), SessionStore(MemorySecureStore()));
      await expectLater(timeout.post('/x', {}), throwsA(isA<NetworkFailure>()));
      final tls = client(FakeAdapter((o) => throw DioException.badCertificate(requestOptions: o)), SessionStore(MemorySecureStore()));
      await expectLater(tls.post('/x', {}), throwsA(isA<TlsFailure>()));
    });
    test('an authenticated call carries the bearer token and a missing token never reaches the network', () async {
      final adapter = FakeAdapter((o) => jsonBody(200, {'ok': true}));
      final s = SessionStore(MemorySecureStore());
      final c = client(adapter, s);
      await expectLater(c.get('/y'), throwsA(isA<SessionExpiredFailure>()), reason: 'no token and nothing to refresh: the session is over');
      expect(adapter.requests, isEmpty);
      s.setAccessToken('T1');
      await c.get('/y');
      expect(adapter.requests.single.headers['authorization'], 'Bearer T1');
      await c.post('/public', {});
      expect(adapter.requests.last.headers.containsKey('authorization'), isFalse, reason: 'public calls carry no token');
      expect(adapter.requests.last.followRedirects, isFalse);
    });
    test('401 refreshes once, rotates the stored refresh token and retries', () async {
      var access = 'A1';
      var refresh = 'R1';
      final seen = <String>[];
      final adapter = FakeAdapter((o) {
        seen.add('${o.path}:${o.headers['authorization'] ?? ''}');
        if (o.path == Endpoints.refresh) {
          expect((o.data as Map)['refreshToken'], refresh);
          access = 'A2';
          refresh = 'R2';
          return jsonBody(200, {'accessToken': access, 'refreshToken': refresh, 'memberNumber': 'M-1'});
        }
        return o.headers['authorization'] == 'Bearer $access' ? jsonBody(200, {'ok': 1}) : jsonBody(401, {'message': 'expired'});
      });
      final store = MemorySecureStore();
      final s = SessionStore(store);
      await s.save(accessToken: 'A0-stale', refreshToken: 'R1', memberNumber: 'M-1');
      final r = await client(adapter, s).get('/data');
      expect(r, {'ok': 1});
      expect(s.accessToken, 'A2');
      expect(await s.refreshToken(), 'R2', reason: 'the rotated token replaces the old one');
      expect(seen.where((e) => e.startsWith(Endpoints.refresh)).length, 1);
    });
    test('simultaneous 401s trigger a single refresh (rotation would otherwise end the session)', () async {
      var access = 'A0', refresh = 'R0', refreshes = 0;
      final adapter = FakeAdapter((o) async {
        if (o.path == Endpoints.refresh) {
          refreshes++;
          await Future<void>.delayed(const Duration(milliseconds: 30));
          access = 'A$refreshes';
          refresh = 'R$refreshes';
          return jsonBody(200, {'accessToken': access, 'refreshToken': refresh});
        }
        return o.headers['authorization'] == 'Bearer $access' ? jsonBody(200, {'ok': 1}) : jsonBody(401, {'message': 'expired'});
      });
      final s = SessionStore(MemorySecureStore());
      await s.save(accessToken: 'stale', refreshToken: 'R0');
      final c = client(adapter, s);
      final rs = await Future.wait([c.get('/a'), c.get('/b'), c.get('/c'), c.get('/d')]);
      expect(rs.length, 4);
      expect(refreshes, 1);
    });
    test('a refused refresh ends the session: tokens cleared, the app is told once, the call fails as session expired', () async {
      var expired = 0;
      final adapter = FakeAdapter((o) => jsonBody(401, {'message': 'Invalid credentials'}));
      final store = MemorySecureStore();
      final s = SessionStore(store);
      await s.save(accessToken: 'A', refreshToken: 'R', memberNumber: 'M-1');
      final c = client(adapter, s, onExpired: () => expired++);
      await expectLater(c.get('/data'), throwsA(isA<SessionExpiredFailure>()));
      expect(expired, 1);
      expect(s.accessToken, isNull);
      expect(await s.refreshToken(), isNull);
      expect(store.data.keys, ['session.member']);
    });
    test('an unreachable server during refresh keeps the stored session', () async {
      final adapter = FakeAdapter((o) => o.path == Endpoints.refresh ? throw DioException.connectionError(requestOptions: o, reason: 'x') : jsonBody(401, {}));
      final s = SessionStore(MemorySecureStore());
      await s.save(accessToken: 'A', refreshToken: 'R');
      await expectLater(client(adapter, s).get('/data'), throwsA(isA<NetworkFailure>()));
      expect(await s.refreshToken(), 'R');
    });
  });

  group('static guards on the source', () {
    final files = Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')).toList();
    String text(File f) => f.readAsStringSync();
    test('no certificate bypass, request logging, plain preferences or print statements', () {
      for (final f in files) {
        final t = text(f);
        expect(t.contains('badCertificateCallback'), isFalse, reason: f.path);
        expect(t.contains('onBadCertificate'), isFalse, reason: f.path);
        expect(t.contains('LogInterceptor'), isFalse, reason: f.path);
        expect(t.contains('SharedPreferences'), isFalse, reason: f.path);
        expect(RegExp(r'\bprint\(').hasMatch(t), isFalse, reason: f.path);
        expect(t.contains('debugPrint('), isFalse, reason: f.path);
        expect(t.contains('dart:developer'), isFalse, reason: f.path);
        expect(t.contains('HttpOverrides'), isFalse, reason: f.path);
      }
    });
    test('no hardcoded URLs, no company hosts, no outbox bypass', () {
      for (final f in files) {
        final t = text(f);
        expect(RegExp('https?://[a-z0-9]').hasMatch(t.replaceAll(RegExp(r'//.*'), '')), isFalse, reason: f.path);
        expect(t.toLowerCase().contains('outbox bypass'), isFalse);
      }
    });
    test('the Android manifest forbids cleartext and backup; only the debug source set allows the development hosts', () {
      final main = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(main.contains('android:usesCleartextTraffic="false"'), isTrue);
      expect(main.contains('android:allowBackup="false"'), isTrue);
      final prod = File('android/app/src/main/res/xml/network_security_config.xml').readAsStringSync();
      expect(prod.contains('cleartextTrafficPermitted="true"'), isFalse);
      expect(prod.contains('src="user"'), isFalse);
      final dbg = File('android/app/src/debug/res/xml/network_security_config.xml').readAsStringSync();
      expect(RegExp(r'<domain[^>]*>([^<]+)</domain>').allMatches(dbg).map((m) => m.group(1)).toSet(), {'10.0.2.2', 'localhost', '127.0.0.1'});
      expect(File('ios/Runner/Info.plist').readAsStringSync().contains('NSAllowsArbitraryLoads'), isFalse);
    });
  });
}
