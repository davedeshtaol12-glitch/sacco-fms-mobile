// The app's real screens, driven against the REAL Spring Boot API (isolated V52 database seeded by
// seed_real_data.mjs). What the screens display is compared with an independent reading of the
// books (SQL over journal lines and the staff API). See financial_real_test.dart for the variables.
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sacco_fms_mobile/app/app.dart';
import 'package:sacco_fms_mobile/app/providers.dart';
import 'package:sacco_fms_mobile/core/branding/branding.dart';
import 'package:sacco_fms_mobile/core/config/app_config.dart';
import 'package:sacco_fms_mobile/core/format/money.dart';
import 'package:sacco_fms_mobile/core/security/device_key_store.dart';
import 'package:sacco_fms_mobile/core/security/secure_store.dart';
import 'package:sacco_fms_mobile/core/security/session_store.dart';
import 'package:sacco_fms_mobile/core/network/api_client.dart';
import 'package:sacco_fms_mobile/features/auth/data/auth_repository.dart';

final env = Platform.environment;
String must(String k) => env[k] ?? (throw StateError('set $k'));
final apiUrl = env['SACCO_REAL_API'] ?? 'http://127.0.0.1:18080';
const good = 'Sunrise-4829';

String sql(String q) {
  final r = Process.runSync('docker', ['exec', must('SACCO_REAL_PG'), 'psql', '-U', 'sacco', '-d', must('SACCO_REAL_DB'), '-Atc', q]);
  if (r.exitCode != 0) throw StateError('sql failed: ${r.stderr}');
  return (r.stdout as String).trim();
}

String etb(int cents) => MoneyFormat('en').format(Money.cents(cents));
int sumCents(String q) => Money.fromJson(num.parse(sql(q))).cents;

Future<void> waitFor(WidgetTester t, Finder f, {int tries = 80}) async {
  for (var i = 0; i < tries; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
    await t.pump(const Duration(milliseconds: 60));
    if (f.evaluate().isNotEmpty) return;
  }
  fail('never appeared: $f');
}

Future<void> tapTab(WidgetTester t, String label) async {
  await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
  await t.pump(const Duration(milliseconds: 100));
}

