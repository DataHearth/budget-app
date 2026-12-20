import 'dart:math' as math;

import '../core/month.dart';
import '../data/database.dart';
import 'budget_math.dart';

/// How often a scheduled transaction comes back. Stored by [name].
enum Repeat { week, twoWeeks, month, quarter, year }

Repeat? repeatOf(String? name) =>
    Repeat.values.where((r) => r.name == name).firstOrNull;

/// The occurrence that follows [date], or null for what happens once.
/// Monthly and longer repetitions fall on [day], or on the last day of a
/// month too short for it.
DateTime? nextOccurrence(DateTime date, Repeat? every, {int? day}) {
  DateTime months(int count) {
    final first = DateTime(date.year, date.month + count);
    final last = DateTime(first.year, first.month + 1, 0).day;
    return DateTime(first.year, first.month, math.min(day ?? date.day, last));
  }

  return switch (every) {
    null => null,
    Repeat.week => DateTime(date.year, date.month, date.day + 7),
    Repeat.twoWeeks => DateTime(date.year, date.month, date.day + 14),
    Repeat.month => months(1),
    Repeat.quarter => months(3),
    Repeat.year => months(12),
  };
}

/// The days [s] falls on, from its next occurrence through [last].
List<DateTime> occurrences(ScheduledRow s, DateTime last) {
  final days = <DateTime>[];
  final every = repeatOf(s.every);
  for (
    DateTime? d = s.date == null ? null : parseDay(s.date!);
    d != null && !d.isAfter(last);
    d = nextOccurrence(d, every, day: s.day)
  ) {
    days.add(d);
  }
  return days;
}

/// The [count] occurrences of [s] after its next one.
List<DateTime> laterOccurrences(ScheduledRow s, int count) {
  final every = repeatOf(s.every);
  final days = <DateTime>[];
  var d = s.date == null ? null : parseDay(s.date!);
  while (days.length < count) {
    d = d == null ? null : nextOccurrence(d, every, day: s.day);
    if (d == null) break;
    days.add(d);
  }
  return days;
}

/// The scheduled transactions still to come, soonest first.
List<ScheduledRow> upcoming(BudgetData data, {String? accountId}) {
  final live = {
    for (final a in data.accounts)
      if (!a.deleted) a.id,
  };
  return [
    for (final s in data.scheduled)
      if (!s.deleted &&
          s.date != null &&
          live.contains(s.accountId) &&
          (accountId == null || s.accountId == accountId))
        s,
  ]..sort((a, b) {
    final byDate = a.date!.compareTo(b.date!);
    if (byDate != 0) return byDate;
    final byPayee = a.payee.compareTo(b.payee);
    return byPayee != 0 ? byPayee : a.id.compareTo(b.id);
  });
}

/// What the scheduled transactions bring in and take out from [today]
/// through [days] days later, each occurrence counted.
typedef Forecast = ({int inflow, int outflow, int count, DateTime until});

Forecast forecast(List<ScheduledRow> scheduled, DateTime today, int days) {
  final from = DateTime(today.year, today.month, today.day);
  final until = DateTime(today.year, today.month, today.day + days);
  var inflow = 0;
  var outflow = 0;
  var count = 0;
  for (final s in scheduled) {
    for (final d in occurrences(s, until)) {
      if (d.isBefore(from)) continue;
      count++;
      if (s.amount > 0) {
        inflow += s.amount;
      } else {
        outflow += s.amount;
      }
    }
  }
  return (inflow: inflow, outflow: outflow, count: count, until: until);
}
