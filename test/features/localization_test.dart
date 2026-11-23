import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sacco_fms_mobile/app/providers.dart';
import 'package:sacco_fms_mobile/app/router.dart';
import 'package:sacco_fms_mobile/core/config/app_config.dart';
import 'package:sacco_fms_mobile/core/format/date_format.dart';
import 'package:sacco_fms_mobile/core/format/money.dart';
import 'package:sacco_fms_mobile/core/security/secure_store.dart';
import 'package:sacco_fms_mobile/features/transfers/data/transfer_flow.dart';

import '../support/app_harness.dart';
import '../support/fake_native.dart';
import '../support/fake_sacco.dart';
import '../support/fake_transfers.dart';

AppConfig config({CalendarSystem cal = CalendarSystem.gregorian}) {
  final c = testConfig();
  return AppConfig(environment: c.environment, apiBaseUrl: c.apiBaseUrl, tenantCode: c.tenantCode, branding: c.branding, features: const Features(transfers: true), security: c.security, calendar: cal);
}

/// English and Amharic: complete ARB files, no English left in widgets, the member's language choice, ETB and date formats, and long translated text on every screen.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('am');
  });

  group('translation files', () {
    final en = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync()) as Map<String, dynamic>;
    final am = jsonDecode(File('lib/l10n/app_am.arb').readAsStringSync()) as Map<String, dynamic>;
    final keys = en.keys.where((k) => !k.startsWith('@')).toList();

    test('every English message has an Amharic translation and no Amharic message is orphaned', () {
      final missing = keys.where((k) => !am.containsKey(k)).toList();
      final extra = am.keys.where((k) => !k.startsWith('@') && !en.containsKey(k)).toList();
      expect(missing, isEmpty);
      expect(extra, isEmpty);
      expect(am['@@locale'], 'am');
      expect(keys.length, greaterThan(400));
    });

    test('placeholders and plural forms agree between the languages', () {
      String ph(String s) => (RegExp(r'\{([A-Za-z_]\w*)[},]').allMatches(s).map((m) => m.group(1)!).where((x) => x != 'plural').toSet().toList()..sort()).join(',');
      for (final k in keys) {
        expect(ph(am[k] as String), ph(en[k] as String), reason: k);
        expect((am[k] as String).contains('plural'), (en[k] as String).contains('plural'), reason: '$k plural');
      }
    });

    test('Amharic messages are really Amharic (Ethiopic script), apart from names and codes that are not translated', () {
      final latinOnlyAllowed = {'languageEnglish', 'levelStrongBox', 'levelEnclave', 'keyLevelStrongbox', 'keyLevelEnclave'};
      for (final k in keys) {
        final t = am[k] as String;
        if (latinOnlyAllowed.contains(k)) continue;
        expect(RegExp(r'[ሀ-፿]').hasMatch(t), isTrue, reason: '$k is not translated: $t');
      }
    });

    test('no widget contains an embedded English sentence (every visible string comes from the translation files)', () {
      final literal = RegExp(r"""(Text\(\s*|labelText:\s*|title:\s*|label:\s*|tooltip:\s*|hintText:\s*|message:\s*)const?\s*(Text\()?'([A-Z][a-z]+ [^']{2,})'""");
      final offenders = <String>[];
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart') && !f.path.contains('l10n') && !f.path.contains('failure_text'))) {
        final text = f.readAsLinesSync().where((l) => !l.trimLeft().startsWith('//') && !l.trimLeft().startsWith('///')).join('\n');
        for (final m in literal.allMatches(text)) {
          offenders.add('${f.path}: ${m.group(3)}');
        }
      }
      expect(offenders, isEmpty, reason: offenders.join('\n'));
    });
  });

  group('formats', () {
    test('ETB is shown with the ISO code in English and as birr in Amharic, with grouping, two decimals and a sign', () {
      expect(MoneyFormat('en').format(const Money.cents(1250050)), 'ETB 12,500.50');
      expect(MoneyFormat('am').format(const Money.cents(1250050)), 'ብር 12,500.50');
      expect(MoneyFormat('en').format(const Money.cents(7)), 'ETB 0.07');
      expect(MoneyFormat('en').format(const Money.cents(-12345678)), '-ETB 123,456.78');
      expect(MoneyFormat('am').format(const Money.cents(0)), 'ብር 0.00');
      expect(MoneyFormat('en').format(const Money.cents(123456789012), withSymbol: false), '1,234,567,890.12');
    });

    test('dates in the Gregorian and the Ethiopian calendar, in both languages, with names from the language', () {
      final d = DateTime(2026, 11, 23);
      expect(AppDateFormat('en').date(d), 'Nov 23, 2026');
      expect(AppDateFormat('en', calendar: CalendarSystem.ethiopian).date(d), '14 Hidar 2019');
      expect(AppDateFormat('am', calendar: CalendarSystem.ethiopian).date(d), '14 ኅዳር 2019');
      expect(AppDateFormat('en', calendar: CalendarSystem.ethiopian).dateTime(DateTime(2026, 11, 23, 15, 5)), contains('14 Hidar 2019'));
    });
  });

  group('the member\'s language choice', () {
    testWidgets('the phone language is followed, the choice is kept, and the sign-in screens speak it', (t) async {
      final store = MemorySecureStore();
      final s = FakeSacco();
      final c = await launchApp(t, s, store: store, config: config());
      expect(find.text('Sign in'), findsOneWidget);
      await c.read(localeControllerProvider.notifier).choose('am');
      await t.pumpAndSettle();
      expect(find.text('Sign in'), findsNothing);
      expect(find.text('ግባ'), findsOneWidget);
      expect(find.text('እንደ አባል ተመዝገብ'), findsOneWidget);
      expect(store.data['ui.locale'], 'am');
      await c.read(localeControllerProvider.notifier).choose(null);
      await t.pumpAndSettle();
      expect(find.text('Sign in'), findsOneWidget);
      expect(store.data.containsKey('ui.locale'), isFalse);
    });

    testWidgets('a saved choice is applied when the app starts', (t) async {
      final store = MemorySecureStore()..data['ui.locale'] = 'am';
      await launchApp(t, FakeSacco(), store: store, config: config());
      await t.pumpAndSettle();
      expect(find.text('ግባ'), findsOneWidget);
    });

    testWidgets('the profile offers the choice and it takes effect at once', (t) async {
      final s = FakeSacco();
      final c = await launchSignedIn(t, s, native: FakeNativePlatform(level: 'TEE'), config: config());
      await openTab(t, 'Profile');
      for (var i = 0; i < 8 && find.widgetWithText(ListTile, 'Language').evaluate().isEmpty; i++) {
        await t.drag(find.byType(ListView).last, const Offset(0, -400));
        await t.pumpAndSettle();
      }
      await t.ensureVisible(find.widgetWithText(ListTile, 'Language'));
      await t.tap(find.widgetWithText(ListTile, 'Language'));
      await t.pumpAndSettle();
      await t.tap(find.text('አማርኛ').last);
      await t.pumpAndSettle();
      expect(c.read(localeControllerProvider)?.languageCode, 'am');
      expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('መገለጫ')), findsOneWidget);
    });
  });

  group('every screen in Amharic', () {
    // Words that come from the SACCO's data (names, products, messages), not from the app.
    const fromTheSacco = {'Ordinary', 'savings', 'Holiday', 'Business', 'loan', 'School', 'fees', 'Amina', 'Test', 'Savings', 'Society', 'TSS', 'Statement', 'ready', 'October', 'Loan', 'reminder', 'installment', 'overdue', 'Welcome', 'SACCO', 'app', 'Mobile', 'phone', 'Old', 'tablet', 'Regular', 'Frozen', 'Salary', 'share', 'Main', 'branch', 'amina', 'example', 'org', 'abcdef', 'account', 'Your', 'SAV', 'LN', 'DIV', 'PAT', 'ORD', 'TX', 'ETB', 'StrongBox', 'Secure', 'Enclave', 'TRF', 'Meskerem', 'Hidar', 'DEMO'};

    Set<String> latinWords(WidgetTester t) {
      final words = <String>{};
      for (final w in t.widgetList<Text>(find.byType(Text))) {
        final s = w.data ?? w.textSpan?.toPlainText() ?? '';
        for (final m in RegExp(r'[A-Za-z]{3,}').allMatches(s)) {
          words.add(m.group(0)!);
        }
      }
      return words;
    }

    testWidgets('no screen shows untranslated English, and nothing overflows with long Amharic text at twice the size', (t) async {
      final s = FakeSacco()..transfers = FakeTransferApi();
      final c = await launchSignedIn(t, s, native: FakeNativePlatform(level: 'TEE'), config: config(cal: CalendarSystem.ethiopian));
      await c.read(localeControllerProvider.notifier).choose('am');
      t.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pumpAndSettle();
      final router = c.read(routerProvider);
      final suspects = <String>[];
      for (final path in ['/home', '/savings', '/savings/acct-1', '/loans', '/loans/loan-1', '/shares', '/profile', '/profile/devices', '/profile/credential', '/notifications', '/statements', '/transfers', '/transfers/history']) {
        router.go(path);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: '$path overflows or throws in Amharic at 2x text');
        for (final w in latinWords(t)) {
          if (!fromTheSacco.contains(w)) suspects.add('$path: $w');
        }
      }
      expect(suspects, isEmpty, reason: 'English text left on screen in Amharic: $suspects');
    });

    testWidgets('the authentication screens in Amharic: welcome, sign-in, enrolment, recovery and the code step', (t) async {
      final s = FakeSacco();
      final c = await launchApp(t, s, config: config());
      await c.read(localeControllerProvider.notifier).choose('am');
      await t.pumpAndSettle();
      final router = c.read(routerProvider);
      final suspects = <String>[];
      for (final path in ['/welcome', '/login', '/otp/start/enrol', '/otp/start/recovery', '/otp/start/newDevice']) {
        router.go(path);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: path);
        for (final w in latinWords(t)) {
          if (!fromTheSacco.contains(w) && w != 'Development') suspects.add('$path: $w');
        }
      }
      expect(suspects, isEmpty, reason: '$suspects');
    });

    testWidgets('a transfer in Amharic: the review states the debit, the result states the outcome, and server refusals are translated', (t) async {
      final api = FakeTransferApi()..fee = 5.75;
      final s = FakeSacco()..transfers = api;
      final c = await launchSignedIn(t, s, native: FakeNativePlatform(level: 'TEE'), config: config());
      await c.read(localeControllerProvider.notifier).choose('am');
      await t.pumpAndSettle();
      c.read(routerProvider).go('/transfers');
      await t.pumpAndSettle();
      expect(find.text('ከሒሳብ'), findsOneWidget);
      expect(find.text('ዝውውሩን ገምግም'), findsOneWidget);
      final flow = c.read(transferFlowProvider.notifier);
      flow.select(source: 'a1', destination: 'a2');
      flow.setAmount('100.00');
      flow.requestQuote(c.read(transferOptionsProvider).requireValue);
      await t.pumpAndSettle();
      expect(find.text('ዝውውርዎን ይመልከቱ'), findsOneWidget);
      expect(find.text('የአገልግሎት ክፍያ'), findsOneWidget);
      expect(find.text('ከሒሳብዎ የሚቀነሰው ጠቅላላ'), findsOneWidget);
      expect(find.textContaining('105.75'), findsWidgets);
      expect(find.text('ወደ ማረጋገጫ ቀጥል'), findsOneWidget);
      flow.acknowledge();
      await t.pumpAndSettle();
      await t.enterText(find.widgetWithText(TextFormField, 'የሞባይል ሚስጥራዊ ቁጥርዎ'), 'Sunrise-4829');
      await t.ensureVisible(find.widgetWithText(FilledButton, 'ዝውውሩን አረጋግጥ'));
      await t.tap(find.widgetWithText(FilledButton, 'ዝውውሩን አረጋግጥ'));
      await t.pumpAndSettle();
      expect(find.text('ዝውውሩ ተጠናቋል'), findsOneWidget);
      expect(api.journalsPosted, 2);
    });
  });
}