void main() {
  setUpAll(() async => initializeDateFormatting('en'));

  testWidgets('dashboard, savings, loans, shares, notifications and profile show what the SACCO\'s books say', (t) async {
    HttpOverrides.global = null; // the test binding blocks real HTTP by default
    t.view.physicalSize = const Size(900, 2600);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    // Earlier tests read A's messages; the isolated database is put back to unread so this test starts from a known inbox.
    sql("update notifications set member_read_at=null where member_id=(select id from members where member_number='REAL-A')");

    // A fresh phone is added to member A through the new-device flow (credential plus a one-time code), then the app starts signed in.
    final store = MemorySecureStore();
    await t.runAsync(() async {
      final dio = Dio();
      final sessions = SessionStore(store);
      final api = ApiClient(baseUrl: Uri.parse(apiUrl), sessions: sessions, dio: dio);
      final repo = AuthRepository(api: api, keys: DeviceKeyStore(store, platformPrefix: 'android'), sessions: sessions, tenantCode: 'FLUT', platform: 'ANDROID');
      final ch = await repo.startNewDevice('REAL-A', good);
      final code = sql("select code from otp_outbox where challenge_id='${ch.challengeId}'");
      expect((await repo.completeNewDevice(await repo.verifyCode(OtpFlow.newDevice, ch.challengeId, code))).isActive, isTrue);
      await repo.login('REAL-A', good);
    });

    final config = AppConfig(
      environment: AppEnvironment.development,
      apiBaseUrl: Uri.parse(apiUrl),
      tenantCode: 'FLUT',
      branding: Branding(name: 'Flutter Check Sacco', shortName: 'FLUT', primary: const Color(0xFF0B6E4F), secondary: const Color(0xFFF2A900)),
    );
    await t.pumpWidget(ProviderScope(
      retry: noAutomaticRetry,
      overrides: [appConfigProvider.overrideWithValue(config), secureStoreProvider.overrideWithValue(store)],
      child: const SaccoApp(),
    ));

    // ---- values from the books, read independently of the API
    final gl = sql("select id from gl_accounts where account_code='2000'");
    int ledger(String number) => sumCents("select coalesce(sum(l.credit-l.debit),0) from savings_transactions x join journal_lines l on l.journal_entry_id=x.journal_entry_id and l.account_id='$gl' where x.savings_account_id=(select id from savings_accounts where account_number='$number')");
    final ra1 = ledger('RA-001'), ra2 = ledger('RA-002');
    final loanOutstanding = sumCents("select coalesce(sum(debit-credit),0) from journal_lines where account_id=(select id from gl_accounts where account_code='1300')");
    final capital = sumCents("select coalesce(sum(credit-debit),0) from journal_lines where account_id=(select id from gl_accounts where account_code='3100')");
    final loanId = sql('select id from loans limit 1');
    final admin = Dio(BaseOptions(baseUrl: apiUrl, validateStatus: (s) => true));
    String adminToken = '';
    await t.runAsync(() async {
      final l = await admin.post('/api/v1/auth/login', data: {'tenantCode': 'FLUT', 'email': must('SACCO_REAL_ADMIN'), 'password': must('SACCO_REAL_ADMIN_PASSWORD')});
      adminToken = l.data['accessToken'] as String;
    });
    Map position = {};
    await t.runAsync(() async {
      final r = await admin.get('/api/v1/loans/$loanId/position', options: Options(headers: {'authorization': 'Bearer $adminToken'}));
      position = r.data as Map;
    });
    final overdue = Money.fromJson(position['arrears']['totalOverdue'] as num).cents;
    final payable = Money.fromJson(position['payableNow'] as num).cents;
    final days = position['arrears']['daysPastDue'] as int;
    expect(overdue, greaterThan(0), reason: 'the seeded loan really is in arrears');

    // ---- dashboard
    await waitFor(t, find.text('Hello, Amina Bekele'));
    expect(find.text(etb(ra1 + ra2)), findsWidgets, reason: 'total savings equals the sum of the ledger balances');
    expect(find.text(etb(loanOutstanding)), findsWidgets);
    expect(find.text(etb(capital)), findsWidgets);
    expect(find.textContaining('${etb(overdue)} overdue'), findsOneWidget);
    await waitFor(t, find.byTooltip('Notifications, 30 unread'));
    expect(find.byTooltip('Notifications, 30 unread'), findsOneWidget);

    // ---- savings
    await tapTab(t, 'Savings');
    await waitFor(t, find.text('RA-001'));
    expect(find.text(etb(ra1)), findsOneWidget);
    expect(find.text(etb(ra2)), findsNWidgets(2), reason: 'balance and available are equal when there is no hold');
    expect(find.text(etb(15000)), findsOneWidget, reason: 'the 150.00 hold');
    expect(find.text(etb(ra1 - 15000)), findsOneWidget, reason: 'available balance');

    // ---- loans
    await tapTab(t, 'Loans');
    await waitFor(t, find.text('Business loan'));
    expect(find.text('In arrears'), findsOneWidget);
    expect(find.textContaining('Overdue ${etb(overdue)} · $days days late'), findsOneWidget);
    expect(find.text(etb(loanOutstanding)), findsWidgets);
    await t.tap(find.text('Business loan'));
    await waitFor(t, find.text('Arrears'));
    expect(find.textContaining('Payable now: ${etb(payable)}'), findsOneWidget);
    await waitFor(t, find.text('Overdue'));
    await t.tap(find.text('Repayments'));
    await waitFor(t, find.text(etb(30000)));
    await t.pageBack();
    await t.pump(const Duration(milliseconds: 200));

    // ---- shares
    await tapTab(t, 'Shares');
    await waitFor(t, find.text('Ordinary share'));
    expect(find.text(etb(capital)), findsWidgets);
    expect(find.text('8'), findsOneWidget);
    expect(find.text('No dividends have been declared for you yet.'), findsOneWidget);

    // ---- profile
    await tapTab(t, 'Profile');
    await waitFor(t, find.text('Main branch'));
    expect(find.text('Amina Bekele'), findsOneWidget);
    expect(find.text('0911223341'), findsNothing, reason: 'the phone number is masked');

    // ---- notifications
    await tapTab(t, 'Home');
    await t.tap(find.byTooltip('Notifications, 30 unread'));
    await waitFor(t, find.textContaining('for A'));
    expect(find.textContaining('Private message for B'), findsNothing);
    expect(find.text('sms-not-inbox'), findsNothing);
    expect(find.text('pending-not-shown'), findsNothing);
    final firstTitle = find.textContaining('for A').first;
    await t.tap(firstTitle);
    await t.pump(const Duration(milliseconds: 500));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await t.pump(const Duration(milliseconds: 500));
    expect(sql("select count(*) from notifications where member_id=(select id from members where member_number='REAL-A') and member_read_at is not null"), '1', reason: 'opening a message marked exactly one read on the server');

    // unmount and let any request timeout timers of the real HTTP client run out before the test ends
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 2));
  });
}
