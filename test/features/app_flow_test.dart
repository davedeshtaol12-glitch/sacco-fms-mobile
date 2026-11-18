import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sacco_fms_mobile/app/app.dart';
import 'package:sacco_fms_mobile/app/providers.dart';
import 'package:sacco_fms_mobile/app/router.dart';
import 'package:sacco_fms_mobile/core/config/app_config.dart';
import 'package:sacco_fms_mobile/core/security/device_key_store.dart';
import 'package:sacco_fms_mobile/core/security/secure_store.dart';
import 'package:sacco_fms_mobile/features/auth/presentation/auth_controller.dart';

import '../support/fake_native.dart';
import '../support/fake_sacco.dart';

/// Pumps the whole app against the fake SACCO API. A tall surface keeps every control on screen.
Future<ProviderContainer> launch(WidgetTester t, FakeSacco server, {AppConfig? config, MemorySecureStore? store}) async {
  FakeNativePlatform(available: false, level: 'SOFTWARE').install();
  t.view.physicalSize = const Size(900, 2000);
  t.view.devicePixelRatio = 2.0;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final overrides = fakeOverrides(server, config: config, store: store);
  late ProviderContainer container;
  await t.pumpWidget(ProviderScope(
    retry: noAutomaticRetry,
    overrides: overrides,
    child: Consumer(builder: (c, ref, _) {
      container = ProviderScope.containerOf(c);
      return const SaccoApp();
    }),
  ));
  await t.pumpAndSettle();
  return container;
}

Future<void> typeInto(WidgetTester t, String label, String text) async {
  await t.enterText(find.widgetWithText(TextFormField, label), text);
}

/// Enrols the fake member through the real screens.
Future<void> enrolThroughScreens(WidgetTester t) async {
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
}

