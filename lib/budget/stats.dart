import 'dart:math' as math;

import '../core/month.dart';
import '../data/database.dart';
import 'budget_math.dart';
import 'schedule.dart';
import 'split.dart';

/// Days in [month].
int daysIn(Month month) => DateTime(month.year, month.month + 1, 0).day;

DateTime firstDay(Month month) => DateTime(month.year, month.month);

DateTime lastDay(Month month) =>
    DateTime(month.year, month.month, daysIn(month));

/// [count] months ending with [last], oldest first.
List<Month> monthsUpTo(Month last, int count) {
  final months = <Month>[last];
  while (months.length < count) {
    months.insert(0, months.first.previous);
  }
  return months;
}

Set<String> _budgetAccounts(BudgetData data) => {
  for (final a in data.accounts)
    if (!a.deleted && a.kind != 'tracking') a.id,
};

bool _isRecurringCharge(ScheduledRow s) =>
    !s.deleted &&
    s.every != null &&
    s.amount < 0 &&
    !s.inflow &&
    s.transferAccountId == null;

/// What left a budget account to be spent: on a category, or without one.
class Spend {
  const Spend({
    required this.date,
    required this.amount,
    required this.categoryId,
    required this.accountId,
    required this.payee,
    required this.fixed,
  });

  final DateTime date;

  /// Positive for money spent, negative for a refund.
  final int amount;

  /// Null for money that left without a category.
  final String? categoryId;
  final String accountId;
  final String payee;

  /// A payment of a recurring scheduled charge: entered from it, or paid to
  /// the same payee for the same category. Everything else is day-to-day
  /// spending.
  final bool fixed;
}

/// Every line of spending of the budget. Transfers between budget accounts,
/// opening balances and income are not spending.
List<Spend> spendingLines(BudgetData data) {
  final budget = _budgetAccounts(data);
  final charges = data.scheduled.where(_isRecurringCharge).toList();
  String norm(String payee) => payee.trim().toLowerCase();
  bool fixed(TransactionRow t, String? category) => charges.any(
    (s) =>
        t.id.startsWith('${s.id}|') ||
        (s.categoryId == category &&
            norm(s.payee).isNotEmpty &&
            norm(s.payee) == norm(t.payee)),
  );
  final loose = {for (final t in uncategorized(data)) t.id};
  return [
    for (final t in data.transactions)
      if (!t.deleted &&
          t.date != null &&
          budget.contains(t.accountId) &&
          !t.inflow)
        for (final (category, amount) in [
          for (final s in t.shares) (s.categoryId, s.amount),
          if (loose.contains(t.id)) (null, t.amount),
        ])
          Spend(
            date: parseDay(t.date!),
            amount: -amount,
            categoryId: category,
            accountId: t.accountId!,
            payee: t.payee,
            fixed: fixed(t, category),
          ),
  ];
}

/// The first day anything was spent, or null when nothing ever was.
DateTime? firstSpend(List<Spend> lines) => lines.isEmpty
    ? null
    : lines.map((l) => l.date).reduce((a, b) => a.isBefore(b) ? a : b);

bool _within(DateTime d, DateTime from, DateTime through) =>
    !d.isBefore(from) && !d.isAfter(through);

/// What was spent from [from] through [through], both included.
int spentBetween(Iterable<Spend> lines, DateTime from, DateTime through) =>
    lines
        .where((l) => _within(l.date, from, through))
        .fold(0, (sum, l) => sum + l.amount);

/// What was spent per category over [months]; null stands for the lines
/// without a category.
Map<String?, int> spentByCategory(Iterable<Spend> lines, List<Month> months) {
  final keys = {for (final m in months) m.key};
  final out = <String?, int>{};
  for (final l in lines) {
    if (!keys.contains(Month.of(l.date).key)) continue;
    out[l.categoryId] = (out[l.categoryId] ?? 0) + l.amount;
  }
  return out;
}

