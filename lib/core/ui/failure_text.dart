import '../../l10n/app_localizations.dart';
import '../network/api_exception.dart';

/// Words for a failure in the member's language.
///
/// * Messages the app itself produces (no connection, a session that ended, ...) are translated by failure type.
/// * Messages that come from the SACCO's API are translated when they start with a code the app knows (the transfer and attestation codes below, or a known refusal);
///   any other server message is shown exactly as the SACCO sent it (the API's text is English; this is recorded as an open item in docs/MOBILE_RELEASE_READINESS.md).
String failureText(AppLocalizations l, Object e) {
  if (e is! ApiException) return l.errorGeneric;
  final server = serverText(l, e.message);
  if (server != null) return server;
  return switch (e) {
    NetworkFailure() => _same(e, const NetworkFailure()) ? l.failNetwork : e.message,
    TlsFailure() => _same(e, const TlsFailure()) ? l.failTls : e.message,
    UnauthenticatedFailure() => _same(e, const UnauthenticatedFailure()) ? l.failUnauthenticated : e.message,
    ForbiddenFailure() => _same(e, const ForbiddenFailure()) ? l.failForbidden : e.message,
    NotFoundFailure() => _same(e, const NotFoundFailure()) ? l.failNotFound : e.message,
    ValidationFailure() => e.message.isEmpty ? l.failValidation : e.message,
    ConflictFailure() => _same(e, const ConflictFailure('')) || e.message.startsWith('This conflicts with') ? l.failConflict : e.message,
    RateLimitedFailure() => _same(e, const RateLimitedFailure()) ? l.failRateLimited : e.message,
    UnavailableFailure() => _same(e, const UnavailableFailure()) ? l.failUnavailable : e.message,
    GoneFailure() => _same(e, const GoneFailure()) ? l.failGone : e.message,
    ServerFailure() => _same(e, const ServerFailure()) ? l.failServer : e.message,
    SessionExpiredFailure() => _same(e, const SessionExpiredFailure()) ? l.failSessionExpired : e.message,
  };
}

bool _same(ApiException a, ApiException defaults) => a.message == defaults.message;

/// The translation of a server message that carries a code the app knows, or null.
String? serverText(AppLocalizations l, String m) {
  if (m.startsWith('KEY_NOT_ATTESTED')) return l.srvKeyNotAttested;
  if (m.startsWith('KEY_NOT_HARDWARE_PROTECTED')) return l.srvKeyNotHardware;
  if (m.startsWith('ATTESTATION_EXPIRED')) return l.srvAttestationExpired;
  if (m.startsWith('ATTESTATION_REVOKED')) return l.srvAttestationRevoked;
  if (m.startsWith('ATTESTATION_REJECTED')) return l.srvAttestationRejected;
  if (m.startsWith('ATTESTATION_APP')) return l.srvAttestationApp;
  if (m.startsWith('IOS_NOT_SUPPORTED')) return l.srvIos;
  if (m.startsWith('CHARGES_CHANGED')) return l.srvChargesChanged;
  if (m.startsWith('QUOTE_OUTDATED')) return l.srvQuoteOutdated;
  if (m.startsWith('STEP_UP_REQUIRED')) return l.srvStepUp;
  if (m.startsWith('Insufficient funds')) return l.srvInsufficient;
  if (m.contains('daily mobile transfer limit')) return l.srvDailyLimit;
  return null;
}
