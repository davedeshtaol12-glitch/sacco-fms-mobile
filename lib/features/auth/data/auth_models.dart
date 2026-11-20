/// Typed models of the API's Part 1 responses (docs/MOBILE_API.md). Secrets (tokens, nonces,
/// flow tokens) override toString so they can never reach a log by accident.
class OtpChallenge {
  const OtpChallenge({required this.challengeId, required this.expiresInSeconds});
  final String challengeId;
  final int expiresInSeconds;
  factory OtpChallenge.fromJson(Map<String, dynamic> j) => OtpChallenge(challengeId: j['challengeId'] as String, expiresInSeconds: (j['expiresInSeconds'] as num?)?.toInt() ?? 300);
  @override
  String toString() => 'OtpChallenge[redacted]';
}

class FlowToken {
  const FlowToken({required this.flowToken, required this.registrationNonce, required this.expiresInSeconds, this.attestationChallenge});
  final String flowToken;

  /// The challenge the platform must sign into the new key's attestation (single-use, issued with this flow token).
  final String? attestationChallenge;
  final String registrationNonce;
  final int expiresInSeconds;
  factory FlowToken.fromJson(Map<String, dynamic> j) => FlowToken(
        flowToken: j['flowToken'] as String,
        registrationNonce: (j['registrationNonce'] as String?) ?? '',
        attestationChallenge: j['attestationChallenge'] as String?,
        expiresInSeconds: (j['expiresInSeconds'] as num?)?.toInt() ?? 900,
      );
  @override
  String toString() => 'FlowToken[redacted]';
}

class SignInChallenge {
  const SignInChallenge({required this.challengeId, required this.nonce});
  final String challengeId;
  final String nonce;
  factory SignInChallenge.fromJson(Map<String, dynamic> j) => SignInChallenge(challengeId: j['challengeId'] as String, nonce: j['nonce'] as String);
  @override
  String toString() => 'SignInChallenge[redacted]';
}

class TokenPair {
  const TokenPair({required this.accessToken, required this.refreshToken, required this.expiresInSeconds, required this.memberNumber});
  final String accessToken;
  final String refreshToken;
  final int expiresInSeconds;
  final String? memberNumber;
  factory TokenPair.fromJson(Map<String, dynamic> j) => TokenPair(
        accessToken: j['accessToken'] as String,
        refreshToken: j['refreshToken'] as String,
        expiresInSeconds: (j['expiresInSeconds'] as num?)?.toInt() ?? 900,
        memberNumber: j['memberNumber'] as String?,
      );
  @override
  String toString() => 'TokenPair[redacted]';
}

/// ACTIVE: the member can sign in. PENDING_APPROVAL: staff must approve first.
class EnrolmentStatus {
  const EnrolmentStatus({required this.status, required this.message});
  final String status;
  final String message;
  bool get isActive => status == 'ACTIVE';
  bool get isPending => status == 'PENDING_APPROVAL';
  factory EnrolmentStatus.fromJson(Map<String, dynamic> j) => EnrolmentStatus(status: j['status'] as String, message: (j['message'] as String?) ?? '');
}

class MemberSummary {
  const MemberSummary({required this.memberNumber, required this.name, required this.enrollmentStatus, required this.devices, required this.linkedAccounts});
  final String memberNumber;
  final String name;
  final String enrollmentStatus;
  final int devices;
  final int linkedAccounts;
  factory MemberSummary.fromJson(Map<String, dynamic> j) => MemberSummary(
        memberNumber: j['memberNumber'] as String,
        name: j['name'] as String,
        enrollmentStatus: (j['enrollmentStatus'] as String?) ?? 'ACTIVE',
        devices: (j['devices'] as num?)?.toInt() ?? 0,
        linkedAccounts: (j['linkedAccounts'] as num?)?.toInt() ?? 0,
      );
  @override
  String toString() => 'MemberSummary[redacted]';
}

class MyDevice {
  const MyDevice({required this.id, required this.name, required this.platform, required this.keyAlgorithm, required this.keyFingerprint, required this.registeredAt, required this.lastSeenAt, required this.current, this.keySecurityLevel = 'SOFTWARE', this.keySecuritySource = 'LEGACY', this.attestationStatus = 'NONE', this.verifiedSecurityLevel, this.attestationExpiresAt});
  final String id;
  final String name;
  final String? platform;
  final String? keyAlgorithm;
  final String? keyFingerprint;

  /// SOFTWARE, TEE, STRONGBOX or SECURE_ENCLAVE as the SACCO recorded it; the source says it was reported by the app (CLIENT_ASSERTED) or predates the level (LEGACY).
  final String keySecurityLevel, keySecuritySource;
  bool get isHardwareProtected => const {'TEE', 'STRONGBOX', 'SECURE_ENCLAVE'}.contains(keySecurityLevel);

  /// NONE (never attested, including every phone registered before attestation), VERIFIED or REJECTED: what the SACCO's server established, as opposed to [keySecurityLevel], which is what the app reported.
  final String attestationStatus;
  final String? verifiedSecurityLevel;
  final DateTime? attestationExpiresAt;

  /// True only for a key whose hardware protection the server verified and whose verification has not expired. Money movement needs this.
  bool get isServerVerified => attestationStatus == 'VERIFIED' && verifiedSecurityLevel != null && (attestationExpiresAt == null || attestationExpiresAt!.isAfter(DateTime.now()));
  final DateTime? registeredAt;
  final DateTime? lastSeenAt;
  final bool current;
  factory MyDevice.fromJson(Map<String, dynamic> j) => MyDevice(
        id: j['id'] as String,
        name: (j['name'] as String?) ?? 'Device',
        platform: j['platform'] as String?,
        keyAlgorithm: j['keyAlgorithm'] as String?,
        keyFingerprint: j['keyFingerprint'] as String?,
        keySecurityLevel: (j['keySecurityLevel'] as String?) ?? 'SOFTWARE',
        keySecuritySource: (j['keySecuritySource'] as String?) ?? 'LEGACY',
        attestationStatus: (j['attestationStatus'] as String?) ?? 'NONE',
        verifiedSecurityLevel: j['verifiedSecurityLevel'] as String?,
        attestationExpiresAt: j['attestationExpiresAt'] == null ? null : DateTime.tryParse(j['attestationExpiresAt'] as String),
        registeredAt: j['registeredAt'] == null ? null : DateTime.tryParse(j['registeredAt'] as String),
        lastSeenAt: j['lastSeenAt'] == null ? null : DateTime.tryParse(j['lastSeenAt'] as String),
        current: j['current'] == true,
      );
}

class SessionInfo {
  const SessionInfo({required this.sessionId, required this.deviceId, required this.stepUpActive});
  final String sessionId;
  final String deviceId;
  final bool stepUpActive;
  factory SessionInfo.fromJson(Map<String, dynamic> j) => SessionInfo(sessionId: j['sessionId'] as String, deviceId: j['deviceId'] as String, stepUpActive: j['stepUpActive'] == true);
}

class LostResult {
  const LostResult({required this.sessionsEnded, required this.credentialChangeRecommended});
  final int sessionsEnded;
  final bool credentialChangeRecommended;
  factory LostResult.fromJson(Map<String, dynamic> j) => LostResult(sessionsEnded: (j['sessionsEnded'] as num?)?.toInt() ?? 0, credentialChangeRecommended: j['credentialChangeRecommended'] == true);
}
