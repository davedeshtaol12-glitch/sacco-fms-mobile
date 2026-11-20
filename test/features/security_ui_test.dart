import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sacco_fms_mobile/core/config/app_config.dart';
import 'package:sacco_fms_mobile/core/security/local_unlock.dart';
import 'package:sacco_fms_mobile/features/auth/presentation/auth_controller.dart';
import 'package:sacco_fms_mobile/features/lock/app_lock.dart';

import '../support/app_harness.dart';
import '../support/fake_native.dart';
import '../support/fake_sacco.dart';

class FakeAuthenticator implements LocalAuthenticator {
  UnlockResult result = UnlockResult.success;
  int prompts = 0;
  @override
  Future<bool> isAvailable() async => result != UnlockResult.unavailable;
  @override
  Future<UnlockResult> authenticate(String reason) async {
    prompts++;
    return result;
  }
}

void main() {
  setUpAll(() async => initializeDateFormatting('en'));

  Future<void> lifecycle(WidgetTester t, List<AppLifecycleState> path) async {
    for (final s in path) {
      t.binding.handleAppLifecycleStateChanged(s);
      await t.pump();
    }
  }

  const away = [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused];
  const back = [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed];

  group('security configuration', () {
    test('defaults, limits and types', () {
      expect(const SecurityConfig().inactivityLockSeconds, 120);
      expect(const SecurityConfig().localUnlock, isTrue);
      expect(SecurityConfig.fromJson(null).inactivityLockSeconds, 120);
      expect(SecurityConfig.fromJson({'inactivityLockSeconds': 45, 'localUnlock': false}).localUnlock, isFalse);
      for (final bad in [{'inactivityLockSeconds': 5}, {'inactivityLockSeconds': 99999}, {'inactivityLockSeconds': '60'}, {'localUnlock': 'yes'}, 7]) {
        expect(() => SecurityConfig.fromJson(bad), throwsA(isA<ConfigException>()), reason: '$bad');
      }
    });
  });

  group('inactivity lock', () {
    testWidgets('the app locks after the configured time without a touch and unlocks with the phone\'s own unlock', (t) async {
      final auth = FakeAuthenticator();
      final s = FakeSacco();
      final adapter = FakeAdapter(s.handle);
      await launchSignedIn(t, s, adapter: adapter, config: testConfig(security: const SecurityConfig(inactivityLockSeconds: 30)), extra: [localAuthenticatorProvider.overrideWithValue(auth)]);
      expect(find.text('Hello, Amina Test'), findsOneWidget);
      expect(find.text('Locked'), findsNothing);
      await t.pump(const Duration(seconds: 29));
      expect(find.text('Locked'), findsNothing);
      auth.result = UnlockResult.failed;
      await t.pump(const Duration(seconds: 2));
      await t.pump();
      expect(find.text('Locked'), findsOneWidget);
      expect(auth.prompts, 1, reason: 'the phone\'s unlock is offered at once');
      expect(find.text('The phone did not unlock the app. Try again.'), findsOneWidget);
      expect(find.text('Hello, Amina Test').hitTestable(), findsNothing, reason: 'the content is covered');
      final before = adapter.requests.length;
      auth.result = UnlockResult.success;
      await t.tap(find.widgetWithText(FilledButton, 'Unlock'));
      await t.pumpAndSettle();
      expect(find.text('Locked'), findsNothing);
      expect(find.text('Hello, Amina Test'), findsOneWidget);
      expect(adapter.requests.where((r) => r.path.contains('transfer') || r.path.contains('confirm')).length, 0, reason: 'unlocking is local: it authorises nothing');
      expect(adapter.requests.length, before, reason: 'unlocking calls no API');
    });

    testWidgets('a touch restarts the period', (t) async {
      final s = FakeSacco();
      await launchSignedIn(t, s, config: testConfig(security: const SecurityConfig(inactivityLockSeconds: 30)), extra: [localAuthenticatorProvider.overrideWithValue(FakeAuthenticator())]);
      await t.pump(const Duration(seconds: 20));
      await t.tapAt(const Offset(200, 600));
      await t.pump(const Duration(seconds: 20));
      expect(find.text('Locked'), findsNothing);
      await t.pump(const Duration(seconds: 11));
      expect(find.text('Locked'), findsOneWidget);
    });

    testWidgets('time spent in the background counts: back after the period it is locked, back sooner it is not', (t) async {
      final s = FakeSacco();
      final c = await launchSignedIn(t, s, config: testConfig(security: const SecurityConfig(inactivityLockSeconds: 60)), extra: [localAuthenticatorProvider.overrideWithValue(FakeAuthenticator()..result = UnlockResult.failed)]);
      var clock = DateTime(2026, 11, 18, 10);
      c.read(appLockProvider.notifier).now = () => clock;
      await lifecycle(t, away);
      clock = clock.add(const Duration(seconds: 20));
      await lifecycle(t, back);
      expect(find.text('Locked'), findsNothing);
      await lifecycle(t, away);
      clock = clock.add(const Duration(seconds: 61));
      await lifecycle(t, back);
      await t.pump();
      expect(find.text('Locked'), findsOneWidget);
    });

    testWidgets('a phone with no screen lock or biometrics cannot unlock: it offers sign-out only, and the member signs in again with the credential', (t) async {
      final auth = FakeAuthenticator()..result = UnlockResult.unavailable;
      final s = FakeSacco();
      final c = await launchSignedIn(t, s, config: testConfig(security: const SecurityConfig(inactivityLockSeconds: 30)), extra: [localAuthenticatorProvider.overrideWithValue(auth)]);
      await t.pump(const Duration(seconds: 31));
      await t.pump();
      expect(find.text('Locked'), findsOneWidget);
      expect(find.textContaining('no screen lock or biometrics'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Unlock'), findsNothing);
      await t.tap(find.widgetWithText(OutlinedButton, 'Sign out'));
      await t.pumpAndSettle();
      expect(c.read(authControllerProvider), isA<SignedOut>());
      expect(find.text('Locked'), findsNothing, reason: 'the lock is gone with the session');
      expect(s.sessionEnded, isTrue);
    });

    testWidgets('when the SACCO turns local unlock off the same period ends the session instead', (t) async {
      final s = FakeSacco();
      final c = await launchSignedIn(t, s, config: testConfig(security: const SecurityConfig(inactivityLockSeconds: 30, localUnlock: false)));
      await t.pump(const Duration(seconds: 31));
      await t.pumpAndSettle();
      expect(c.read(authControllerProvider), isA<SignedOut>());
      expect(s.sessionEnded, isTrue);
      expect(find.text('Locked'), findsNothing);
    });

    testWidgets('nothing locks while nobody is signed in', (t) async {
      final s = FakeSacco();
      await launchApp(t, s, config: testConfig(security: const SecurityConfig(inactivityLockSeconds: 30)));
      await t.pump(const Duration(minutes: 10));
      expect(find.text('Locked'), findsNothing);
      expect(find.text('Sign in'), findsOneWidget);
    });
  });

  group('hardware key upgrade screens', () {
    Future<void> openProfile(WidgetTester t) async {
      await openTab(t, 'Profile');
      await t.scrollUntilVisible(find.text('Phone key protection'), 200);
      await t.drag(find.byType(ListView).first, const Offset(0, -200));
      await t.pumpAndSettle();
    }

    testWidgets('a software-key phone is told so, offered the upgrade when the platform can do it, and ends with a hardware key', (t) async {
      final native = FakeNativePlatform(available: false, level: 'SOFTWARE');
      final s = FakeSacco();
      await launchSignedIn(t, s, native: native);
      expect(s.registeredLevel, 'SOFTWARE');
      native
        ..available = true
        ..level = 'STRONGBOX';
      await openProfile(t);
      expect(find.textContaining('Software key'), findsOneWidget);
      expect(find.textContaining('money transfers are not allowed'), findsOneWidget);
      expect(find.text('Protect this phone with secure hardware'), findsOneWidget);
      await t.ensureVisible(find.widgetWithText(FilledButton, 'Protect this phone with secure hardware'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, 'Protect this phone with secure hardware'));
      await t.pumpAndSettle();
      expect(find.text('Move to a hardware-protected key'), findsOneWidget);
      await t.enterText(find.widgetWithText(TextFormField, 'Credential (PIN or password)'), 'Sunrise-4829');
      await t.tap(find.text('Send code'));
      await t.pumpAndSettle();
      await t.enterText(find.widgetWithText(TextFormField, 'One-time code'), '123456');
      await t.tap(find.text('Finish'));
      await t.pumpAndSettle();
      expect(find.text('This phone now uses a hardware-protected key.'), findsOneWidget);
      expect(s.registeredLevel, 'STRONGBOX');
      await t.tap(find.widgetWithText(FilledButton, 'Finish'));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.text('Phone key protection'), 200);
      expect(find.textContaining('Hardware-backed key (StrongBox)'), findsOneWidget);
      expect(find.text('Protect this phone with secure hardware'), findsNothing);
      expect(find.textContaining('Reported by the app, not verified by your SACCO'), findsOneWidget);
    });

    testWidgets('where the platform has no secure hardware no upgrade is offered, and the phone is honest about it', (t) async {
      final s = FakeSacco();
      await launchSignedIn(t, s, native: FakeNativePlatform(available: false, level: 'SOFTWARE'));
      await openProfile(t);
      expect(find.textContaining('Software key'), findsOneWidget);
      expect(find.text('Protect this phone with secure hardware'), findsNothing);
    });

    testWidgets('a fresh install on a phone with secure hardware registers a hardware key straight away and reports it', (t) async {
      final native = FakeNativePlatform(level: 'TEE');
      final s = FakeSacco()..verifiesAttestation = true;
      await launchSignedIn(t, s, native: native);
      expect(s.registeredLevel, 'TEE');
      await openProfile(t);
      expect(find.textContaining('Hardware-backed key (secure hardware)'), findsOneWidget);
      expect(find.textContaining("verified that this phone's key is protected by secure hardware"), findsOneWidget);
      expect(s.attestationStatus, 'VERIFIED');
      expect(native.calls, contains('sign'));
    });

    testWidgets('a hardware key the server did not verify is shown as a claim, never as protected, and transfers are said to be unavailable', (t) async {
      final native = FakeNativePlatform(level: 'TEE');
      final s = FakeSacco(); // does not verify attestation
      await launchSignedIn(t, s, native: native);
      expect(s.registeredLevel, 'TEE');
      expect(s.registeredChain, isNotNull, reason: 'the app did send the platform attestation');
      await openProfile(t);
      expect(find.textContaining('Hardware-backed key (secure hardware)'), findsOneWidget);
      expect(find.textContaining('has not verified it'), findsOneWidget);
      expect(find.textContaining('Reported by the app, not verified'), findsOneWidget);
      expect(find.textContaining('verified that this phone'), findsNothing);
    });
  });
}
