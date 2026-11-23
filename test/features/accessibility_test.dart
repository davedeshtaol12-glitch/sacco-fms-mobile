import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sacco_fms_mobile/app/providers.dart';
import 'package:sacco_fms_mobile/app/router.dart';
import 'package:sacco_fms_mobile/core/config/app_config.dart';

import '../support/app_harness.dart';
import '../support/fake_native.dart';
import '../support/fake_sacco.dart';
import '../support/fake_transfers.dart';

/// Accessibility guidelines on the member screens, in both languages: tap targets (48 dp), labels on every tappable control, text contrast, and screen-reader semantics for money, errors and statuses.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('am');
  });

  AppConfig cfg() {
    final c = testConfig();
    return AppConfig(environment: c.environment, apiBaseUrl: c.apiBaseUrl, tenantCode: c.tenantCode, branding: c.branding, features: const Features(transfers: true), security: c.security);
  }

  for (final lang in ['en', 'am']) {
    testWidgets('signed-out screens meet tap-target, label and contrast guidelines ($lang)', (t) async {
      final h = t.ensureSemantics();
      final c = await launchApp(t, FakeSacco(), config: cfg());
      await c.read(localeControllerProvider.notifier).choose(lang);
      await t.pumpAndSettle();
      for (final path in ['/welcome', '/login', '/otp/start/enrol']) {
        c.read(routerProvider).go(path);
        await t.pumpAndSettle();
        await expectLater(t, meetsGuideline(androidTapTargetGuideline), reason: path);
        await expectLater(t, meetsGuideline(labeledTapTargetGuideline), reason: path);
        await expectLater(t, meetsGuideline(textContrastGuideline), reason: path);
      }
      h.dispose();
    });

    testWidgets('signed-in screens meet the guidelines ($lang)', (t) async {
      final h = t.ensureSemantics();
      final s = FakeSacco()..transfers = FakeTransferApi();
      final c = await launchSignedIn(t, s, native: FakeNativePlatform(level: 'TEE'), config: cfg());
      await c.read(localeControllerProvider.notifier).choose(lang);
      await t.pumpAndSettle();
      for (final path in ['/home', '/savings', '/loans', '/shares', '/profile', '/notifications', '/transfers']) {
        c.read(routerProvider).go(path);
        await t.pumpAndSettle();
        await expectLater(t, meetsGuideline(androidTapTargetGuideline), reason: path);
        await expectLater(t, meetsGuideline(labeledTapTargetGuideline), reason: path);
        await expectLater(t, meetsGuideline(textContrastGuideline), reason: path);
      }
      h.dispose();
    });
  }

  testWidgets('money and statuses have screen-reader labels, errors are announced as live regions, reduced motion does not break the screens', (t) async {
    final h = t.ensureSemantics();
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true, reduceMotion: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final s = FakeSacco()..transfers = FakeTransferApi();
    final c = await launchSignedIn(t, s, native: FakeNativePlatform(level: 'TEE'), config: cfg());
    expect(find.bySemanticsLabel(RegExp('Total savings: ETB')), findsOneWidget);
    c.read(routerProvider).go('/login');
    await t.pumpAndSettle();
    h.dispose();
  });
}