Future<void> signInThroughScreen(WidgetTester t, {String credential = 'Sunrise-4829'}) async {
  await typeInto(t, 'Member number', 'M-0001');
  await typeInto(t, 'Credential (PIN or password)', credential);
  await t.tap(find.widgetWithText(FilledButton, 'Sign in'));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('a fresh install shows the SACCO\'s own name and the entry choices, not the shell', (t) async {
    await launch(t, FakeSacco());
    expect(find.text('Test Savings Society'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Enrol as a member'), findsOneWidget);
    expect(find.text('Forgot my credential or lost my phone'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('enrolment, sign-in, the five-destination shell with marked empty states, and sign-out', (t) async {
    final server = FakeSacco();
    final store = MemorySecureStore();
    final c = await launch(t, server, store: store);
    await enrolThroughScreens(t);
    expect(find.text('You are set up'), findsOneWidget);
    expect(server.registeredKey, isNotNull);
    await t.tap(find.text('Sign in'));
    await t.pumpAndSettle();
    await signInThroughScreen(t);
    expect(c.read(authControllerProvider), isA<SignedIn>());
    expect(find.byType(NavigationBar), findsOneWidget);
    for (final label in ['Home', 'Savings', 'Loans', 'Shares', 'Profile']) {
      expect(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)), findsOneWidget, reason: label);
    }
    expect(find.text('Hello, Amina Test'), findsOneWidget);
    expect(find.text('Total savings'), findsOneWidget);
    for (final e in {'Savings': 'Ordinary savings', 'Loans': 'Business loan', 'Shares': 'Ordinary share'}.entries) {
      await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(e.key)));
      await t.pumpAndSettle();
      expect(find.text(e.value), findsWidgets, reason: e.key);
    }
    // nothing sensitive is in plain storage: only secure-store keys, and the access token is absent
    expect(store.data.values.any((v) => v == server.accessToken), isFalse);
    await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Profile')));
    await t.pumpAndSettle();
    expect(find.text('Amina Test'), findsOneWidget);
    expect(find.text('Main branch'), findsOneWidget);
    await t.scrollUntilVisible(find.widgetWithText(OutlinedButton, 'Sign out'), 200);
    await t.tap(find.widgetWithText(OutlinedButton, 'Sign out'));
    await t.pumpAndSettle();
    expect(c.read(authControllerProvider), isA<SignedOut>());
    expect(find.text('You have signed out.'), findsOneWidget);
    expect(server.sessionEnded, isTrue);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('a wrong credential gives one generic message and never reveals which part was wrong', (t) async {
    final server = FakeSacco();
    await launch(t, server);
    await enrolThroughScreens(t);
    await t.tap(find.text('Sign in'));
    await t.pumpAndSettle();
    await signInThroughScreen(t, credential: 'Wrong-0000');
    expect(find.textContaining('member number or credential is not correct'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(server.failedLogins, 1);
    // the credential field is cleared after use
    final field = t.widget<EditableText>(find.descendant(of: find.widgetWithText(TextFormField, 'Credential (PIN or password)'), matching: find.byType(EditableText)));
    expect(field.controller.text, isEmpty);
  });

  testWidgets('sign-in validates empty fields before calling the server', (t) async {
    final server = FakeSacco();
    await launch(t, server);
    await t.tap(find.text('Sign in'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await t.pumpAndSettle();
    expect(find.text('Enter your member number'), findsOneWidget);
    expect(find.text('Enter your credential'), findsOneWidget);
    expect(server.log, isEmpty);
  });

  testWidgets('a connection failure at sign-in says so, and the form can be retried', (t) async {
    final server = FakeSacco();
    await launch(t, server);
    await enrolThroughScreens(t);
    await t.tap(find.text('Sign in'));
    await t.pumpAndSettle();
    server.offline = true;
    await signInThroughScreen(t);
    expect(find.textContaining('No connection to your SACCO'), findsOneWidget);
    server.offline = false;
    await signInThroughScreen(t);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('the development outbox notice appears only in a development installation', (t) async {
    await launch(t, FakeSacco(), config: testConfig(env: AppEnvironment.development));
    await t.tap(find.text('Enrol as a member'));
    await t.pumpAndSettle();
    expect(find.textContaining('NOT sent by SMS'), findsOneWidget);
  });

  testWidgets('a production installation shows no development notice and offers no code shortcut', (t) async {
    await launch(t, FakeSacco(), config: testConfig(env: AppEnvironment.production, url: 'https://api.example.org'));
    await t.tap(find.text('Enrol as a member'));
    await t.pumpAndSettle();
    expect(find.textContaining('NOT sent by SMS'), findsNothing);
    expect(find.textContaining('outbox'), findsNothing);
    await typeInto(t, 'Member number', 'M-0001');
    await typeInto(t, 'Phone number', '0911223344');
    await t.tap(find.text('Send code'));
    await t.pumpAndSettle();
    expect(find.text('Enter the code'), findsOneWidget);
    expect(find.byType(TextFormField), findsOneWidget, reason: 'only the code field: nothing is pre-filled');
    expect(t.widget<EditableText>(find.byType(EditableText)).controller.text, isEmpty);
  });

  testWidgets('a wrong code and mismatching credentials are explained on screen', (t) async {
    await launch(t, FakeSacco());
    await t.tap(find.text('Enrol as a member'));
    await t.pumpAndSettle();
    await typeInto(t, 'Member number', 'M-0001');
    await typeInto(t, 'Phone number', '0911223344');
    await t.tap(find.text('Send code'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), '12');
    await t.tap(find.text('Verify'));
    await t.pumpAndSettle();
    expect(find.text('Enter the 6-digit code'), findsOneWidget);
    await t.enterText(find.byType(TextFormField), '999999');
    await t.tap(find.text('Verify'));
    await t.pumpAndSettle();
    expect(find.text('The code is not valid'), findsOneWidget);
    await t.enterText(find.byType(TextFormField), '123456');
    await t.tap(find.text('Verify'));
    await t.pumpAndSettle();
    await typeInto(t, 'Credential', 'Sunrise-4829');
    await typeInto(t, 'Repeat credential', 'Different-1111');
    await t.tap(find.text('Finish enrolment'));
    await t.pumpAndSettle();
    expect(find.text('The two entries do not match'), findsOneWidget);
    await typeInto(t, 'Credential', 'abc');
    await t.tap(find.text('Finish enrolment'));
    await t.pumpAndSettle();
    expect(find.textContaining('Use at least'), findsOneWidget);
  });

  testWidgets('a session that cannot be refreshed returns the member to the welcome screen with a clear message', (t) async {
    final server = FakeSacco();
    final c = await launch(t, server);
    await enrolThroughScreens(t);
    await t.tap(find.text('Sign in'));
    await t.pumpAndSettle();
    await signInThroughScreen(t);
    expect(find.text('Hello, Amina Test'), findsOneWidget);
    // the server ends the session (revoked elsewhere); the next call cannot be refreshed
    server.sessionEnded = true;
    server.accessToken = 'dead';
    await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Profile')));
    await t.pumpAndSettle();
        expect(c.read(authControllerProvider), isA<SignedOut>());
    expect((c.read(authControllerProvider) as SignedOut).reason, SignedOutReason.sessionExpired);
    expect(find.text('Your session has ended. Please sign in again.'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('starting with a stored session resumes it by refresh; a refused one shows session-expired', (t) async {
    final server = FakeSacco();
    final store = MemorySecureStore();
    // first run: enrol and sign in, leaving a stored refresh token
    await launch(t, server, store: store);
    await enrolThroughScreens(t);
    await t.tap(find.text('Sign in'));
    await t.pumpAndSettle();
    await signInThroughScreen(t);
    await t.pumpWidget(const SizedBox());
    // second run with the same secure store: resumes without asking for the credential
    final c = await launch(t, server, store: store);
    expect(c.read(authControllerProvider), isA<SignedIn>());
    expect(find.text('Hello, Amina Test'), findsOneWidget);
    expect(server.refreshCalls, 1);
    // third run after the server ended the session: refused refresh -> welcome with the message
    await t.pumpWidget(const SizedBox());
    server.sessionEnded = true;
    final c3 = await launch(t, server, store: store);
    expect(c3.read(authControllerProvider), isA<SignedOut>());
    expect(find.text('Your session has ended. Please sign in again.'), findsOneWidget);
  });

  testWidgets('devices: this phone is marked; reporting it lost wipes the key and returns to welcome; another device only refreshes the list', (t) async {
    final server = FakeSacco();
    final store = MemorySecureStore();
    final c = await launch(t, server, store: store);
    await enrolThroughScreens(t);
    await t.tap(find.text('Sign in'));
    await t.pumpAndSettle();
    await signInThroughScreen(t);
    await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Profile')));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('My devices'), 200);
    await t.drag(find.byType(ListView).first, const Offset(0, -200));
    await t.pumpAndSettle();
    await t.tap(find.text('My devices'));
    await t.pumpAndSettle();
    expect(find.text('This phone'), findsOneWidget);
    expect(find.text('Old tablet'), findsOneWidget);
    await t.tap(find.text('Report lost').last);
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Report lost'));
    await t.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget, reason: 'another device was reported; this phone stays signed in');
    await t.tap(find.text('Report lost').first);
    await t.pumpAndSettle();
    expect(find.textContaining('You will have to enrol again'), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, 'Report lost'));
    await t.pumpAndSettle();
    expect(c.read(authControllerProvider), isA<SignedOut>());
    expect((c.read(authControllerProvider) as SignedOut).reason, SignedOutReason.deviceRemoved);
    expect(store.data, isEmpty, reason: 'key, device id, refresh token and member number removed');
    expect(find.textContaining('removed from your account'), findsOneWidget);
    expect(await DeviceKeyStore(store).hasIdentity(), isFalse);
  });

  group('routing', () {
    test('redirect rules', () {
      expect(redirectFor(const AuthBooting(), '/home'), '/boot');
      expect(redirectFor(const AuthBooting(), '/boot'), isNull);
      expect(redirectFor(const SignedOut(), '/home'), '/welcome');
      expect(redirectFor(const SignedOut(), '/profile/devices'), '/welcome');
      expect(redirectFor(const SignedOut(), '/login'), isNull);
      expect(redirectFor(const SignedOut(), '/boot'), '/welcome');
      expect(redirectFor(const SignedIn('M'), '/login'), '/home');
      expect(redirectFor(const SignedIn('M'), '/boot'), '/home');
      expect(redirectFor(const SignedIn('M'), '/savings'), isNull);
    });
  });

  group('accessibility', () {
    testWidgets('welcome and sign-in meet tap-target and label guidelines', (t) async {
      final h = t.ensureSemantics();
      await launch(t, FakeSacco());
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      await t.tap(find.text('Sign in'));
      await t.pumpAndSettle();
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      h.dispose();
    });

    testWidgets('large system text does not break the sign-in screen', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await launch(t, FakeSacco());
      await t.tap(find.text('Sign in'));
      await t.pumpAndSettle();
      expect(tester(t), isNull);
    });
  });
}

Object? tester(WidgetTester t) => t.takeException();
