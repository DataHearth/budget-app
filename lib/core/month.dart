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

  /// The month [months] after this one, before it when negative.
  Month plus(int months) => Month.of(DateTime(year, month + months));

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

/// Calendar days from [from] to [to]. Counted on UTC dates: across a change
/// of daylight saving time, local midnights are 23 or 25 hours apart, and
/// [Duration.inDays] would then miss a day.
int daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

/// The weekday weeks start on, [DateTime.monday] or [DateTime.sunday]. Set
/// from the budget's settings when they load or change, like `moneyFormat`.
int firstWeekday = DateTime.monday;

/// Where [date] falls in a week that starts on [firstWeekday]: 0 to 6.
int weekColumn(DateTime date) => (date.weekday - firstWeekday) % 7;

/// The first day of the week holding [date].
DateTime startOfWeek(DateTime date) =>
    DateTime(date.year, date.month, date.day - weekColumn(date));

/// [mondayFirst], seven entries from Monday to Sunday, reordered to start on
/// [firstWeekday].
List<T> inWeekOrder<T>(List<T> mondayFirst) => [
  for (var i = 0; i < 7; i++) mondayFirst[(firstWeekday - 1 + i) % 7],
];

/// The latest day a budget month can start on: every month has it.
const lastMonthStart = 28;

/// The budget month [date] belongs to, when budget months start on day
/// [startDay] of the calendar month. A budget month is named after the
/// calendar month most of its days fall in: starting on the 25th, December
/// runs from 25 November to 24 December; starting on the 10th, it runs from
/// 10 December to 9 January.
Month budgetMonthOf(DateTime date, int startDay) {
  final calendar = Month.of(date);
  if (startDay <= 1) return calendar;
  final opening = date.day >= startDay ? calendar : calendar.previous;
  return startDay > 15 ? opening.next : opening;
}

/// The first and last days of budget [month], as [budgetMonthOf] counts them.
({DateTime first, DateTime last}) monthPeriod(Month month, int startDay) {
  if (startDay <= 1) {
    return (
      first: DateTime(month.year, month.month),
      last: DateTime(month.year, month.month + 1, 0),
    );
  }
  final opening = startDay > 15 ? month.previous : month;
  return (
    first: DateTime(opening.year, opening.month, startDay),
    last: DateTime(opening.year, opening.month + 1, startDay - 1),
  );
}
