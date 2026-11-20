import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/security/device_key_store.dart';
import '../../../core/security/session_store.dart';
import 'auth_models.dart';

/// Which one-time-code flow is running. The three share the same two first steps.
enum OtpFlow { enrol, recovery, newDevice }

enum RestoreOutcome { signedIn, noSession, expired }

/// Authentication against the SACCO's API exactly as docs/MOBILE_API.md Part 1 defines it. The
/// device proves its key by signing single-use server challenges; the credential is sent only to
/// the SACCO's own API over TLS and is never stored.
class AuthRepository {
  AuthRepository({
    required this.api,
    required this.keys,
    required this.sessions,
    required this.tenantCode,
    required this.platform,
    this.deviceLabel = 'Mobile phone',
  });

  final ApiClient api;
  final DeviceSigner keys;
  final SessionStore sessions;
  final String tenantCode;

  /// ANDROID, IOS or OTHER (the API's `platform` values).
  final String platform;
  final String deviceLabel;

  Future<Map<String, dynamic>> _device(String registrationNonce, {DeviceSigner? signer, String? attestationChallenge}) async {
    final s = signer ?? keys;
    final id = await s.identityWithAttestation(attestationChallenge);
    return {
      'deviceId': id.deviceId,
      'name': deviceLabel,
      'platform': platform,
      'keyAlgorithm': DeviceIdentity.algorithm,
      'publicKey': id.publicKeyBase64,
      'keySecurityLevel': id.securityLevel,
      if (id.attestationChain != null) 'attestationChain': id.attestationChain,
      'proof': await s.sign(SignedMessages.register(id.deviceId, registrationNonce)),
    };
  }

  // ------------------------------------------------------------------ one-time-code flows
  Future<OtpChallenge> startEnrol(String memberNumber, String phone) async =>
      OtpChallenge.fromJson(await api.post(Endpoints.enrollStart, {'tenantCode': tenantCode, 'memberNumber': memberNumber.trim(), 'phone': phone.trim()}) as Map<String, dynamic>);

  Future<OtpChallenge> startRecovery(String memberNumber, String phone) async =>
      OtpChallenge.fromJson(await api.post(Endpoints.recoveryStart, {'tenantCode': tenantCode, 'memberNumber': memberNumber.trim(), 'phone': phone.trim()}) as Map<String, dynamic>);

  /// Adding this phone to an existing account needs the credential as well as a code.
  Future<OtpChallenge> startNewDevice(String memberNumber, String credential) async =>
      OtpChallenge.fromJson(await api.post(Endpoints.deviceStart, {'tenantCode': tenantCode, 'memberNumber': memberNumber.trim(), 'credential': credential}) as Map<String, dynamic>);

  Future<FlowToken> verifyCode(OtpFlow flow, String challengeId, String code) async {
    final path = switch (flow) { OtpFlow.enrol => Endpoints.enrollVerify, OtpFlow.recovery => Endpoints.recoveryVerify, OtpFlow.newDevice => Endpoints.deviceVerify };
    return FlowToken.fromJson(await api.post(path, {'challengeId': challengeId, 'code': code.trim()}) as Map<String, dynamic>);
  }

  Future<EnrolmentStatus> completeEnrol(FlowToken flow, String credential) async {
    final r = EnrolmentStatus.fromJson(await api.post(Endpoints.enrollComplete, {'flowToken': flow.flowToken, 'credential': credential, 'device': await _device(flow.registrationNonce, attestationChallenge: flow.attestationChallenge)}) as Map<String, dynamic>);
    await keys.markRegistered();
    return r;
  }

  Future<EnrolmentStatus> completeRecovery(FlowToken flow, String newCredential) async {
    final r = EnrolmentStatus.fromJson(await api.post(Endpoints.recoveryComplete, {'flowToken': flow.flowToken, 'newCredential': newCredential, 'device': await _device(flow.registrationNonce, attestationChallenge: flow.attestationChallenge)}) as Map<String, dynamic>);
    await keys.markRegistered();
    return r;
  }

