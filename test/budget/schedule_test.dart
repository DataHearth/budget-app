import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/budget/schedule.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/data/database.dart';

ScheduledRow _row(
  String date, {
  String id = 's',
  Repeat? every,
  int amount = -1000,
  int? day,
  String account = 'a',
  bool deleted = false,
}) => ScheduledRow(
  id: id,
  accountId: account,
  date: date,
  payee: id,
  memo: '',
  amount: amount,
  inflow: false,
  every: every?.name,
  day: day ?? int.parse(date.substring(8)),
  deleted: deleted,
);

void main() {
  group('the next occurrence', () {
    test('a one-off has none', () {
      expect(nextOccurrence(DateTime(2026, 12, 28), null), isNull);
    });

    test('weeks are counted in days, across the year', () {
      expect(
        nextOccurrence(DateTime(2026, 12, 28), Repeat.week),
        DateTime(2027, 1, 4),
      );
      expect(
        nextOccurrence(DateTime(2026, 12, 28), Repeat.twoWeeks),
        DateTime(2027, 1, 11),
      );
    });

    test('a 31st falls back in short months and comes back after', () {
      final feb = nextOccurrence(DateTime(2027, 1, 31), Repeat.month, day: 31);
      expect(feb, DateTime(2027, 2, 28));
      expect(
        nextOccurrence(feb!, Repeat.month, day: 31),
        DateTime(2027, 3, 31),
      );
      expect(
        nextOccurrence(DateTime(2026, 11, 30), Repeat.quarter, day: 31),
        DateTime(2027, 2, 28),
      );
      expect(
        nextOccurrence(DateTime(2028, 2, 29), Repeat.year, day: 29),
        DateTime(2029, 2, 28),
      );
    });
  });

  test('occurrences run from the next date through the last day asked', () {
    final rent = _row('2026-12-28', every: Repeat.month);
    expect(occurrences(rent, DateTime(2027, 2, 27)), [
      DateTime(2026, 12, 28),
      DateTime(2027, 1, 28),
    ]);
    expect(laterOccurrences(rent, 2), [
      DateTime(2027, 1, 28),
      DateTime(2027, 2, 28),
    ]);
    expect(laterOccurrences(_row('2026-12-28'), 3), isEmpty);
  });

  test('the forecast counts each occurrence within the window', () {
    final f = forecast(
      [
        _row('2026-12-22', id: 'gym', every: Repeat.week),
        _row('2026-12-28', id: 'pay', amount: 295000, every: Repeat.month),
        _row('2027-04-14', id: 'moto', amount: -48000, every: Repeat.year),
      ],
      DateTime(2026, 12, 20, 15, 30),
      30,
    );
    expect(f.until, DateTime(2027, 1, 19));
    // Five weeks at the gym and one pay day; the bike insurance is later.
    expect(f.count, 6);
    expect(f.inflow, 295000);
    expect(f.outflow, -5000);
  });

  test('upcoming leaves out deleted rows and deleted accounts', () {
    const live = AccountRow(
      id: 'a',
      name: 'A',
      kind: 'cash',
      deleted: false,
      pinned: false,
    );
    const gone = AccountRow(
      id: 'b',
      name: 'B',
      kind: 'cash',
      deleted: true,
      pinned: false,
    );
    final data = BudgetData(
      groups: const [],
      categories: const [],
      assignments: const [],
      accounts: const [live, gone],
      transactions: const [],
      scheduled: [
        _row('2027-01-05', id: 'later'),
        _row('2026-12-28', id: 'first'),
        _row('2026-12-21', id: 'deleted', deleted: true),
        _row('2026-12-21', id: 'orphan', account: 'b'),
      ],
    );
    expect(upcoming(data).map((s) => s.id), ['first', 'later']);
    expect(upcoming(data, accountId: 'b'), isEmpty);
  });

  test('days between two dates ignore summer time', () {
    // France moves to summer time on 28 March 2027 and back on 31 October.
    expect(daysBetween(DateTime(2027, 3, 20), DateTime(2027, 4, 5)), 16);
    expect(daysBetween(DateTime(2027, 10, 20), DateTime(2027, 11, 5)), 16);
    expect(daysBetween(DateTime(2027, 1, 5, 23), DateTime(2027, 1, 5)), 0);
    expect(daysBetween(DateTime(2027, 1, 5), DateTime(2026, 12, 20)), -16);
  });
}
