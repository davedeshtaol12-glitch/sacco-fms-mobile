import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sacco_fms_mobile/core/config/app_config.dart';
import 'package:sacco_fms_mobile/core/format/date_format.dart';
import 'package:sacco_fms_mobile/core/format/ethiopian_date.dart';
import 'package:sacco_fms_mobile/core/format/money.dart';
import 'package:sacco_fms_mobile/features/finance/data/finance_models.dart';

import '../support/finance_fixture.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('am');
  });

  group('money', () {
    test('ETB is formatted with the ISO code, grouping and two decimals', () {
      final f = MoneyFormat('en');
      expect(f.format(Money.fromJson(12500.5)), 'ETB 12,500.50');
      expect(f.format(Money.fromJson(0)), 'ETB 0.00');
      expect(f.format(Money.fromJson(1234567.89)), 'ETB 1,234,567.89');
      expect(f.format(Money.fromJson(-42.1)), '-ETB 42.10');
      expect(f.format(Money.fromJson(5), withSymbol: false), '5.00');
    });
    test('Amharic uses the birr word as the symbol and keeps the amount exact', () {
      expect(MoneyFormat('am').format(Money.fromJson(1500)), 'ብር 1,500.00');
    });
    test('amounts are held as whole cents so floating-point noise never shows', () {
      expect(Money.fromJson(0.1 + 0.2).cents, 30);
      expect(Money.fromJson(1.005).cents, anyOf(100, 101));
      expect(Money.fromJson(null).cents, 0);
      expect(Money.fromJson('x').cents, 0);
      expect(Money.fromJson(19.99).cents, 1999);
      expect(Money.fromJson(1.15).cents, 115);
    });
    test('money hides its value from logs', () => expect(Money.fromJson(5).toString(), isNot(contains('5'))));
  });

  group('Ethiopian calendar', () {
    test('known dates convert exactly', () {
      expect(EthiopianDate.fromGregorian(DateTime(2026, 9, 11)), const EthiopianDate(2019, 1, 1), reason: 'Enkutatash 2019');
      expect(EthiopianDate.fromGregorian(DateTime(2026, 9, 10)), const EthiopianDate(2018, 13, 5), reason: 'last day of Pagume 2018');
      expect(EthiopianDate.fromGregorian(DateTime(2023, 9, 12)), const EthiopianDate(2016, 1, 1), reason: 'the new year before a Gregorian leap year falls on 12 September');
      expect(EthiopianDate.fromGregorian(DateTime(2024, 9, 11)), const EthiopianDate(2017, 1, 1));
      expect(EthiopianDate.fromGregorian(DateTime(2024, 9, 10)), const EthiopianDate(2016, 13, 5));
      expect(EthiopianDate.fromGregorian(DateTime(2023, 9, 11)), const EthiopianDate(2015, 13, 6), reason: 'Pagume has 6 days in an Ethiopian leap year (2015)');
      expect(EthiopianDate.fromGregorian(DateTime(2000, 1, 1)), const EthiopianDate(1992, 4, 22));
      expect(EthiopianDate.fromGregorian(DateTime(2026, 11, 17)), const EthiopianDate(2019, 3, 8));
      expect(EthiopianDate.fromGregorian(DateTime(2025, 1, 7)), const EthiopianDate(2017, 4, 29), reason: 'the day before Genna');
    });
    test('converting back and forth is the identity for every day of ten years', () {
      for (var d = DateTime(2018, 1, 1); d.isBefore(DateTime(2028, 1, 1)); d = d.add(const Duration(days: 1))) {
        final e = EthiopianDate.fromGregorian(d);
        expect(e.month, inInclusiveRange(1, 13));
        expect(e.day, inInclusiveRange(1, e.month == 13 ? 6 : 30));
        final back = e.toGregorian();
        expect([back.year, back.month, back.day], [d.year, d.month, d.day], reason: '$d -> $e');
      }
    });
    test('dates are shown in the SACCO calendar, in English or Amharic month names', () {
      final d = DateTime(2026, 11, 17);
      expect(AppDateFormat('en').date(d), 'Nov 17, 2026');
      expect(AppDateFormat('en', calendar: CalendarSystem.ethiopian).date(d), '8 Hidar 2019');
      expect(AppDateFormat('am', calendar: CalendarSystem.ethiopian).date(d), '8 ኅዳር 2019');
    });
    test('API dates parse without a time-zone shift and query dates are plain Gregorian', () {
      expect(AppDateFormat.parseDate('2026-11-17'), DateTime(2026, 11, 17));
      expect(AppDateFormat.parseDate('2026-11-17T23:59:59Z'), DateTime(2026, 11, 17));
      expect(AppDateFormat.parseDate(null), isNull);
      expect(AppDateFormat.apiDate(DateTime(2026, 1, 5)), '2026-01-05');
    });
  });

  group('installation features and calendar', () {
    Map<String, dynamic> base(Map<String, dynamic> extra) => {
          'environment': 'production',
          'apiBaseUrl': 'https://api.example.org',
          'tenantCode': 'ABC',
          'branding': {'name': 'Example', 'shortName': 'EX', 'primaryColor': '#112233', 'secondaryColor': '#AABBCC'},
          ...extra,
        };
    test('modules default to on and can be switched off per SACCO', () {
      final all = AppConfig.fromJson(base({}), releaseMode: true);
      expect([all.features.savings, all.features.loans, all.features.shares, all.features.notifications, all.features.profileUpdates], everyElement(isTrue));
      final some = AppConfig.fromJson(base({'features': {'loans': false, 'shares': false}}), releaseMode: true);
      expect(some.features.loans, isFalse);
      expect(some.features.shares, isFalse);
      expect(some.features.savings, isTrue);
    });
    test('invalid feature, calendar and locale values are refused', () {
      expect(() => AppConfig.fromJson(base({'features': {'loans': 'no'}}), releaseMode: true), throwsA(isA<ConfigException>()));
      expect(() => AppConfig.fromJson(base({'features': 5}), releaseMode: true), throwsA(isA<ConfigException>()));
      expect(() => AppConfig.fromJson(base({'calendar': 'mayan'}), releaseMode: true), throwsA(isA<ConfigException>()));
      expect(() => AppConfig.fromJson(base({'defaultLocale': 'english-us'}), releaseMode: true), throwsA(isA<ConfigException>()));
      expect(AppConfig.fromJson(base({'calendar': 'ethiopian', 'defaultLocale': 'am'}), releaseMode: true).calendar, CalendarSystem.ethiopian);
    });
  });

  group('models are written against the documented responses', () {
    final fx = FinanceFixture();
    test('dashboard, accounts, loans, shares and pages parse with exact amounts', () {
      final d = Dashboard.fromJson(jsonDecode(jsonEncode(fx.dashboard)) as Map<String, dynamic>);
      expect(d.totals.savingsBalance.cents, 1280050);
      expect(d.totals.loanOutstanding.cents, 500000);
      expect(d.accounts.first.availableBalance.cents, 1200050);
      expect(d.accounts.first.hasHold, isTrue);
      expect(d.accounts.last.hasHold, isFalse);
      expect(d.loans.first.isInArrears, isTrue);
      expect(d.loans.last.isActive, isFalse);
      expect(d.loans.last.nextDueDate, isNull);
      expect(d.shares.single.sharesHeld, 5);
      expect(d.recent.length, 10);
      expect(d.recent.first.isCredit, isTrue);
      expect(d.unreadNotifications, 2);
    });
    test('a page reports whether more remain', () {
      final p = Page.fromJson({'items': [], 'page': 0, 'size': 25, 'totalItems': 60, 'totalPages': 3}, AccountTransaction.fromJson);
      expect(p.hasMore, isTrue);
      expect(Page.fromJson({'items': [], 'page': 2, 'size': 25, 'totalItems': 60, 'totalPages': 3}, AccountTransaction.fromJson).hasMore, isFalse);
    });
    test('every model hides its content from toString', () {
      final d = Dashboard.fromJson(jsonDecode(jsonEncode(fx.dashboard)) as Map<String, dynamic>);
      for (final s in [d.toString(), d.accounts.first.toString(), d.loans.first.toString(), d.shares.first.toString(), d.recent.first.toString(), d.totals.toString()]) {
        expect(s, endsWith('[redacted]'));
      }
    });
  });

  group('release signing and localization', () {
    test('the Android build refuses a release signed with the debug key unless a local test build says so explicitly', () {
      final g = File('android/app/build.gradle.kts').readAsStringSync();
      expect(g.contains('Refusing to build a release signed with the debug key'), isTrue);
      expect(g.contains('SACCO_ALLOW_DEBUG_SIGNING'), isTrue);
      expect(g.contains('key.properties'), isTrue);
      expect(g.contains('assembleRelease') && g.contains('bundleRelease'), isTrue, reason: 'both release outputs are guarded');
      expect(File('android/.gitignore').readAsStringSync().contains('key.properties'), isTrue);
    });
    test('every user-visible string of the financial screens comes from the ARB file (localization-ready) and English is the template', () {
      final arb = File('lib/l10n/app_en.arb').readAsStringSync();
      expect(arb.contains('"@@locale": "en"'), isTrue);
      expect(RegExp(r'"navHome"').hasMatch(arb) && RegExp(r'"requestChangeTitle"').hasMatch(arb), isTrue);
      final fin = ['lib/features/home/home_screen.dart', 'lib/features/savings/savings_screens.dart', 'lib/features/loans/loans_screens.dart', 'lib/features/shares/shares_screens.dart', 'lib/features/notifications/notifications_screen.dart', 'lib/features/profile/profile_screen.dart'];
      for (final p in fin) {
        final lines = File(p).readAsLinesSync().where((l) => !l.trimLeft().startsWith('//'));
        for (final l in lines) {
          expect(RegExp(r"Text\('[A-Za-z]").hasMatch(l), isFalse, reason: '$p has a hard-coded text: $l');
        }
      }
    });
  });

  group('source guards for read-only financial features', () {
    final files = Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart') && !f.path.contains('l10n')).toList();
    test('money-moving calls exist only in the transfer feature (Phase 7E-3B), and nowhere else in the app', () {
      for (final f in files) {
        final p = f.path.replaceAll(r'\', '/');
        final t = f.readAsStringSync();
        if (p.contains('lib/features/transfers/')) continue; // the transfer feature itself (its API calls are all in transfer_repository.dart, checked below)
        expect(t.contains('mobile/transfers') || t.contains(r'$_m/transfers') || t.contains(r'$base/transfers'), isFalse, reason: '$p must not call the transfer API');
        expect(t.contains('/confirm'), isFalse, reason: p);
        expect(t.contains('/quote'), isFalse, reason: p);
        expect(t.contains('loan-applications'), isFalse, reason: p);
        // the route name '/transfers' (navigation) may appear only in the router and the transfer feature itself
        if (t.contains("'/transfers") && !p.contains('lib/features/transfers/') && !p.endsWith('lib/app/router.dart')) fail('$p navigates to the transfer routes');
      }
      final repo = File('lib/features/transfers/data/transfer_repository.dart').readAsStringSync();
      expect(repo.contains(r"authedPostOnce('$_m/transfers/$intentId/confirm'"), isTrue, reason: 'the confirmation is the one call that is never repeated by the client');
      expect(RegExp(r"authedPost\('[^']*confirm").hasMatch(repo), isFalse);
    });
    test('the only writes the finance code makes are read marks and the member\x27s own contact-change requests', () {
      final src = File('lib/features/finance/data/finance_repository.dart').readAsLinesSync().where((l) => l.contains('authedPost(') || l.contains('authedDelete('));
      expect(src, isNotEmpty);
      for (final l in src) {
        expect(l.contains('notifications') || l.contains('profile/update-requests'), isTrue, reason: l);
      }
    });
    test('the app holds no financial data of its own: no literal balances or names in source', () {
      for (final f in files) {
        final t = f.readAsLinesSync().where((l) => !l.trimLeft().startsWith('//')).join(' ');
        expect(RegExp(r'\b\d{1,3}(,\d{3})+\.\d{2}\b').hasMatch(t), isFalse, reason: f.path);
        expect(t.contains('Amina'), isFalse, reason: f.path);
      }
    });
    test('amounts are never added, subtracted or multiplied: Money exposes no arithmetic and cents are used only to draw bars and lines', () {
      for (final f in files) {
        if (f.path.endsWith('money.dart')) continue;
        if (f.path.replaceAll(r'\', '/').endsWith('transfers/data/transfer_rules.dart')) continue; // verifies the SACCO's stated figures add up (total = amount + charge); it computes no value that is posted or shown
        final t = f.readAsStringSync();
        expect(RegExp(r'\.cents\s*[-+*/]').hasMatch(t), isFalse, reason: f.path);
        expect(RegExp(r'[-+*/]\s*\w+\.cents').hasMatch(t.replaceAll('e.value.cents.abs() / maxCents', '')), isFalse, reason: f.path);
      }
    });
    test('no financial value is written to storage: only the secure store holds anything and only its four known kinds of keys', () {
      for (final f in files) {
        final t = f.readAsStringSync();
        if (['secure_store', 'device_key_store', 'session_store', 'active_device_signer', 'native_device_key_store', 'app/providers.dart'.replaceAll('/', Platform.pathSeparator)].any(f.path.contains)) continue;
        expect(t.contains('SecureStore') && t.contains('.write('), isFalse, reason: f.path);
        expect(t.contains('dart:io') && t.contains('writeAsString'), isFalse, reason: f.path);
      }
    });
  });
}
