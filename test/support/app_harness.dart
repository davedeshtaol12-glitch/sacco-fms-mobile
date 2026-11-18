import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:sacco_fms_mobile/app/app.dart';
import 'package:sacco_fms_mobile/app/providers.dart';
import 'package:sacco_fms_mobile/core/config/app_config.dart';
import 'package:sacco_fms_mobile/core/security/secure_store.dart';

import 'fake_native.dart';
import 'fake_sacco.dart';

/// Pumps the whole app against the fake SACCO API on a tall surface so every control is on screen.
Future<ProviderContainer> launchApp(WidgetTester t, FakeSacco server, {AppConfig? config, MemorySecureStore? store, FakeAdapter? adapter, FakeNativePlatform? native, List<Override> extra = const []}) async {
  (native ?? FakeNativePlatform(available: false, level: 'SOFTWARE')).install();
  t.view.physicalSize = const Size(900, 2600);
  t.view.devicePixelRatio = 2.0;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  late ProviderContainer container;
  await t.pumpWidget(ProviderScope(
    retry: noAutomaticRetry,
    overrides: fakeOverrides(server, config: config, store: store, adapter: adapter, extra: extra),
    child: Consumer(builder: (c, ref, _) {
      container = ProviderScope.containerOf(c);
      return const SaccoApp();
    }),
  ));
  await t.pumpAndSettle();
  return container;
}

Future<void> typeInto(WidgetTester t, String label, String text) => t.enterText(find.widgetWithText(TextFormField, label), text);

/// Enrols and signs in through the real screens; leaves the app on the signed-in shell.
Future<ProviderContainer> launchSignedIn(WidgetTester t, FakeSacco server, {AppConfig? config, MemorySecureStore? store, FakeAdapter? adapter, FakeNativePlatform? native, List<Override> extra = const []}) async {
  final c = await launchApp(t, server, config: config, store: store, adapter: adapter, native: native, extra: extra);
  await t.tap(find.text('Enrol as a member'));
  await t.pumpAndSettle();
  await typeInto(t, 'Member number', 'M-0001');
  await typeInto(t, 'Phone number', '0911223344');
  await t.tap(find.text('Send code'));
  await t.pumpAndSettle();
  await t.enterText(find.byType(TextFormField), '123456');
  await t.tap(find.text('Verify'));
  await t.pumpAndSettle();
  await typeInto(t, 'Credential', 'Sunrise-4829');
  await typeInto(t, 'Repeat credential', 'Sunrise-4829');
  await t.tap(find.text('Finish enrolment'));
  await t.pumpAndSettle();
  await t.tap(find.text('Sign in'));
  await t.pumpAndSettle();
  await typeInto(t, 'Member number', 'M-0001');
  await typeInto(t, 'Credential (PIN or password)', 'Sunrise-4829');
  await t.tap(find.widgetWithText(FilledButton, 'Sign in'));
  await t.pumpAndSettle();
  return c;
}

Future<void> openTab(WidgetTester t, String label) async {
  await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
  await t.pumpAndSettle();
}
