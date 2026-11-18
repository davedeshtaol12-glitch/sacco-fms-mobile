import 'secure_store.dart';

/// The signed-in session. The refresh token and member number live only in the platform secure
/// store; the short-lived access token is kept in memory and is never written anywhere.
class SessionStore {
  SessionStore(this._store);
  final SecureStore _store;

  static const _kRefresh = 'session.refresh', _kMember = 'session.member';

  String? _accessToken;
  String? get accessToken => _accessToken;

  Future<String?> refreshToken() => _store.read(_kRefresh);
  Future<String?> memberNumber() => _store.read(_kMember);

  Future<void> save({required String accessToken, required String refreshToken, String? memberNumber}) async {
    _accessToken = accessToken;
    await _store.write(_kRefresh, refreshToken);
    if (memberNumber != null) await _store.write(_kMember, memberNumber);
  }

  /// Updates only the access token (kept in memory).
  void setAccessToken(String token) => _accessToken = token;

  /// Ends the session on this device but remembers the member number so the sign-in screen can prefill it.
  Future<void> clearSession() async {
    _accessToken = null;
    await _store.delete(_kRefresh);
  }

  /// Forgets everything about the member (used when the device is revoked or reported lost).
  Future<void> clearAll() async {
    await clearSession();
    await _store.delete(_kMember);
  }
}
