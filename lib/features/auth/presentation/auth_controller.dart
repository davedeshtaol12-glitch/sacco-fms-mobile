import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/network/api_exception.dart';
import '../data/auth_repository.dart';

enum SignedOutReason { none, loggedOut, sessionExpired, deviceRemoved }

sealed class AuthState {
  const AuthState();
}

class AuthBooting extends AuthState {
  const AuthBooting();
}

/// Starting up could not reach the SACCO while a session was stored: retry, nothing was discarded.
class AuthBootFailed extends AuthState {
  const AuthBootFailed(this.error);
  final ApiException error;
}

class SignedOut extends AuthState {
  const SignedOut([this.reason = SignedOutReason.none]);
  final SignedOutReason reason;
}

class SignedIn extends AuthState {
  const SignedIn(this.memberNumber);
  final String? memberNumber;
}

/// The one place that decides whether the member is signed in. The router follows it.
class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthBooting();

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<void> boot() async {
    state = const AuthBooting();
    try {
      switch (await _repo.restore()) {
        case RestoreOutcome.signedIn:
          _clearData();
          state = SignedIn(await _repo.rememberedMember());
        case RestoreOutcome.noSession:
          state = const SignedOut();
        case RestoreOutcome.expired:
          state = const SignedOut(SignedOutReason.sessionExpired);
      }
    } on NetworkFailure catch (e) {
      state = AuthBootFailed(e);
    } on ApiException {
      state = const SignedOut(SignedOutReason.sessionExpired);
    }
  }

  /// Throws an [ApiException] on refusal; the screen shows it.
  Future<void> signIn(String memberNumber, String credential) async {
    await _repo.login(memberNumber, credential);
    _clearData(); // a different member must never see the previous member's data
    state = SignedIn(memberNumber.trim());
  }

  void _clearData() => ref.read(dataEpochProvider.notifier).bump();

  Future<void> signOut() async {
    await _repo.logout();
    _clearData();
    state = const SignedOut(SignedOutReason.loggedOut);
  }

  /// Called by the API client when the refresh token was refused.
  void sessionExpired() {
    if (state is! SignedIn) return; // already ended: nothing to clear, and no refetch loop
    _clearData();
    state = const SignedOut(SignedOutReason.sessionExpired);
  }

  /// This device was removed or reported lost: nothing about the member remains on it.
  void deviceRemoved() {
    _clearData();
    state = const SignedOut(SignedOutReason.deviceRemoved);
  }

  void ended() {
    _clearData();
    state = const SignedOut(SignedOutReason.loggedOut);
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);
