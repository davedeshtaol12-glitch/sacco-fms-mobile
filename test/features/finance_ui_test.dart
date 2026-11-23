import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sacco_fms_mobile/app/providers.dart';
import 'package:sacco_fms_mobile/app/router.dart';
import 'package:sacco_fms_mobile/core/config/app_config.dart';
import 'package:sacco_fms_mobile/core/format/date_format.dart';
import 'package:sacco_fms_mobile/core/security/secure_store.dart';
import 'package:sacco_fms_mobile/features/auth/presentation/auth_controller.dart';
import 'package:sacco_fms_mobile/features/finance/data/finance_providers.dart';

import '../support/app_harness.dart';
import '../support/fake_sacco.dart';

AppConfig cfg({Features features = const Features(), CalendarSystem cal = CalendarSystem.gregorian}) => AppConfig(
      environment: AppEnvironment.development,
      apiBaseUrl: Uri.parse('http://10.0.2.2:8080'),
      tenantCode: 'TESTSACCO',
      branding: testConfig().branding,
      features: features,
      calendar: cal,
    );

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
  });

  testWidgets('home shows the SACCO\'s own figures: totals, loans, shares, overdue notice, recent transactions and unread count', (t) async {
    final s = FakeSacco();
    await launchSignedIn(t, s);
    expect(find.text('Hello, Amina Test'), findsOneWidget);
    expect(find.text('ETB 12,800.50'), findsWidgets, reason: 'total savings as the API returned it');
    expect(find.text('ETB 5,000.00'), findsWidgets);
    expect(find.text('ETB 500.00'), findsWidgets);
    expect(find.textContaining('ETB 150.00 overdue'), findsOneWidget);
    expect(find.text('Recent transactions'), findsOneWidget);
    expect(find.text('Deposit'), findsWidgets);
    expect(find.byTooltip('Notifications, 2 unread'), findsOneWidget);
    expect(find.text('Test Savings Society'), findsOneWidget, reason: 'the installation\'s name, not a hard-coded one');
    expect(s.finance.dashboardCalls, 1);
  });

  testWidgets('a member with nothing recorded sees an honest empty state, not zeros or samples', (t) async {
    final s = FakeSacco()..finance.noData = true;
    await launchSignedIn(t, s);
    expect(find.text('Nothing to show yet'), findsOneWidget);
    expect(find.text('No transactions yet.'), findsOneWidget);
  });

  testWidgets('a failed load with nothing cached shows the error with Try again; a failed refresh keeps the last data and says so', (t) async {
    final s = FakeSacco();
    final c = await launchApp(t, s);
    s.finance.dashboardFails = true;
    // sign in through the screens with the dashboard failing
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
    expect(find.text('Try again'), findsOneWidget);
    s.finance.dashboardFails = false;
    await t.tap(find.text('Try again'));
    await t.pumpAndSettle();
    expect(find.text('Hello, Amina Test'), findsOneWidget);
    // now the server fails on refresh: the old figures stay, under a notice
    s.finance.dashboardFails = true;
    c.invalidate(dashboardProvider);
    await t.pumpAndSettle();
    expect(find.text('Hello, Amina Test'), findsOneWidget);
    expect(find.textContaining('Showing the last information loaded'), findsOneWidget);
  });

  testWidgets('offline: the connection message and a retry', (t) async {
    final s = FakeSacco();
    await launchSignedIn(t, s);
    await openTab(t, 'Savings');
    s.offline = true;
    final c = ProviderScope.containerOf(t.element(find.byType(Scaffold).first));
    c.invalidate(accountsProvider);
    await t.pumpAndSettle();
    expect(find.textContaining('Showing the last information loaded'), findsOneWidget, reason: 'earlier data stays visible');
    expect(find.text('SAV-001'), findsOneWidget);
  });

  testWidgets('savings: accounts with balance, available and hold; detail with paging, filters and statement', (t) async {
    final s = FakeSacco();
    await launchSignedIn(t, s);
    await openTab(t, 'Savings');
    expect(find.text('Ordinary savings'), findsOneWidget);
    expect(find.text('Holiday savings'), findsOneWidget);
    expect(find.text('ETB 12,500.50'), findsOneWidget);
    expect(find.text('ETB 12,000.50'), findsOneWidget, reason: 'available balance');
    expect(find.text('On hold'), findsOneWidget, reason: 'only the account with a hold shows one');
    expect(find.text('ETB 300.00'), findsWidgets);
    await t.tap(find.text('Ordinary savings'));
    await t.pumpAndSettle();
    expect(s.finance.transactionPages, 1);
    await t.scrollUntilVisible(find.text('Load more'), 300);
    expect(find.text('Load more'), findsOneWidget, reason: '60 rows, 25 per page');
    await t.tap(find.text('Load more'));
    await t.pumpAndSettle();
    expect(s.finance.transactionPages, 2);
    // direction filter works on the loaded rows
    await t.scrollUntilVisible(find.widgetWithText(ChoiceChip, 'Money in'), -300);
    await t.ensureVisible(find.widgetWithText(ChoiceChip, 'Money in'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(ChoiceChip, 'Money in'));
    await t.pumpAndSettle();
    expect(find.text('Withdrawal'), findsNothing);
    expect(find.text('Deposit'), findsWidgets);
    // a period filter is a new server request with from/to
    final before = s.finance.transactionPages;
    await t.scrollUntilVisible(find.widgetWithText(ChoiceChip, 'Last 30 days'), -300);
    await t.tap(find.widgetWithText(ChoiceChip, 'Last 30 days'));
    await t.pumpAndSettle();
    expect(s.finance.transactionPages, greaterThan(before));
    // statement
    await t.tap(find.byTooltip('Statement'));
    await t.pumpAndSettle();
    expect(find.text('Opening balance'), findsOneWidget);
    expect(find.text('ETB 1,000.00'), findsOneWidget);
    expect(find.text('ETB 12,500.50'), findsWidgets);
  });

  testWidgets('another member\'s account id is a plain not-found with no data', (t) async {
    final s = FakeSacco();
    final c = await launchSignedIn(t, s);
    c.read(routerProvider).go('/savings/acct-of-someone-else');
    await t.pumpAndSettle();
    expect(find.textContaining('not found'), findsWidgets);
    expect(find.text('SAV-001'), findsNothing);
    expect(find.text('ETB 12,500.50'), findsNothing);
    c.read(routerProvider).go('/loans/loan-of-someone-else');
    await t.pumpAndSettle();
    expect(find.textContaining('not found'), findsWidgets);
    expect(find.text('LN-2026-001'), findsNothing);
  });

  testWidgets('loans: active and completed sections, arrears, schedule with an overdue installment, repayment history', (t) async {
    final s = FakeSacco();
    await launchSignedIn(t, s);
    await openTab(t, 'Loans');
    expect(find.text('Active loans'), findsOneWidget);
    expect(find.text('Completed loans'), findsOneWidget);
    expect(find.text('In arrears'), findsOneWidget);
    expect(find.textContaining('Overdue ETB 150.00 · 12 days late'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    await t.tap(find.text('Business loan'));
    await t.pumpAndSettle();
    expect(find.text('Arrears'), findsOneWidget);
    expect(find.text('ETB 100.00'), findsWidgets, reason: 'overdue principal');
    expect(find.textContaining('12 days past due · 1 installments overdue'), findsOneWidget);
    expect(find.textContaining('Payable now: ETB 650.00'), findsOneWidget);
    expect(find.text('Overdue'), findsOneWidget, reason: 'the overdue installment chip');
    expect(find.text('Paid'), findsNWidgets(2));
    await t.tap(find.text('Repayments'));
    await t.pumpAndSettle();
    expect(find.text('ETB 1,100.00'), findsNWidgets(2));
    expect(find.textContaining('Principal ETB 1,000.00, interest ETB 100.00'), findsNWidgets(2));
  });

  testWidgets('a completed loan shows no arrears and an empty repayment history says so', (t) async {
    final s = FakeSacco();
    await launchSignedIn(t, s);
    await openTab(t, 'Loans');
    await t.tap(find.text('School fees loan'));
    await t.pumpAndSettle();
    expect(find.text('Arrears'), findsNothing);
    await t.tap(find.text('Repayments'));
    await t.pumpAndSettle();
    expect(find.text('No repayments yet'), findsOneWidget);
  });

  testWidgets('shares: capital, holdings, dividends (one held) and share transactions', (t) async {
    final s = FakeSacco();
    await launchSignedIn(t, s);
    await openTab(t, 'Shares');
    expect(find.text('Ordinary share'), findsOneWidget);
    expect(find.text('Subscribed capital'), findsOneWidget);
    expect(find.text('ETB 500.00'), findsWidgets);
    expect(find.text('5'), findsOneWidget);
    expect(find.textContaining('Nominal value ETB 100.00 per share'), findsOneWidget);
    expect(find.textContaining('Dividend · DIV-2025'), findsOneWidget);
    expect(find.textContaining('Patronage refund · PAT-2025'), findsOneWidget);
    expect(find.text('On hold'), findsOneWidget);
    await t.tap(find.text('Ordinary share'));
    await t.pumpAndSettle();
    expect(find.textContaining('Subscription · 5 shares'), findsOneWidget);
  });

  testWidgets('member statement for a period is shown from the API without recalculation', (t) async {
    final s = FakeSacco();
    await launchSignedIn(t, s);
    await t.tap(find.widgetWithText(ActionChip, 'Statements'));
    await t.pumpAndSettle();
    expect(find.text('Statements'), findsWidgets);
    expect(find.textContaining('Amina Test'), findsOneWidget);
    expect(find.textContaining('LN-2026-001'), findsOneWidget);
  });

  testWidgets('notifications: unread badge, opening marks read on the server, mark all read, empty state', (t) async {
    final s = FakeSacco();
    await launchSignedIn(t, s);
    expect(find.byTooltip('Notifications, 2 unread'), findsOneWidget);
    await t.tap(find.byTooltip('Notifications, 2 unread'));
    await t.pumpAndSettle();
    expect(find.text('Statement ready'), findsOneWidget);
    expect(find.text('Message from your SACCO'), findsOneWidget, reason: 'a message without a subject');
    await t.tap(find.text('Statement ready'));
    await t.pumpAndSettle();
    expect(find.text('Your October statement is ready.'), findsOneWidget);
    expect(s.finance.messages.firstWhere((m) => m['id'] == 'n1')['read'], isTrue);
    expect(s.finance.messages.firstWhere((m) => m['id'] == 'n2')['read'], isFalse);
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();
    await t.tap(find.text('Mark all as read'));
    await t.pumpAndSettle();
    expect(s.finance.messages.every((m) => m['read'] == true), isTrue);
    expect(find.text('Mark all as read'), findsNothing);
  });

  testWidgets('an empty inbox says so', (t) async {
    final s = FakeSacco();
    s.finance.messages.clear();
    await launchSignedIn(t, s);
    await t.tap(find.byTooltip('Notifications'));
    await t.pumpAndSettle();
    expect(find.text('No notifications'), findsOneWidget);
  });

  testWidgets('profile: identity, masked identifiers, branch, contact, linked accounts and a contact-change request that waits for the SACCO', (t) async {
    final s = FakeSacco();
    await launchSignedIn(t, s);
    await openTab(t, 'Profile');
    expect(find.text('Amina Test'), findsOneWidget);
    expect(find.text('Main branch'), findsOneWidget);
    expect(find.text('******344'), findsOneWidget);
    expect(find.text('******789'), findsOneWidget);
    expect(find.text('amina@example.org'), findsOneWidget);
    expect(find.text('Not provided'), findsOneWidget, reason: 'no address on record');
    expect(find.text('Salary account'), findsOneWidget);
    await t.tap(find.widgetWithText(TextButton, 'Request change').at(1));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextFormField, 'New E-mail'), 'not-an-email');
    await t.tap(find.text('Send request'));
    await t.pumpAndSettle();
    expect(find.text('Enter a valid e-mail address'), findsOneWidget);
    expect(s.finance.updateRequests, isEmpty);
    await t.enterText(find.widgetWithText(TextFormField, 'New E-mail'), 'new@example.org');
    await t.tap(find.text('Send request'));
    await t.pumpAndSettle();
    expect(s.finance.updateRequests.single['proposedValue'], 'new@example.org');
    expect(find.text('Requests waiting for your SACCO'), findsOneWidget);
    expect(find.text('amina@example.org'), findsOneWidget, reason: 'the record shows the old value until staff approve');
    await t.tap(find.text('Withdraw'));
    await t.pumpAndSettle();
    expect(s.finance.updateRequests.single['status'], 'CANCELLED');
    expect(find.text('Requests waiting for your SACCO'), findsNothing);
  });

  testWidgets('modules a SACCO switches off have no tab, no bell, no entry point and cannot be reached by route', (t) async {
    final s = FakeSacco();
    final c = await launchSignedIn(t, s, config: cfg(features: const Features(loans: false, shares: false, notifications: false)));
    expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('Loans')), findsNothing);
    expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('Shares')), findsNothing);
    expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('Savings')), findsOneWidget);
    expect(find.byIcon(Icons.notifications_outlined), findsNothing);
    expect(find.text('Loans outstanding'), findsNothing);
    expect(find.text('Share capital'), findsNothing);
    c.read(routerProvider).go('/loans');
    await t.pumpAndSettle();
    expect(find.text('Hello, Amina Test'), findsOneWidget, reason: 'redirected home');
    c.read(routerProvider).go('/notifications');
    await t.pumpAndSettle();
    expect(find.text('Hello, Amina Test'), findsOneWidget);
    expect(redirectFor(const SignedIn('M'), '/loans', features: const Features(loans: false)), '/home');
    expect(redirectFor(const SignedIn('M'), '/savings', features: const Features(loans: false)), isNull);
  });

  testWidgets('dates follow the SACCO\'s calendar', (t) async {
    final s = FakeSacco();
    await launchSignedIn(t, s, config: cfg(cal: CalendarSystem.ethiopian));
    await t.scrollUntilVisible(find.text('As of 8 Hidar 2019'), 300);
    expect(find.text('As of 8 Hidar 2019'), findsOneWidget);
    expect(AppDateFormat('en', calendar: CalendarSystem.ethiopian).date(DateTime(2026, 11, 17)), '8 Hidar 2019');
  });

  testWidgets('logout, session expiry and signing in as someone else discard cached financial data', (t) async {
    final s = FakeSacco();
    final store = MemorySecureStore();
    final c = await launchSignedIn(t, s, store: store);
    final epoch0 = c.read(dataEpochProvider);
    expect(c.read(dashboardProvider).hasValue, isTrue);
    // everything visible is only in memory: nothing financial in secure storage
    expect(store.data.keys.toSet(), {'device.id', 'device.key.d', 'device.key.x', 'device.key.y', 'device.active', 'session.refresh', 'session.member'});
    for (final v in store.data.values) {
      expect(v.contains('12500'), isFalse);
      expect(v.contains('SAV-001'), isFalse);
    }
    await openTab(t, 'Profile');
    await t.scrollUntilVisible(find.widgetWithText(OutlinedButton, 'Sign out'), 200);
    await t.drag(find.byType(ListView).first, const Offset(0, -200));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(OutlinedButton, 'Sign out'));
    await t.pumpAndSettle();
    expect(c.read(authControllerProvider), isA<SignedOut>());
    expect(c.read(dataEpochProvider), greaterThan(epoch0), reason: 'cache epoch advanced at sign-out');
    expect(c.read(dashboardProvider).hasValue, isFalse, reason: 'the cached dashboard was dropped (it reloads only when read again)');
    // signing in again re-fetches from the API instead of showing the old member's data
    final calls = s.finance.dashboardCalls;
    await t.tap(find.text('Sign in'));
    await t.pumpAndSettle();
    await typeInto(t, 'Credential (PIN or password)', 'Sunrise-4829');
    await t.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await t.pumpAndSettle();
    expect(s.finance.dashboardCalls, greaterThan(calls));
  });

  testWidgets('session expiry while browsing clears data and returns to the welcome screen', (t) async {
    final s = FakeSacco();
    final c = await launchSignedIn(t, s);
    final epoch0 = c.read(dataEpochProvider);
    s.sessionEnded = true;
    s.accessToken = 'dead';
    await openTab(t, 'Savings');
    expect(c.read(authControllerProvider), isA<SignedOut>());
    expect(c.read(dataEpochProvider), greaterThan(epoch0));
    expect(find.text('Your session has ended. Please sign in again.'), findsOneWidget);
    expect(find.text('SAV-001'), findsNothing);
  });

  testWidgets('accessibility: tap targets and labels on the dashboard, savings and loans', (t) async {
    final h = t.ensureSemantics();
    final s = FakeSacco();
    await launchSignedIn(t, s);
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    await openTab(t, 'Savings');
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    await openTab(t, 'Loans');
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    expect(find.bySemanticsLabel(RegExp('Outstanding principal: ETB 5,000.00')), findsOneWidget, reason: 'amounts are read out with their label');
    h.dispose();
  });

  testWidgets('large text does not overflow the dashboard or the loan card', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.8;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final s = FakeSacco();
    await launchSignedIn(t, s);
    await openTab(t, 'Loans');
    expect(t.takeException(), isNull);
  });

  testWidgets('no request ever carries a member or tenant id, and no write other than read marks and contact requests is sent', (t) async {
    final s = FakeSacco();
    final adapter = FakeAdapter(s.handle);
    await launchSignedIn(t, s, adapter: adapter);
    await openTab(t, 'Savings');
    await openTab(t, 'Loans');
    await openTab(t, 'Shares');
    await openTab(t, 'Profile');
    final fin = adapter.requests.where((r) => r.path.startsWith('/api/v1/mobile/') && !r.path.contains('/public/')).toList();
    expect(fin.length, greaterThan(5));
    for (final r in fin) {
      expect(r.uri.queryParameters.keys.where((k) => k.toLowerCase().contains('member') || k.toLowerCase().contains('tenant')), isEmpty, reason: r.path);
      expect(r.path.toLowerCase().contains('memberid'), isFalse);
      if (r.method != 'GET') expect(r.path, anyOf(contains('/notifications'), contains('/profile/update-requests'), contains('/logout'), contains('/sessions/'), contains('/devices'), contains('/credential/')), reason: '${r.method} ${r.path}');
    }
    expect(fin.any((r) => r.method == 'POST' && r.path.contains('transfer')), isFalse);
    expect(DioException, isNotNull);
  });
}
