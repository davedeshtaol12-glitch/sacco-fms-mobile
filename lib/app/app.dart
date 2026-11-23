import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/ui/theme.dart';
import '../l10n/app_localizations.dart';
import 'providers.dart';
import 'router.dart';
import '../features/lock/app_lock.dart';
import '../features/auth/presentation/auth_controller.dart';

/// The member app for one SACCO installation: its name, colors and API come from [AppConfig].
class SaccoApp extends ConsumerStatefulWidget {
  const SaccoApp({super.key});
  @override
  ConsumerState<SaccoApp> createState() => _SaccoAppState();
}

class _SaccoAppState extends ConsumerState<SaccoApp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(authControllerProvider.notifier).boot());
  }

  @override
  Widget build(BuildContext context) {
    final b = ref.watch(appConfigProvider).branding;
    return MaterialApp.router(
      title: b.name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(b),
      darkTheme: AppTheme.build(b, brightness: Brightness.dark),
      locale: ref.watch(localeControllerProvider),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => AppLockHost(child: child ?? const SizedBox()),
      localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
      supportedLocales: AppLocalizations.supportedLocales,
      // The phone's language when the app has it, otherwise the SACCO's default (today: English).
      localeResolutionCallback: (device, supported) {
        for (final s in supported) {
          if (device != null && s.languageCode == device.languageCode) return s;
        }
        return Locale(ref.read(appConfigProvider).defaultLocale);
      },
    );
  }
}
