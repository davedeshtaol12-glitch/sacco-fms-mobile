import 'package:local_auth/local_auth.dart';

enum UnlockResult { success, failed, unavailable }

/// The phone's own unlock (fingerprint, face or the screen lock PIN, pattern or password). This only
/// opens the app on this phone after it locked. It is **not** an authorisation of any banking action: the
/// SACCO still requires the device-key signature and the member's credential for every transaction.
abstract class LocalAuthenticator {
  /// True when the phone has a screen lock or biometrics the app can use.
  Future<bool> isAvailable();
  Future<UnlockResult> authenticate(String reason);
}

class PlatformLocalAuthenticator implements LocalAuthenticator {
  PlatformLocalAuthenticator([LocalAuthentication? auth]) : _auth = auth ?? LocalAuthentication();
  final LocalAuthentication _auth;

  @override
  Future<bool> isAvailable() async {
    try {
      return await _auth.isDeviceSupported();
    } on Object {
      return false;
    }
  }

  @override
  Future<UnlockResult> authenticate(String reason) async {
    try {
      if (!await _auth.isDeviceSupported()) return UnlockResult.unavailable;
      final ok = await _auth.authenticate(localizedReason: reason, persistAcrossBackgrounding: true);
      return ok ? UnlockResult.success : UnlockResult.failed;
    } on Object {
      return UnlockResult.failed;
    }
  }
}
