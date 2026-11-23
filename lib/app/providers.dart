import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/security/active_device_signer.dart';
import '../core/security/device_key_store.dart';
import '../core/security/native_device_key_store.dart';
import '../core/security/secure_store.dart';
import '../core/security/session_store.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/presentation/auth_controller.dart';

/// Riverpod 3 retries failed providers on its own with a growing delay. Financial screens do not: a
/// failure is shown with a Try again button (or the last data under a notice), so the member decides.
Duration? noAutomaticRetry(int retryCount, Object error) => null;

/// Overridden in main() with the loaded installation configuration.
final appConfigProvider = Provider<AppConfig>((ref) => throw StateError('appConfigProvider must be overridden'));

final secureStoreProvider = Provider<SecureStore>((ref) => PlatformSecureStore());
final sessionStoreProvider = Provider<SessionStore>((ref) => SessionStore(ref.watch(secureStoreProvider)));

String platformName([TargetPlatform? p]) => switch (p ?? defaultTargetPlatform) { TargetPlatform.android => 'ANDROID', TargetPlatform.iOS => 'IOS', _ => 'OTHER' };

/// The one device-key object of this installation: hardware-backed where the phone has secure hardware,
/// the legacy software key for installations registered before Phase 7E-3A, software where there is none.
final activeSignerProvider = Provider<ActiveDeviceSigner>((ref) {
  final store = ref.watch(secureStoreProvider);
  final prefix = platformName().toLowerCase();
  return ActiveDeviceSigner(store, software: DeviceKeyStore(store, platformPrefix: prefix), native: NativeDeviceKeyStore(store, platformPrefix: prefix));
});
final deviceKeyStoreProvider = Provider<DeviceSigner>((ref) => ref.watch(activeSignerProvider));

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(
      baseUrl: ref.watch(appConfigProvider).apiBaseUrl,
      sessions: ref.watch(sessionStoreProvider),
      onSessionExpired: () => ref.read(authControllerProvider.notifier).sessionExpired(),
    ));

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository(
      api: ref.watch(apiClientProvider),
      keys: ref.watch(deviceKeyStoreProvider),
      sessions: ref.watch(sessionStoreProvider),
      tenantCode: ref.watch(appConfigProvider).tenantCode,
      platform: platformName(),
    ));

/// Bumped whenever the signed-in member changes or the session ends (sign-in, sign-out, expiry, device
/// removal). Every financial provider watches it, so cached financial data of one member can never
/// be shown to the next sign-in and is dropped when the session ends.
class DataEpoch extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

final dataEpochProvider = NotifierProvider<DataEpoch, int>(DataEpoch.new);

/// The member's own choice of language (null = follow the phone, falling back to the SACCO's default). It is a preference, not a secret; it is kept next to the other app state
/// and survives sign-out, so the sign-in screens speak the member's language.
class LocaleController extends Notifier<Locale?> {
  static const _key = 'ui.locale';
  static const supported = ['en', 'am'];

  @override
  Locale? build() {
    Future.microtask(_load);
    return null;
  }

  Future<void> _load() async {
    try {
      final v = await ref.read(secureStoreProvider).read(_key);
      if (v != null && supported.contains(v)) state = Locale(v);
    } catch (_) {
      // an unreadable preference means "follow the phone"
    }
  }

  /// [code] is `en`, `am` or null for the phone's language.
  Future<void> choose(String? code) async {
    state = code == null ? null : Locale(code);
    try {
      if (code == null) {
        await ref.read(secureStoreProvider).delete(_key);
      } else {
        await ref.read(secureStoreProvider).write(_key, code);
      }
    } catch (_) {
      // the choice still applies for this run
    }
  }
}

final localeControllerProvider = NotifierProvider<LocaleController, Locale?>(LocaleController.new);
