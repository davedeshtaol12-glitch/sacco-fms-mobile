import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'fake_transfers.dart';
import 'finance_fixture.dart';
import 'p256_verify.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:sacco_fms_mobile/app/providers.dart';
import 'package:sacco_fms_mobile/core/branding/branding.dart';
import 'package:sacco_fms_mobile/core/config/app_config.dart';
import 'package:sacco_fms_mobile/core/network/api_client.dart';
import 'package:sacco_fms_mobile/core/security/secure_store.dart';
import 'package:sacco_fms_mobile/core/security/session_store.dart';
import 'package:sacco_fms_mobile/features/auth/presentation/auth_controller.dart';

AppConfig testConfig({AppEnvironment env = AppEnvironment.development, String url = 'http://10.0.2.2:8080', SecurityConfig security = const SecurityConfig()}) => AppConfig(
      security: security,
      environment: env,
      apiBaseUrl: Uri.parse(url),
      tenantCode: 'TESTSACCO',
      branding: Branding(name: 'Test Savings Society', shortName: 'TSS', primary: const Color(0xFF0B6E4F), secondary: const Color(0xFFF2A900)),
    );

/// Dio's adapter backed by a Dart function: no network.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);
  final FutureOr<ResponseBody> Function(RequestOptions o) handler;
  final List<RequestOptions> requests = [];
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonBody(int status, Object body) => ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType]
    });

/// A stand-in for the SACCO's API that enforces the same rules the real one does for what the
/// app sends: signatures are verified against the registered public key, nonces are single use,
/// refresh tokens rotate and a replay ends the session.
class FakeSacco {
  FakeSacco({this.memberNumber = 'M-0001', this.credential = 'Sunrise-4829', this.phone = '0911223344'});
  final String memberNumber, credential, phone;

  String? registeredKey; // base64 SPKI
  String? registeredLevel; // keySecurityLevel the app reported

  /// The attestation challenge the fake SACCO issues with every flow token, the chain the app sent, and what the fake server decided. With [verifiesAttestation] the fake accepts a chain whose leaf names the
  /// challenge of this flow (a stand-in for the real server's certificate verification, which the backend tests cover); otherwise it records the chain and leaves the device unverified.
  static const attestationChallenge = 'attest-challenge-0123456789abcdefghij';
  bool verifiesAttestation = false;
  List<String>? registeredChain;
  String attestationStatus = 'NONE';
  String? deviceId;
  final Set<String> usedNonces = {}, liveNonces = {};
  String? refreshToken, accessToken;
  bool sessionEnded = false, deviceRevoked = false;
  int refreshCalls = 0, loginCalls = 0, failedLogins = 0;
  bool offline = false;
  final List<String> log = [];
  final FinanceFixture finance = FinanceFixture();

  /// The transfer endpoints (set by tests that exercise transfers).
  FakeTransferApi? transfers;
  int _n = 0;

  String _id() => 'x${++_n}';

  Future<bool> _verify(String message, String signatureB64) async => p256Verify(registeredKey!, message, signatureB64);

  TokenResult _tokens() {
    accessToken = 'access-${_id()}';
    refreshToken = 'refresh-${_id()}';
    sessionEnded = false;
    return TokenResult(accessToken!, refreshToken!);
  }