/// What was spent each day of [month]: index 0 is unused, so that the
/// spending of the 5th is at index 5.
List<int> spentByDay(
  Iterable<Spend> lines,
  Month month, {
  bool variableOnly = false,
}) {
  final days = List.filled(daysIn(month) + 1, 0);
  for (final l in lines) {
    if (Month.of(l.date) != month || (variableOnly && l.fixed)) continue;
    days[l.date.day] += l.amount;
  }
  return days;
}

/// How many payments were made each day of [month], indexed like
/// [spentByDay]. Refunds are not payments.
List<int> paymentsByDay(Iterable<Spend> lines, Month month) {
  final days = List.filled(daysIn(month) + 1, 0);
  for (final l in lines) {
    if (Month.of(l.date) == month && l.amount > 0) days[l.date.day]++;
  }
  return days;
}

/// Spending added up day by day: index d holds what was spent from the 1st
/// through the d-th.
List<int> cumulative(List<int> byDay) {
  final out = List.filled(byDay.length, 0);
  for (var d = 1; d < byDay.length; d++) {
    out[d] = out[d - 1] + byDay[d];
  }
  return out;
}

/// Income received by the budget accounts during [month]. Opening balances
/// are money the user already had, not income.
int incomeIn(BudgetData data, Month month) {
  final budget = _budgetAccounts(data);
  return data.transactions
      .where(
        (t) =>
            !t.deleted &&
            t.inflow &&
            t.date != null &&
            t.payee != openingPayee &&
            budget.contains(t.accountId) &&
            Month.parse(t.date!) == month,
      )
      .fold(0, (sum, t) => sum + t.amount);
}

/// The balance of every live account at the end of [day].
Map<String, int> balancesOn(BudgetData data, DateTime day) {
  final key = dayKey(day);
  final live = {
    for (final a in data.accounts)
      if (!a.deleted) a.id,
  };
  final out = {for (final id in live) id: 0};
  for (final t in data.transactions) {
    if (t.deleted || t.date == null || !live.contains(t.accountId)) continue;
    if (t.date!.compareTo(key) > 0) continue;
    out[t.accountId!] = out[t.accountId!]! + t.amount;
  }
  return out;
}

/// What the accounts hold and owe, every account counted.
typedef Worth = ({int assets, int debts});

extension WorthNet on Worth {
  int get net => assets - debts;
}

Worth worthOn(BudgetData data, DateTime day) {
  var assets = 0;
  var debts = 0;
  for (final b in balancesOn(data, day).values) {
    if (b > 0) assets += b;
    if (b < 0) debts -= b;
  }
  return (assets: assets, debts: debts);
}

/// What the loans followed outside the budget still owe on [day].
int loansOn(BudgetData data, DateTime day) {
  final tracked = {
    for (final a in data.accounts)
      if (!a.deleted && a.kind == 'tracking') a.id,
  };
  return balancesOn(data, day).entries
      .where((e) => tracked.contains(e.key) && e.value < 0)
      .fold(0, (sum, e) => sum - e.value);
}

/// The day a month is looked at: its last day, or [today] for the month in
/// progress.
DateTime monthCutoff(Month month, DateTime today) =>
    month == Month.of(today) ? _day(today) : lastDay(month);

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// The months of [months] from the one of the first transaction on, so that
/// a history does not start with months the budget did not exist.
List<Month> monthsWithData(BudgetData data, List<Month> months) {
  final dates = data.transactions
      .where((t) => !t.deleted && t.date != null)
      .map((t) => t.date!);
  if (dates.isEmpty) return [months.last];
  final first = Month.parse(dates.reduce((a, b) => a.compareTo(b) < 0 ? a : b));
  final kept = months.where((m) => m.compareTo(first) >= 0).toList();
  return kept.isEmpty ? [months.last] : kept;
}

/// How many days of spending the money of the budget accounts would cover
/// at the end of [month]: their balance over the average daily spending of
/// the three months up to it. Null when nothing was spent in that time.
int? bufferDays(
  BudgetData data,
  List<Spend> lines,
  Month month,
  DateTime today,
) {
  final end = monthCutoff(month, today);
  final start = firstSpend(lines);
  if (start == null) return null;
  final windowStart = firstDay(month.previous.previous);
  final from = start.isAfter(windowStart) ? start : windowStart;
  if (from.isAfter(end)) return null;
  final spent = spentBetween(lines, from, end);
  if (spent <= 0) return null;
  final budget = _budgetAccounts(data);
  final cash = balancesOn(data, end).entries
      .where((e) => budget.contains(e.key))
      .fold(0, (sum, e) => sum + e.value);
  final days = daysBetween(from, end) + 1;
  return math.max(0, (cash * days / spent).floor());
}

