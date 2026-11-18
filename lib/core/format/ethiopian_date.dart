/// A date in the Ethiopian calendar (Amete Mihret era): 12 months of 30 days and Pagume of 5 days
/// (6 in a leap year). Converted through the Julian day number, which is exact for every date.
class EthiopianDate {
  const EthiopianDate(this.year, this.month, this.day);
  final int year;
  final int month; // 1 = Meskerem ... 13 = Pagume
  final int day;

  static const int _epoch = 1723856; // Julian day number of 1 Meskerem 1 (Amete Mihret)

  static int _jdnFromGregorian(int y, int m, int d) {
    final a = (14 - m) ~/ 12, yy = y + 4800 - a, mm = m + 12 * a - 3;
    return d + (153 * mm + 2) ~/ 5 + 365 * yy + yy ~/ 4 - yy ~/ 100 + yy ~/ 400 - 32045;
  }

  /// The Ethiopian date of a Gregorian calendar date (the date's own year, month and day; time zones are the caller's concern).
  factory EthiopianDate.fromGregorian(DateTime d) {
    final jdn = _jdnFromGregorian(d.year, d.month, d.day);
    final r = (jdn - _epoch) % 1461;
    final n = (r % 365) + 365 * (r ~/ 1460);
    final year = 4 * ((jdn - _epoch) ~/ 1461) + r ~/ 365 - r ~/ 1460;
    return EthiopianDate(year, n ~/ 30 + 1, n % 30 + 1);
  }

  /// The Gregorian date of this Ethiopian date.
  DateTime toGregorian() {
    final jdn = _epoch + 365 * year + year ~/ 4 + 30 * (month - 1) + day - 1;
    final a = jdn + 32044, b = (4 * a + 3) ~/ 146097, c = a - 146097 * b ~/ 4;
    final dd = (4 * c + 3) ~/ 1461, e = c - 1461 * dd ~/ 4, m = (5 * e + 2) ~/ 153;
    return DateTime(100 * b + dd - 4800 + m ~/ 10, m + 3 - 12 * (m ~/ 10), e - (153 * m + 2) ~/ 5 + 1);
  }

  static const monthsEn = ['Meskerem', 'Tikimt', 'Hidar', 'Tahsas', 'Tir', 'Yekatit', 'Megabit', 'Miazia', 'Genbot', 'Sene', 'Hamle', 'Nehase', 'Pagume'];
  static const monthsAm = ['መስከረም', 'ጥቅምት', 'ኅዳር', 'ታኅሣሥ', 'ጥር', 'የካቲት', 'መጋቢት', 'ሚያዝያ', 'ግንቦት', 'ሰኔ', 'ሐምሌ', 'ነሐሴ', 'ጳጉሜን'];

  @override
  bool operator ==(Object other) => other is EthiopianDate && other.year == year && other.month == month && other.day == day;
  @override
  int get hashCode => Object.hash(year, month, day);
  @override
  String toString() => '$year-$month-$day';
}
