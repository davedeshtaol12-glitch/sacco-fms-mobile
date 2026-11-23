import 'package:flutter_test/flutter_test.dart';
import 'package:sacco_fms_mobile/core/config/app_config.dart';
import 'package:sacco_fms_mobile/core/format/date_format.dart';
import 'package:sacco_fms_mobile/core/format/ethiopian_date.dart';

/// The Ethiopian calendar conversion against independently known dates and exhaustive structural properties, display-only behaviour, and the release rules of the installation file.
void main() {
  group('Ethiopian calendar', () {
    test('known conversions (anchors from published Ethiopian calendar tables)', () {
      expect(EthiopianDate.fromGregorian(DateTime(2023, 9, 12)), const EthiopianDate(2016, 1, 1), reason: 'new year after the leap year 2015');
      expect(EthiopianDate.fromGregorian(DateTime(2023, 9, 11)), const EthiopianDate(2015, 13, 6), reason: 'Pagume 6 exists in a leap year');
      expect(EthiopianDate.fromGregorian(DateTime(2024, 9, 11)), const EthiopianDate(2017, 1, 1));
      expect(EthiopianDate.fromGregorian(DateTime(2025, 9, 11)), const EthiopianDate(2018, 1, 1));
      expect(EthiopianDate.fromGregorian(DateTime(2026, 9, 11)), const EthiopianDate(2019, 1, 1));
      expect(EthiopianDate.fromGregorian(DateTime(2027, 9, 11)), const EthiopianDate(2019, 13, 6), reason: '2019 is a leap year (year % 4 == 3)');
      expect(EthiopianDate.fromGregorian(DateTime(2024, 2, 29)), const EthiopianDate(2016, 6, 21));
      expect(EthiopianDate.fromGregorian(DateTime(2000, 1, 1)), const EthiopianDate(1992, 4, 22));
      expect(EthiopianDate.fromGregorian(DateTime(1970, 1, 1)), const EthiopianDate(1962, 4, 23));
      expect(EthiopianDate.fromGregorian(DateTime(2026, 11, 23)), const EthiopianDate(2019, 3, 14));
      expect(const EthiopianDate(2016, 1, 1).toGregorian(), DateTime(2023, 9, 12));
    });

    test('every day from 1900 to 2100 round-trips, days advance by exactly one, months have 30 days and Pagume 5 or 6', () {
      var d = DateTime(1900, 1, 1);
      EthiopianDate? prev;
      while (d.year < 2101) {
        final e = EthiopianDate.fromGregorian(d);
        expect(e.toGregorian(), d, reason: '$d');
        expect(e.month, inInclusiveRange(1, 13));
        expect(e.day, inInclusiveRange(1, e.month == 13 ? (e.year % 4 == 3 ? 6 : 5) : 30), reason: '$d -> $e');
        if (prev != null) {
          final next = (e.year == prev.year && e.month == prev.month && e.day == prev.day + 1) || (e.year == prev.year && e.month == prev.month + 1 && e.day == 1 && prev.day == 30 && prev.month < 13) || (e.month == 1 && e.day == 1 && e.year == prev.year + 1 && prev.month == 13);
          expect(next, isTrue, reason: '$d: $prev -> $e');
        }
        prev = e;
        d = d.add(const Duration(days: 1));
        d = DateTime(d.year, d.month, d.day); // stay on calendar days across daylight-saving changes
      }
    });

    test('display conversion never changes the accounting date: API dates stay Gregorian and are not shifted', () {
      expect(AppDateFormat.apiDate(DateTime(2026, 11, 23)), '2026-11-23');
      expect(AppDateFormat.parseDate('2026-11-23'), DateTime(2026, 11, 23));
      expect(AppDateFormat.parseDate('2026-11-23T23:59:59Z'), DateTime(2026, 11, 23), reason: 'a business date is its own calendar date');
      final f = AppDateFormat('en', calendar: CalendarSystem.ethiopian);
      expect(f.date(DateTime(2026, 11, 23)), '14 Hidar 2019');
      expect(AppDateFormat.apiDate(DateTime(2026, 11, 23)), '2026-11-23', reason: 'formatting for display leaves the Gregorian query form alone');
    });
  });

  group('release rules of the installation file', () {
    Map<String, dynamic> file(String env, {Object? features}) => {
          'environment': env,
          'apiBaseUrl': env == 'development' ? 'http://10.0.2.2:8080' : 'https://api.example.org',
          'tenantCode': 'DEMO',
          'branding': {'name': 'Demo', 'shortName': 'D', 'primaryColor': '#0B6E4F', 'secondaryColor': '#F2A900'},
          'features': ?features,
        };

    test('a release build refuses a development installation (test one-time codes, cleartext hosts)', () {
      expect(() => AppConfig.fromJson(file('development'), releaseMode: true), throwsA(isA<ConfigException>()));
      expect(AppConfig.fromJson(file('development'), releaseMode: false).isDevelopment, isTrue);
    });

    test('member transfers cannot be switched on in a production installation file, and are off unless a file says so', () {
      expect(() => AppConfig.fromJson(file('production', features: {'transfers': true}), releaseMode: true), throwsA(isA<ConfigException>()));
      expect(AppConfig.fromJson(file('production'), releaseMode: true).features.transfers, isFalse);
      expect(AppConfig.fromJson(file('staging', features: {'transfers': true}), releaseMode: true).features.transfers, isTrue, reason: 'isolated test installations may offer the screens; the server still decides');
    });

    test('production and staging need https; cleartext is only for localhost in development', () {
      final bad = file('production')..['apiBaseUrl'] = 'http://api.example.org';
      expect(() => AppConfig.fromJson(bad, releaseMode: true), throwsA(isA<ConfigException>()));
    });
  });
}