/// Day-to-day spending per weekday, Monday first: the average of each
/// weekday from the first of last month, or the first spending if later,
/// through [today]. Recurring charges are left out.
List<int> weekdayAverages(List<Spend> lines, DateTime today) {
  final end = _day(today);
  final start = firstSpend(lines);
  final sums = List.filled(7, 0);
  final counts = List.filled(7, 0);
  if (start == null) return sums;
  final windowStart = DateTime(end.year, end.month - 1);
  final from = start.isAfter(windowStart) ? start : windowStart;
  final byDay = <String, int>{};
  for (final l in lines) {
    if (l.fixed || !_within(l.date, from, end)) continue;
    final key = dayKey(l.date);
    byDay[key] = (byDay[key] ?? 0) + l.amount;
  }
  for (
    var d = from;
    !d.isAfter(end);
    d = DateTime(d.year, d.month, d.day + 1)
  ) {
    sums[d.weekday - 1] += byDay[dayKey(d)] ?? 0;
    counts[d.weekday - 1]++;
  }
  return [
    for (var i = 0; i < 7; i++)
      counts[i] == 0 ? 0 : (sums[i] / counts[i]).round(),
  ];
}

typedef PayeeTotal = ({String payee, int total, int count});

/// The payees most money went to from [from] through [through], largest
/// first. Refunds are left out. An empty payee is kept as an empty name.
List<PayeeTotal> topPayees(
  Iterable<Spend> lines,
  DateTime from,
  DateTime through, {
  required int count,
}) {
  final totals = <String, (int, int)>{};
  for (final l in lines) {
    if (l.amount <= 0 || !_within(l.date, from, through)) continue;
    final name = l.payee.trim();
    final (total, n) = totals[name] ?? (0, 0);
    totals[name] = (total + l.amount, n + 1);
  }
  final out =
      [
        for (final MapEntry(key: payee, value: (total, n)) in totals.entries)
          (payee: payee, total: total, count: n),
      ]..sort((a, b) {
        final byTotal = b.total.compareTo(a.total);
        return byTotal != 0 ? byTotal : a.payee.compareTo(b.payee);
      });
  return out.take(count).toList();
}

/// A scheduled charge that comes back, with what it costs per month.
typedef RecurringCharge = ({ScheduledRow row, Repeat every, int perMonth});

int perMonth(int amount, Repeat every) => switch (every) {
  Repeat.week => (amount * 52 / 12).round(),
  Repeat.twoWeeks => (amount * 26 / 12).round(),
  Repeat.month => amount,
  Repeat.quarter => (amount / 3).round(),
  Repeat.year => (amount / 12).round(),
};

/// The recurring scheduled payments, transfers left out, soonest first.
/// [RecurringCharge.perMonth] is positive.
List<RecurringCharge> recurringCharges(BudgetData data) => [
  for (final s in upcoming(data))
    if (_isRecurringCharge(s))
      (
        row: s,
        every: repeatOf(s.every)!,
        perMonth: perMonth(-s.amount, repeatOf(s.every)!),
      ),
];

/// A category that saves towards an amount over the months ahead, as
/// opposed to one spent from during the month.
bool savesAhead(CategoryRow category, Month month) {
  if (category.goalAmount == null) return false;
  return switch (category.goalKind) {
    'balance' => true,
    'target' ||
    'yearly' => (goalDueMonth(category, month) ?? month).compareTo(month) > 0,
    _ => false,
  };
}

/// When a savings goal is reached at the pace money was given to it lately.
class GoalForecast {
  const GoalForecast({
    required this.line,
    required this.have,
    required this.left,
    required this.rate,
    required this.months,
    required this.monthsWithExtra,
    required this.dueIn,
  });

