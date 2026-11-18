import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/security/device_key_store.dart';
import '../core/security/secure_store.dart';
import '../core/security/session_store.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/presentation/auth_controller.dart';

/// Overridden in main() with the loaded installation configuration.
final appConfigProvider = Provider<AppConfig>((ref) => throw StateError('appConfigProvider must be overridden'));

final secureStoreProvider = Provider<SecureStore>((ref) => PlatformSecureStore());
final sessionStoreProvider = Provider<SessionStore>((ref) => SessionStore(ref.watch(secureStoreProvider)));

String platformName([TargetPlatform? p]) => switch (p ?? defaultTargetPlatform) { TargetPlatform.android => 'ANDROID', TargetPlatform.iOS => 'IOS', _ => 'OTHER' };

final deviceKeyStoreProvider = Provider<DeviceKeyStore>((ref) => DeviceKeyStore(ref.watch(secureStoreProvider), platformPrefix: platformName().toLowerCase()));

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
