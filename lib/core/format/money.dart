import 'package:intl/intl.dart';

/// An amount for display only. The API sends two-decimal numbers; this keeps them as whole cents so
/// nothing is re-calculated, accumulated or rounded differently on the phone. It has no arithmetic.
class Money {
  const Money.cents(this.cents);
  factory Money.fromJson(Object? v) => Money.cents(v is num ? (v * 100).round() : 0);
  final int cents;
  bool get isNegative => cents < 0;
  bool get isZero => cents == 0;
  @override
  bool operator ==(Object other) => other is Money && other.cents == cents;
  @override
  int get hashCode => cents.hashCode;
  @override
  String toString() => 'Money[redacted]';
}

/// ETB formatting: "ETB 1,234.50" (the ISO code, unambiguous on a statement) with the grouping and
/// separators of the active locale. Amharic uses the word birr as the symbol.
class MoneyFormat {
  MoneyFormat(this.locale, {this.currencyCode = 'ETB'});
  final String locale;
  final String currencyCode;

  String get symbol => locale.startsWith('am') ? 'ብር' : currencyCode;

  String format(Money m, {bool withSymbol = true}) {
    final abs = m.cents.abs();
    final whole = abs ~/ 100, frac = abs % 100;
    final nf = NumberFormat.decimalPattern(locale);
    final text = '${nf.format(whole)}${nf.symbols.DECIMAL_SEP}${frac.toString().padLeft(2, '0')}';
    final sign = m.cents < 0 ? '-' : '';
    return withSymbol ? '$sign$symbol $text' : '$sign$text';
  }
}
