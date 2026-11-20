/// Every failure the app can show, as a closed set. Messages come from the SACCO's API and
/// never contain secrets (the API guarantees it); the app adds nothing from requests.
sealed class ApiException implements Exception {
  const ApiException(this.message);
  final String message;
  @override
  String toString() => '$runtimeType($message)';
}

/// No connection, timeout or the server could not be reached.
class NetworkFailure extends ApiException {
  const NetworkFailure([super.message = 'No connection to your SACCO. Check your internet and try again.']);
}

/// The connection was refused because the server's certificate is not trusted. Never bypassed.
class TlsFailure extends ApiException {
  const TlsFailure([super.message = 'A secure connection to your SACCO could not be made.']);
}

/// 401: wrong credentials, an expired or revoked session, or a refused proof.
class UnauthenticatedFailure extends ApiException {
  const UnauthenticatedFailure([super.message = 'Invalid credentials']);
}

class ForbiddenFailure extends ApiException {
  const ForbiddenFailure([super.message = 'This is not allowed.']);
}

class NotFoundFailure extends ApiException {
  const NotFoundFailure([super.message = 'Not found.']);
}

/// 400 and 422: a field is not acceptable.
class ValidationFailure extends ApiException {
  const ValidationFailure(super.message);
}

/// 409: for example the device limit is reached or the device is already registered.
class ConflictFailure extends ApiException {
  const ConflictFailure(super.message);
}

/// 429: too many attempts, or a locked sign-in.
class RateLimitedFailure extends ApiException {
  const RateLimitedFailure([super.message = 'Too many attempts. Please wait and try again.']);
}

/// 503: the SACCO has not enabled mobile banking or has no OTP provider.
class UnavailableFailure extends ApiException {
  const UnavailableFailure([super.message = 'Mobile banking is not available from your SACCO right now.']);
}

/// 410: the quote (transaction intent) expired before it was confirmed. Nothing was moved.
class GoneFailure extends ApiException {
  const GoneFailure([super.message = 'This has expired.']);
}

class ServerFailure extends ApiException {
  const ServerFailure([super.message = 'Something went wrong at your SACCO. Please try again later.']);
}

/// The session ended: the refresh token was refused (expired, revoked or replayed). The user
/// must sign in again.
class SessionExpiredFailure extends ApiException {
  const SessionExpiredFailure([super.message = 'Your session has ended. Please sign in again.']);
}
