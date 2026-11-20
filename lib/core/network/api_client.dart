import 'dart:async';

import 'package:dio/dio.dart';

import '../security/session_store.dart';
import 'api_exception.dart';

/// The paths of docs/MOBILE_API.md Part 1. Nothing here is invented.
class Endpoints {
  const Endpoints._();
  static const base = '/api/v1/mobile';
  static const pub = '$base/public';
  static const enrollStart = '$pub/enroll/start';
  static const enrollVerify = '$pub/enroll/verify';
  static const enrollComplete = '$pub/enroll/complete';
  static const loginChallenge = '$pub/login/challenge';
  static const login = '$pub/login';
  static const refresh = '$pub/refresh';
  static const recoveryStart = '$pub/recovery/start';
  static const recoveryVerify = '$pub/recovery/verify';
  static const recoveryComplete = '$pub/recovery/complete';
  static const deviceStart = '$pub/devices/start';
  static const deviceVerify = '$pub/devices/verify';
  static const deviceComplete = '$pub/devices/complete';
  static const me = '$base/me';
  static const session = '$base/session';
  static const devices = '$base/devices';
  static const logout = '$base/logout';
  static const revokeAll = '$base/sessions/revoke-all';
  static const credentialChange = '$base/credential/change';
  static String reportLost(String id) => '$base/devices/$id/report-lost';
  static String device(String id) => '$base/devices/$id';
}

/// HTTP for the SACCO's own API. TLS verification is Dio's default and is never relaxed (there
/// is deliberately no certificate callback anywhere in this app). Bodies, tokens and codes are
/// never logged. An authenticated call that gets 401 refreshes the session once (single flight,
/// refresh tokens rotate) and retries; if the refresh is refused the session is over.
class ApiClient {
  ApiClient({required Uri baseUrl, required this.sessions, Dio? dio, this.onSessionExpired})
      : _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = baseUrl.toString().replaceAll(RegExp(r'/+$'), '')
      ..connectTimeout = const Duration(seconds: 15)
      ..receiveTimeout = const Duration(seconds: 30)
      ..sendTimeout = const Duration(seconds: 30)
      ..followRedirects = false // a redirect must never carry the bearer token elsewhere
      ..headers = {'accept': 'application/json'}
      ..validateStatus = (s) => s != null && s >= 200 && s < 300;
  }

  final Dio _dio;
  final SessionStore sessions;

  /// Called once when the session can no longer be refreshed.
  final void Function()? onSessionExpired;

  Future<void>? _refreshing;

  Future<dynamic> post(String path, [Object? body]) => _send('POST', path, body: body, auth: false);
  Future<dynamic> get(String path, {bool auth = true}) => _send('GET', path, auth: auth);
  Future<dynamic> authedPost(String path, [Object? body]) => _send('POST', path, body: body, auth: true);
  /// An authenticated POST that is **never** repeated by the client: a 401 is returned as it is, without refreshing the session and sending the same body again. For calls that must not be sent twice
  /// by the app itself (a money-moving confirmation: a retry could count a wrong credential twice, or hide an ambiguous outcome). The caller decides what to do next.
  Future<dynamic> authedPostOnce(String path, [Object? body]) => _once('POST', path, body, true);
  Future<dynamic> authedDelete(String path) => _send('DELETE', path, auth: true);

  Future<dynamic> _send(String method, String path, {Object? body, required bool auth}) async {
    try {
      return await _once(method, path, body, auth);
    } on UnauthenticatedFailure {
      if (!auth) rethrow;
      await _refreshSession();
      return await _once(method, path, body, auth);
    }
  }

  Future<dynamic> _once(String method, String path, Object? body, bool auth) async {
    final headers = <String, dynamic>{};
    if (auth) {
      final t = sessions.accessToken;
      if (t == null) throw const UnauthenticatedFailure('Not signed in');
      headers['authorization'] = 'Bearer $t';
    }
    try {
      final r = await _dio.request<dynamic>(path, data: body, options: Options(method: method, headers: headers, contentType: body == null ? null : Headers.jsonContentType));
      return r.data;
    } on DioException catch (e) {
      throw mapError(e);
    }
  }

  Future<void> _refreshSession() {
    return _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
  }

  Future<void> _doRefresh() async {
    final token = await sessions.refreshToken();
    if (token == null) {
      await _expire();
      throw const SessionExpiredFailure();
    }
    try {
      final j = await _once('POST', Endpoints.refresh, {'refreshToken': token}, false) as Map<String, dynamic>;
      await sessions.save(accessToken: j['accessToken'] as String, refreshToken: j['refreshToken'] as String, memberNumber: j['memberNumber'] as String?);
    } on UnauthenticatedFailure {
      await _expire(); // expired, revoked or replayed: the server has ended the session
      throw const SessionExpiredFailure();
    } on ForbiddenFailure {
      await _expire();
      throw const SessionExpiredFailure();
    }
    // Network failures and server errors leave the stored token alone: the session may still be valid.
  }

  Future<void> _expire() async {
    await sessions.clearSession();
    onSessionExpired?.call();
  }

  /// Turns a transport or HTTP error into one of the app's failures.
  static ApiException mapError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return const NetworkFailure();
      case DioExceptionType.badCertificate:
        return const TlsFailure();
      case DioExceptionType.cancel:
        return const NetworkFailure('The request was cancelled.');
      case DioExceptionType.badResponse:
      case DioExceptionType.unknown:
        break;
    }
    final status = e.response?.statusCode;
    if (status == null) {
      final inner = e.error;
      if (inner != null && inner.toString().contains('CERTIFICATE')) return const TlsFailure();
      return const NetworkFailure();
    }
    final data = e.response?.data;
    String? msg;
    if (data is Map) msg = (data['message'] ?? data['error']) as String?;
    switch (status) {
      case 400:
      case 422:
        return ValidationFailure(msg ?? 'Please check what you entered.');
      case 401:
        return UnauthenticatedFailure(msg ?? 'Invalid credentials');
      case 403:
        return ForbiddenFailure(msg ?? 'This is not allowed.');
      case 404:
        return NotFoundFailure(msg ?? 'Not found.');
      case 409:
        return ConflictFailure(msg ?? 'This conflicts with something already on record.');
      case 410:
        return GoneFailure(msg ?? 'This has expired.');
      case 429:
        return RateLimitedFailure(msg ?? 'Too many attempts. Please wait and try again.');
      case 503:
        return const UnavailableFailure();
      default:
        return const ServerFailure();
    }
  }
}