  /// Registers a device with the SACCO; [signer] registers another key than the active one (the hardware upgrade).
  Future<EnrolmentStatus> completeNewDevice(FlowToken flow, {DeviceSigner? signer}) async {
    final r = EnrolmentStatus.fromJson(await api.post(Endpoints.deviceComplete, {'flowToken': flow.flowToken, 'device': await _device(flow.registrationNonce, signer: signer, attestationChallenge: flow.attestationChallenge)}) as Map<String, dynamic>);
    await (signer ?? keys).markRegistered();
    return r;
  }

  // ------------------------------------------------------------------ sign-in and session
  Future<bool> canSignIn() async => await keys.hasIdentity() && await sessions.memberNumber() != null;
  Future<String?> rememberedMember() => sessions.memberNumber();

  /// Challenge, signature with the device key, then the credential. Any refusal is a 401.
  Future<TokenPair> login(String memberNumber, String credential) async {
    final member = memberNumber.trim();
    final id = await keys.identity();
    final ch = SignInChallenge.fromJson(await api.post(Endpoints.loginChallenge, {'tenantCode': tenantCode, 'memberNumber': member, 'deviceId': id.deviceId}) as Map<String, dynamic>);
    final signature = await keys.sign(SignedMessages.login(tenantCode, member, id.deviceId, ch.nonce));
    final t = TokenPair.fromJson(await api.post(Endpoints.login, {
      'tenantCode': tenantCode,
      'memberNumber': member,
      'credential': credential,
      'deviceId': id.deviceId,
      'challengeId': ch.challengeId,
      'signature': signature,
    }) as Map<String, dynamic>);
    await sessions.save(accessToken: t.accessToken, refreshToken: t.refreshToken, memberNumber: t.memberNumber ?? member);
    return t;
  }

  /// Resumes a stored session by rotating the refresh token.
  Future<RestoreOutcome> restore() async {
    final rt = await sessions.refreshToken();
    if (rt == null) return RestoreOutcome.noSession;
    try {
      final t = TokenPair.fromJson(await api.post(Endpoints.refresh, {'refreshToken': rt}) as Map<String, dynamic>);
      await sessions.save(accessToken: t.accessToken, refreshToken: t.refreshToken, memberNumber: t.memberNumber);
      return RestoreOutcome.signedIn;
    } on UnauthenticatedFailure {
      await sessions.clearSession();
      return RestoreOutcome.expired;
    }
  }

  /// Ends the session on the server when it can be reached and always on this device.
  Future<void> logout() async {
    try {
      await api.authedPost(Endpoints.logout);
    } on ApiException {
      // Offline or already ended: the local session is removed regardless.
    } finally {
      await sessions.clearSession();
    }
  }

  Future<int> logoutEverywhere({bool keepCurrent = false}) async {
    final j = await api.authedPost(Endpoints.revokeAll, {'keepCurrent': keepCurrent}) as Map<String, dynamic>;
    if (!keepCurrent) await sessions.clearSession();
    return (j['sessions'] as num?)?.toInt() ?? 0;
  }

  Future<EnrolmentStatus> changeCredential(String current, String next) async =>
      EnrolmentStatus.fromJson(await api.authedPost(Endpoints.credentialChange, {'currentCredential': current, 'newCredential': next}) as Map<String, dynamic>);

  // ------------------------------------------------------------------ account and devices
  Future<MemberSummary> me() async => MemberSummary.fromJson(await api.get(Endpoints.me) as Map<String, dynamic>);
  Future<SessionInfo> sessionInfo() async => SessionInfo.fromJson(await api.get(Endpoints.session) as Map<String, dynamic>);

  Future<List<MyDevice>> devices() async => (await api.get(Endpoints.devices) as List).map((e) => MyDevice.fromJson(e as Map<String, dynamic>)).toList();

  /// Reports a device lost: it and all its sessions end at once. Reporting this phone clears its key and the member from it.
  Future<LostResult> reportLost(MyDevice device, {String? note}) async {
    final r = LostResult.fromJson(await api.authedPost(Endpoints.reportLost(device.id), note == null ? <String, dynamic>{} : {'note': note}) as Map<String, dynamic>);
    if (device.current) await _forgetThisDevice();
    return r;
  }

  Future<void> removeDevice(MyDevice device) async {
    await api.authedDelete(Endpoints.device(device.id));
    if (device.current) await _forgetThisDevice();
  }

  Future<void> _forgetThisDevice() async {
    await sessions.clearAll();
    await keys.wipe();
  }
}
