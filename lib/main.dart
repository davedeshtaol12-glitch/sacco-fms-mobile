import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'core/config/app_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppConfig config;
  try {
    config = await AppConfig.load();
  } on Object catch (e) {
    // A bad or missing installation file is a build error, not something to run around.
    runApp(MaterialApp(home: Scaffold(body: SafeArea(child: Padding(padding: const EdgeInsets.all(24), child: Text('This app is not configured correctly: ${e is ConfigException ? e.message : 'installation file missing'}'))))));
    return;
  }
  runApp(ProviderScope(retry: noAutomaticRetry, overrides: [appConfigProvider.overrideWithValue(config)], child: const SaccoApp()));
}