  Future<ResponseBody> handle(RequestOptions o) async {
    if (offline) throw DioException.connectionError(requestOptions: o, reason: 'offline');
    final path = o.path;
    final body = o.data is Map ? (o.data as Map).cast<String, dynamic>() : <String, dynamic>{};
    log.add('${o.method} $path');
    ResponseBody err(int s, String m) => jsonBody(s, {'error': m, 'code': 'X', 'status': s, 'message': m});
    bool authed() => o.headers['authorization'] == 'Bearer $accessToken' && !sessionEnded && !deviceRevoked && accessToken != null;
    if (transfers != null) {
      final r = await transfers!.handle(o, body, authed(), _verify, deviceId);
      if (r != null) return r;
    }
    switch (path) {
      case '/api/v1/mobile/public/enroll/start':
        return jsonBody(200, {'challengeId': 'c1', 'expiresInSeconds': 300});
      case '/api/v1/mobile/public/enroll/verify':
        return body['code'] == '123456' ? jsonBody(200, {'flowToken': 'flow1', 'expiresInSeconds': 900, 'registrationNonce': 'regnonce1', 'attestationChallenge': attestationChallenge}) : err(400, 'The code is not valid');
      case '/api/v1/mobile/public/enroll/complete':
      case '/api/v1/mobile/public/recovery/complete':
      case '/api/v1/mobile/public/devices/complete':
        final d = (body['device'] as Map).cast<String, dynamic>();
        registeredKey = d['publicKey'] as String;
        registeredLevel = d['keySecurityLevel'] as String?;
        registeredChain = (d['attestationChain'] as List?)?.cast<String>();
        attestationStatus = verifiesAttestation && registeredChain != null && registeredChain!.length >= 2 && registeredChain!.first.endsWith('|$attestationChallenge') ? 'VERIFIED' : 'NONE';
        deviceId = d['deviceId'] as String;
        if (!await _verify('SACCO-MOBILE-V1|REGISTER|$deviceId|regnonce1', d['proof'] as String)) return err(400, 'The device proof is not valid');
        if (body['credential'] != null && (body['credential'] as String).length < 8) return err(400, 'The credential is too short');
        return jsonBody(200, {'status': 'ACTIVE', 'message': 'You can now sign in.'});
      case '/api/v1/mobile/public/recovery/start':
      case '/api/v1/mobile/public/recovery/verify':
      case '/api/v1/mobile/public/devices/start':
      case '/api/v1/mobile/public/devices/verify':
        if (path.endsWith('start')) return jsonBody(200, {'challengeId': 'c2', 'expiresInSeconds': 300});
        return body['code'] == '123456' ? jsonBody(200, {'flowToken': 'flow1', 'expiresInSeconds': 900, 'registrationNonce': 'regnonce1', 'attestationChallenge': attestationChallenge}) : err(400, 'The code is not valid or has expired');
      case '/api/v1/mobile/public/login/challenge':
        final n = 'nonce-${_id()}';
        liveNonces.add(n);
        return jsonBody(200, {'challengeId': n, 'nonce': n, 'expiresInSeconds': 120});
      case '/api/v1/mobile/public/login':
        loginCalls++;
        final nonce = body['challengeId'] as String;
        if (!liveNonces.remove(nonce)) return err(401, 'Invalid credentials');
        usedNonces.add(nonce);
        if (registeredKey == null || body['deviceId'] != deviceId || body['memberNumber'] != memberNumber) return err(401, 'Invalid credentials');
        if (!await _verify('SACCO-MOBILE-V1|LOGIN|${(body['tenantCode'] as String).toUpperCase()}|$memberNumber|$deviceId|$nonce', body['signature'] as String)) return err(401, 'Invalid credentials');
        if (body['credential'] != credential) {
          failedLogins++;
          return err(401, 'Invalid credentials');
        }
        final t = _tokens();
        return jsonBody(200, {'accessToken': t.access, 'refreshToken': t.refresh, 'tokenType': 'Bearer', 'expiresInSeconds': 900, 'memberNumber': memberNumber});
      case '/api/v1/mobile/public/refresh':
        refreshCalls++;
        if (body['refreshToken'] != refreshToken || sessionEnded) {
          sessionEnded = true; // a replay ends the whole session
          return err(401, 'Invalid credentials');
        }
        final t = _tokens();
        return jsonBody(200, {'accessToken': t.access, 'refreshToken': t.refresh, 'tokenType': 'Bearer', 'expiresInSeconds': 900, 'memberNumber': memberNumber});
      case '/api/v1/mobile/me':
        if (!authed()) return err(401, 'Unauthorized');
        return jsonBody(200, {'memberNumber': memberNumber, 'name': 'Amina Test', 'enrollmentStatus': 'ACTIVE', 'devices': 1, 'linkedAccounts': 0});
      case '/api/v1/mobile/devices':
        if (!authed()) return err(401, 'Unauthorized');
        return jsonBody(200, [
          {'id': 'dev-this', 'name': 'Mobile phone', 'platform': 'ANDROID', 'keyAlgorithm': 'ES256', 'keyFingerprint': 'abcdef0123456789', 'keySecurityLevel': registeredLevel ?? 'SOFTWARE', 'keySecuritySource': registeredLevel == null ? 'LEGACY' : 'CLIENT_ASSERTED', 'attestationStatus': attestationStatus, 'verifiedSecurityLevel': attestationStatus == 'VERIFIED' ? registeredLevel : null, 'attestationExpiresAt': attestationStatus == 'VERIFIED' ? '2099-01-01T00:00:00Z' : null, 'registeredAt': '2026-11-01T10:00:00Z', 'lastSeenAt': '2026-11-17T10:00:00Z', 'current': true},
          {'id': 'dev-other', 'name': 'Old tablet', 'platform': 'IOS', 'keyAlgorithm': 'ES256', 'keyFingerprint': '0123456789abcdef', 'registeredAt': '2026-10-01T10:00:00Z', 'lastSeenAt': null, 'current': false},
        ]);
      case '/api/v1/mobile/logout':
        if (!authed()) return err(401, 'Unauthorized');
        sessionEnded = true;
        return jsonBody(200, {});
      case '/api/v1/mobile/sessions/revoke-all':
        if (!authed()) return err(401, 'Unauthorized');
        sessionEnded = true;
        return jsonBody(200, {'sessions': 1});
      case '/api/v1/mobile/credential/change':
        if (!authed()) return err(401, 'Unauthorized');
        return body['currentCredential'] == credential ? jsonBody(200, {'status': 'ACTIVE', 'message': 'Credential changed.'}) : err(401, 'Invalid credentials');
    }
    if (path.startsWith('/api/v1/mobile/') && !path.contains('/public/')) {
      final fin = finance.handle(o);
      if (fin != null) return authed() ? fin : err(401, 'Unauthorized');
    }
    if (path.endsWith('/report-lost') && path.startsWith('/api/v1/mobile/devices/')) {
      if (!authed()) return err(401, 'Unauthorized');
      if (path.contains('dev-this')) deviceRevoked = true;
      return jsonBody(200, {'deviceId': 'x', 'sessionsEnded': 1, 'credentialChangeRecommended': true});
    }
    if (o.method == 'DELETE' && path.startsWith('/api/v1/mobile/devices/')) {
      if (!authed()) return err(401, 'Unauthorized');
      if (path.contains('dev-this')) deviceRevoked = true;
      return jsonBody(200, {});
    }
    return err(404, 'Not found');
  }
}

class TokenResult {
  TokenResult(this.access, this.refresh);
  final String access, refresh;
}

/// ProviderScope overrides that wire the whole app to a [FakeSacco] and an in-memory secure store.
List<Override> fakeOverrides(FakeSacco server, {AppConfig? config, MemorySecureStore? store, FakeAdapter? adapter, List<Override> extra = const []}) {
  final secure = store ?? MemorySecureStore();
  final a = adapter ?? FakeAdapter(server.handle);
  return [
    ...extra,
    appConfigProvider.overrideWithValue(config ?? testConfig()),
    secureStoreProvider.overrideWithValue(secure),
    apiClientProvider.overrideWith((ref) => ApiClient(
          baseUrl: ref.watch(appConfigProvider).apiBaseUrl,
          sessions: ref.watch(sessionStoreProvider),
          dio: Dio()..httpClientAdapter = a,
          onSessionExpired: () => ref.read(authControllerProvider.notifier).sessionExpired(),
        )),
  ];
}

SessionStore sessionStoreOf(MemorySecureStore s) => SessionStore(s);
