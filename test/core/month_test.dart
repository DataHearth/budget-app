import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/core/month.dart';

void main() {
  tearDown(() => firstWeekday = DateTime.monday);

  group('budget months', () {
    test('starting on the 1st are calendar months', () {
      expect(budgetMonthOf(DateTime(2026, 12, 1), 1), const Month(2026, 12));
      expect(budgetMonthOf(DateTime(2026, 12, 31), 1), const Month(2026, 12));
      expect(monthPeriod(const Month(2027, 2), 1), (
        first: DateTime(2027, 2),
        last: DateTime(2027, 2, 28),
      ));
    });

    test('starting late are named after the month they end in', () {
      expect(budgetMonthOf(DateTime(2026, 11, 24), 25), const Month(2026, 11));
      expect(budgetMonthOf(DateTime(2026, 11, 25), 25), const Month(2026, 12));
      expect(budgetMonthOf(DateTime(2026, 12, 24), 25), const Month(2026, 12));
      expect(budgetMonthOf(DateTime(2026, 12, 25), 25), const Month(2027, 1));
      expect(monthPeriod(const Month(2027, 1), 25), (
        first: DateTime(2026, 12, 25),
        last: DateTime(2027, 1, 24),
      ));
    });

    test('starting early are named after the month they start in', () {
      expect(budgetMonthOf(DateTime(2026, 12, 9), 10), const Month(2026, 11));
      expect(budgetMonthOf(DateTime(2026, 12, 10), 10), const Month(2026, 12));
      expect(budgetMonthOf(DateTime(2027, 1, 9), 10), const Month(2026, 12));
      expect(monthPeriod(const Month(2026, 12), 10), (
        first: DateTime(2026, 12, 10),
        last: DateTime(2027, 1, 9),
      ));
    });

    test('every day falls in the period of its own month', () {
      for (final start in [1, 2, 15, 16, 28]) {
        for (
          var d = DateTime(2026, 1, 1);
          d.year < 2028;
          d = DateTime(d.year, d.month, d.day + 1)
        ) {
          final p = monthPeriod(budgetMonthOf(d, start), start);
          expect(
            !d.isBefore(p.first) && !d.isAfter(p.last),
            isTrue,
            reason: '$d, from the $start',
          );
        }
      }
    });
  });

  group('weeks', () {
    test('start on Monday by default', () {
      final sunday = DateTime(2026, 12, 20);
      expect(weekColumn(sunday), 6);
      expect(startOfWeek(sunday), DateTime(2026, 12, 14));
      expect(inWeekOrder(['L', 'M', 'M', 'J', 'V', 'S', 'D']).first, 'L');
    });

    test('can start on Sunday', () {
      firstWeekday = DateTime.sunday;
      final sunday = DateTime(2026, 12, 20);
      expect(weekColumn(sunday), 0);
      expect(weekColumn(DateTime(2026, 12, 26)), 6);
      expect(startOfWeek(DateTime(2026, 12, 23)), sunday);
      expect(inWeekOrder(['L', 'M', 'M', 'J', 'V', 'S', 'D']), [
        'D',
        'L',
        'M',
        'M',
        'J',
        'V',
        'S',
      ]);
    });
  });
}
