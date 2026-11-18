import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/ui/theme.dart';
import 'providers.dart';
import 'router.dart';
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
      routerConfig: ref.watch(routerProvider),
    );
  }
}