  final CategoryBudget line;
  final int have;
  final int left;

  /// What the category received per month, on average over the last three.
  final int rate;

  /// Months from this one until the goal is reached; 0 once it is, null
  /// when nothing is put aside for it.
  final int? months;

  /// The same, with a monthly amount added to [rate].
  final int? monthsWithExtra;

  /// Months from this one to the goal's due month; null without one.
  final int? dueIn;

  int get target => line.category.goalAmount!;

  int get share =>
      target <= 0 ? 100 : (100 * have / target).round().clamp(0, 100);

  bool get late => dueIn != null && left > 0 && (months ?? 1 << 30) > dueIn!;
}

/// The average of what [categoryId] received over the three months up to
/// [month], counted from the first month it received anything.
int recentRate(BudgetData data, String categoryId, Month month) {
  final byMonth = <String, int>{};
  String? first;
  for (final a in data.assignments) {
    if (a.categoryId != categoryId || a.month == null) continue;
    byMonth[a.month!] = a.amount;
    if (a.amount != 0 && (first == null || a.month!.compareTo(first) < 0)) {
      first = a.month;
    }
  }
  if (first == null) return 0;
  final months = monthsUpTo(
    month,
    3,
  ).where((m) => m.key.compareTo(first!) >= 0).toList();
  if (months.isEmpty) return 0;
  final total = months.fold(0, (sum, m) => sum + (byMonth[m.key] ?? 0));
  return (total / months.length).round();
}

List<GoalForecast> goalForecasts(
  BudgetData data,
  BudgetMonth budget, {
  int extra = 0,
}) {
  int? monthsAt(int left, int rate) =>
      left <= 0 ? 0 : (rate > 0 ? (left / rate).ceil() : null);
  return [
    for (final line in budget.categories)
      if (savesAhead(line.category, budget.month))
        () {
          final have = math.max(0, line.available);
          final left = math.max(0, line.category.goalAmount! - have);
          final rate = recentRate(data, line.category.id, budget.month);
          final due = line.category.goalKind == 'balance'
              ? null
              : budget.month.monthsUntil(
                  goalDueMonth(line.category, budget.month)!,
                );
          return GoalForecast(
            line: line,
            have: have,
            left: left,
            rate: rate,
            months: monthsAt(left, rate),
            monthsWithExtra: monthsAt(left, rate + extra),
            dueIn: due,
          );
        }(),
  ];
}

/// The month so far: what was spent, and at what pace.
class MonthPace {
  const MonthPace({
    required this.month,
    required this.day,
    required this.byDay,
    required this.spent,
    required this.fixed,
  });

  final Month month;

  /// The day of the month it is, or the last day for a month gone by.
  final int day;
  final List<int> byDay;
  final int spent;

  /// What the recurring charges took.
  final int fixed;

  int get days => daysIn(month);

  List<int> get running => cumulative(byDay);

  /// Day-to-day spending per day so far.
  int get pace => day == 0 ? 0 : ((spent - fixed) / day).round();
}

MonthPace monthPace(List<Spend> lines, Month month, DateTime today) {
  final day = monthCutoff(month, today).day;
  final byDay = spentByDay(lines, month);
  final through = byDay.sublist(0, day + 1);
  final fixed = lines
      .where((l) => l.fixed && Month.of(l.date) == month && l.date.day <= day)
      .fold(0, (sum, l) => sum + l.amount);
  return MonthPace(
    month: month,
    day: day,
    byDay: byDay,
    spent: through.fold(0, (a, b) => a + b),
    fixed: fixed,
  );
}

/// Spending expected by the end of [day] of the month, at [pace] per day
/// from now on, scaled by [factor] to draw a range around it.
int expectedBy(MonthPace now, int pace, int day, [double factor = 1]) =>
    now.spent + (pace * (day - now.day) * factor).round();

/// What the spending categories were given this month: savings put aside for
/// later months are not meant to be spent now.
int assignedToSpend(BudgetMonth budget) => budget.categories
    .where((c) => !savesAhead(c.category, budget.month))
    .fold(0, (sum, c) => sum + c.assigned);

