import 'package:intl/intl.dart';

import 'ethiopian_date.dart';

enum CalendarSystem { gregorian, ethiopian }

/// Dates as the member reads them. The API's dates are business dates (plain `yyyy-MM-dd`) or
/// instants; both are shown in the calendar the SACCO's installation chooses. Ethiopian dates are
/// converted exactly; month names come from the locale (English transliteration or Amharic).
class AppDateFormat {
  AppDateFormat(this.locale, {this.calendar = CalendarSystem.gregorian});
  final String locale;
  final CalendarSystem calendar;

  bool get _am => locale.startsWith('am');

  /// "17 Nov 2026" or "8 Hidar 2019".
  String date(DateTime d) {
    if (calendar == CalendarSystem.ethiopian) {
      final e = EthiopianDate.fromGregorian(d);
      final names = _am ? EthiopianDate.monthsAm : EthiopianDate.monthsEn;
      return '${e.day} ${names[e.month - 1]} ${e.year}';
    }
    return DateFormat.yMMMd(locale).format(d);
  }

  String dateTime(DateTime d) => '${date(d)}, ${DateFormat.jm(locale).format(d)}';

  /// Parses an API date (`2026-11-17`) without any time-zone shift.
  static DateTime? parseDate(Object? v) {
    if (v is! String || v.length < 10) return null;
    final p = DateTime.tryParse(v.substring(0, 10));
    return p == null ? null : DateTime(p.year, p.month, p.day);
  }

  /// Parses an API instant and converts it to the phone's local time.
  static DateTime? parseInstant(Object? v) => v is String ? DateTime.tryParse(v)?.toLocal() : null;

  /// `yyyy-MM-dd` for query parameters (always Gregorian: that is the API's form).
  static String apiDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
