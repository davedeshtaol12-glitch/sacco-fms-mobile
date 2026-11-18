import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/security/local_unlock.dart';
import '../../core/ui/theme.dart';
import '../../core/ui/widgets.dart';
import '../../l10n/app_localizations.dart';
import '../auth/presentation/auth_controller.dart';

final localAuthenticatorProvider = Provider<LocalAuthenticator>((ref) => PlatformLocalAuthenticator());

class LockState {
  const LockState({this.locked = false, this.checking = false, this.unavailable = false, this.failed = false});
  final bool locked, checking, unavailable, failed;
  LockState copyWith({bool? locked, bool? checking, bool? unavailable, bool? failed}) => LockState(locked: locked ?? this.locked, checking: checking ?? this.checking, unavailable: unavailable ?? this.unavailable, failed: failed ?? this.failed);
}

/// Locks the signed-in app after a period without touches or after the app was in the background that
/// long, and unlocks it with the phone's own biometrics or screen lock. The period comes from the SACCO's
/// installation file (`security.inactivityLockSeconds`). If the SACCO turns local unlock off, the same
/// period ends the session instead.
///
/// Local unlock opens the screen on this phone. It never authorises a banking action and is not a
/// substitute for the device-key signature and the credential the SACCO requires for transactions.
class AppLockController extends Notifier<LockState> {
  Timer? _timer;
  DateTime? _pausedAt;
  DateTime Function() now = DateTime.now;

  @override
  LockState build() {
    ref.onDispose(() => _timer?.cancel());
    ref.listen<AuthState>(authControllerProvider, (_, s) {
      if (s is SignedIn) {
        _restart();
      } else {
        _timer?.cancel();
        _pausedAt = null;
        state = const LockState();
      }
    });
    return const LockState();
  }

  Duration get _timeout => Duration(seconds: ref.read(appConfigProvider).security.inactivityLockSeconds);
  bool get _signedIn => ref.read(authControllerProvider) is SignedIn;

  void _restart() {
    _timer?.cancel();
    if (_signedIn && !state.locked) _timer = Timer(_timeout, _expire);
  }

  /// Any touch resets the inactivity period.
  void touch() {
    if (_signedIn && !state.locked) _restart();
  }

  void _expire() {
    if (!_signedIn || state.locked) return;
    if (!ref.read(appConfigProvider).security.localUnlock) {
      ref.read(authControllerProvider.notifier).signOut();
      return;
    }
    _timer?.cancel();
    state = const LockState(locked: true);
  }

  void backgrounded() {
    // The OS reports inactive, hidden and paused one after the other (and the reverse on return): the first one counts.
    if (_signedIn && !state.locked) _pausedAt ??= now();
  }

  void foregrounded() {
    final at = _pausedAt;
    _pausedAt = null;
    if (!_signedIn || state.locked) return;
    if (at != null && now().difference(at) >= _timeout) {
      _expire();
    } else {
      _restart();
    }
  }

  Future<void> unlock(String reason) async {
    if (!state.locked || state.checking) return;
    state = state.copyWith(checking: true, failed: false);
    final r = await ref.read(localAuthenticatorProvider).authenticate(reason);
    switch (r) {
      case UnlockResult.success:
        state = const LockState();
        _restart();
      case UnlockResult.failed:
        state = state.copyWith(checking: false, failed: true);
      case UnlockResult.unavailable:
        state = state.copyWith(checking: false, unavailable: true);
    }
  }
}

final appLockProvider = NotifierProvider<AppLockController, LockState>(AppLockController.new);

/// Wraps the whole app: sees every touch, watches the app lifecycle and covers the screen when locked.
class AppLockHost extends ConsumerStatefulWidget {
  const AppLockHost({super.key, required this.child});
  final Widget child;
  @override
  ConsumerState<AppLockHost> createState() => _HostState();
}

class _HostState extends ConsumerState<AppLockHost> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    final c = ref.read(appLockProvider.notifier);
    if (s == AppLifecycleState.paused || s == AppLifecycleState.hidden) {
      c.backgrounded();
    } else if (s == AppLifecycleState.resumed) {
      c.foregrounded();
    }
  }

  @override
  Widget build(BuildContext context) {
    final lock = ref.watch(appLockProvider);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => ref.read(appLockProvider.notifier).touch(),
      onPointerMove: (_) => ref.read(appLockProvider.notifier).touch(),
      child: Stack(children: [
        ExcludeSemantics(excluding: lock.locked, child: widget.child),
        if (lock.locked) const Positioned.fill(child: LockScreen()),
      ]),
    );
  }
}

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});
  @override
  ConsumerState<LockScreen> createState() => _LockState();
}

class _LockState extends ConsumerState<LockScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _unlock();
    });
  }

  void _unlock() => ref.read(appLockProvider.notifier).unlock(AppLocalizations.of(context).unlockReason);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), lock = ref.watch(appLockProvider), b = ref.watch(appConfigProvider).branding;
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: Spacing.page,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              BrandMark(branding: b, size: 72),
              const SizedBox(height: Spacing.md),
              Semantics(header: true, child: Text(l.lockTitle, style: Theme.of(context).textTheme.headlineSmall)),
              const SizedBox(height: Spacing.sm),
              Text(lock.unavailable ? l.lockUnavailable : l.lockMessage, textAlign: TextAlign.center),
              if (lock.failed) ...[const SizedBox(height: Spacing.md), InlineBanner(message: l.unlockFailed)],
              const SizedBox(height: Spacing.lg),
              if (!lock.unavailable) BusyButton(label: l.unlock, busy: lock.checking, onPressed: _unlock),
              const SizedBox(height: Spacing.sm),
              OutlinedButton(onPressed: () => ref.read(authControllerProvider.notifier).signOut(), child: Text(l.signOut)),
            ]),
          ),
        ),
      ),
    );
  }
}