typedef Risk = ({CategoryBudget line, int perDay, int day});

/// The spending categories that are, or will be, overspent before the month
/// ends at their day-to-day pace so far, multiplied by [factor]. [Risk.day]
/// is 0 for a category already over, else the day it runs out; soonest
/// first.
List<Risk> risks(
  BudgetMonth budget,
  List<Spend> lines,
  DateTime today, {
  double factor = 1,
}) {
  final day = monthCutoff(budget.month, today).day;
  final days = daysIn(budget.month);
  final variable = <String, int>{};
  for (final l in lines) {
    if (l.fixed || l.categoryId == null) continue;
    if (Month.of(l.date) != budget.month || l.date.day > day) continue;
    variable[l.categoryId!] = (variable[l.categoryId!] ?? 0) + l.amount;
  }
  final out = <Risk>[];
  for (final line in budget.categories) {
    if (savesAhead(line.category, budget.month) || line.available == 0) {
      continue;
    }
    final perDay = (variable[line.category.id] ?? 0) / day * factor;
    if (line.available < 0) {
      out.add((line: line, perDay: perDay.round(), day: 0));
    } else if (perDay > 0) {
      final runsOut = day + (line.available / perDay).floor() + 1;
      if (runsOut <= days) {
        out.add((line: line, perDay: perDay.round(), day: runsOut));
      }
    }
  }
  return out..sort((a, b) => a.day.compareTo(b.day));
}

/// The cash account most scheduled transactions go through: the one a
/// cash forecast is about. Ties go to the larger balance.
String? mainAccount(BudgetData data, DateTime today) {
  final cash = data.accounts.where((a) => !a.deleted && a.kind == 'cash');
  if (cash.isEmpty) return null;
  final balances = balancesOn(data, today);
  int planned(String id) => data.scheduled
      .where(
        (s) => !s.deleted && (s.accountId == id || s.transferAccountId == id),
      )
      .length;
  return (cash.toList()..sort((a, b) {
        final byPlanned = planned(b.id).compareTo(planned(a.id));
        if (byPlanned != 0) return byPlanned;
        return (balances[b.id] ?? 0).compareTo(balances[a.id] ?? 0);
      }))
      .first
      .id;
}

typedef CashEvent = ({String payee, int amount});

/// The balance of [accountId] day by day, from [today] (index 0) through
/// [days] days later: the scheduled transactions and those already entered
/// for later dates come in on their day, and [pace] leaves every day.
({List<int> balance, List<List<CashEvent>> events}) cashForecast(
  BudgetData data,
  String accountId,
  DateTime today, {
  required int pace,
  int days = 90,
}) {
  final start = _day(today);
  final end = DateTime(start.year, start.month, start.day + days);
  final events = List.generate(days + 1, (_) => <CashEvent>[]);
  void at(DateTime d, String payee, int amount) {
    final i = daysBetween(start, d);
    if (i >= 1 && i <= days) events[i].add((payee: payee, amount: amount));
  }

  for (final s in upcoming(data)) {
    final sign = s.accountId == accountId
        ? 1
        : s.transferAccountId == accountId
        ? -1
        : 0;
    if (sign == 0) continue;
    for (final d in occurrences(s, end)) {
      at(d, s.payee, sign * s.amount);
    }
  }
  for (final t in data.transactions) {
    if (t.deleted || t.date == null || t.accountId != accountId) continue;
    final d = parseDay(t.date!);
    if (d.isAfter(start)) at(d, t.payee, t.amount);
  }
  final balance = [balancesOn(data, start)[accountId] ?? 0];
  for (var i = 1; i <= days; i++) {
    balance.add(
      balance[i - 1] - pace + events[i].fold(0, (sum, e) => sum + e.amount),
    );
  }
  return (balance: balance, events: events);
}

typedef Shift = ({String? categoryId, int now, int usual});

