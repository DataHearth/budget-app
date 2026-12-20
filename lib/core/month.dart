/// A calendar month, the unit the budget is planned in.
class Month implements Comparable<Month> {
  const Month(this.year, this.month);

  Month.of(DateTime date) : year = date.year, month = date.month;

  /// Parses `YYYY-MM`, or the leading part of a `YYYY-MM-DD` date.
  factory Month.parse(String text) {
    return Month(
      int.parse(text.substring(0, 4)),
      int.parse(text.substring(5, 7)),
    );
  }

  final int year;

  /// 1 to 12.
  final int month;

  String get key => '$year-${month.toString().padLeft(2, '0')}';

  Month get next => month == 12 ? Month(year + 1, 1) : Month(year, month + 1);

  Month get previous =>
      month == 1 ? Month(year - 1, 12) : Month(year, month - 1);

  /// Whole months from this one to [other]; negative when [other] is earlier.
  int monthsUntil(Month other) =>
      (other.year - year) * 12 + other.month - month;

  @override
  int compareTo(Month other) => -monthsUntil(other);

  @override
  bool operator ==(Object other) =>
      other is Month && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => key;
}

/// `YYYY-MM-DD`, the form dates are stored in.
String dayKey(DateTime date) =>
    '${date.year}-${'${date.month}'.padLeft(2, '0')}-${'${date.day}'.padLeft(2, '0')}';

DateTime parseDay(String key) => DateTime(
  int.parse(key.substring(0, 4)),
  int.parse(key.substring(5, 7)),
  int.parse(key.substring(8, 10)),
);