/// How far each category's spending this month strays from its usual level
/// at the same point: the average of up to [history] previous months, with
/// recurring charges counted whole and the rest prorated to the day. Only
/// gaps of at least [threshold] are kept, the largest first, at most
/// [count]. Null when there is no earlier month to compare with.
List<Shift>? shifts(
  List<Spend> lines,
  Month month,
  DateTime today, {
  int history = 5,
  int threshold = 1000,
  int count = 6,
}) {
  final start = firstSpend(lines);
  if (start == null) return null;
  final first = Month.of(start);
  final past = [
    for (var m = month.previous, i = 0; i < history; m = m.previous, i++)
      if (m.compareTo(first) >= 0) m,
  ];
  if (past.isEmpty) return null;
  final day = monthCutoff(month, today).day;
  final share = day / daysIn(month);
  final fixed = <String?, int>{};
  final variable = <String?, int>{};
  final now = <String?, int>{};
  final keys = {for (final m in past) m.key};
  for (final l in lines) {
    final m = Month.of(l.date);
    if (m == month) {
      if (l.date.day <= day) {
        now[l.categoryId] = (now[l.categoryId] ?? 0) + l.amount;
      }
    } else if (keys.contains(m.key)) {
      final into = l.fixed ? fixed : variable;
      into[l.categoryId] = (into[l.categoryId] ?? 0) + l.amount;
    }
  }
  final out = <Shift>[];
  for (final id in {...now.keys, ...fixed.keys, ...variable.keys}) {
    final usual =
        (((fixed[id] ?? 0) + (variable[id] ?? 0) * share) / past.length)
            .round();
    final spent = now[id] ?? 0;
    if ((spent - usual).abs() >= threshold) {
      out.add((categoryId: id, now: spent, usual: usual));
    }
  }
  out.sort((a, b) {
    final byGap = (b.now - b.usual).abs().compareTo((a.now - a.usual).abs());
    return byGap != 0
        ? byGap
        : (a.categoryId ?? '').compareTo(b.categoryId ?? '');
  });
  return out.take(count).toList();
}

/// A slice of the spending: [id] is a category, a group, or null for what
/// has no category.
typedef Share = ({String? id, String name, int amount});

/// The [count] largest positive shares, the rest folded into one share
/// named [rest] whose id is `''`.
List<Share> topShares(List<Share> shares, int count, String rest) {
  final ranked = shares.where((s) => s.amount > 0).toList()
    ..sort((a, b) {
      final byAmount = b.amount.compareTo(a.amount);
      return byAmount != 0 ? byAmount : a.name.compareTo(b.name);
    });
  final others = ranked.skip(count).fold(0, (sum, s) => sum + s.amount);
  return [
    ...ranked.take(count),
    if (others > 0) (id: '', name: rest, amount: others),
  ];
}

/// A savings rate in percent, or 0 without income.
double savedShare(int income, int spent) =>
    income == 0 ? 0 : 100 * (income - spent) / income;

/// Round grid values under [max]: steps of 1, 2 or 5 times a power of ten,
/// in cents, at most five lines including 0.
List<int> niceTicks(int max) {
  const steps = [
    1000,
    2000,
    5000,
    10000,
    20000,
    50000,
    100000,
    200000,
    500000,
    1000000,
    2000000,
    5000000,
    10000000,
  ];
  final step = steps.firstWhere((s) => max / s <= 4, orElse: () => steps.last);
  return [for (var v = 0; v <= max; v += step) v];
}

/// The average change per month from the first of [values] to the last,
/// rounded to whole euros; 0 with fewer than two months.
int monthlyTrend(List<int> values) => values.length < 2
    ? 0
    : ((values.last - values.first) / (values.length - 1) / 100).round() * 100;

/// The buffer [months] months ahead: it moves at its recent pace per month,
/// [slope], scaled by how the net saving [gain] compares with its recent
/// level [recentGain].
int bufferAhead(
  int now,
  double slope,
  int months, {
  required int gain,
  required int recentGain,
}) {
  final pace = recentGain == 0 ? slope : slope * gain / recentGain;
  return math.max(0, (now + months * pace).round());
}

/// Net worth [months] months ahead at [gain] per month, scaled by [factor]
/// to draw a range around it.
int worthAhead(int now, int gain, int months, [double factor = 1]) =>
    now + (months * gain * factor).round();
