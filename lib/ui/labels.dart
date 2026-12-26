import '../app/device_name.dart';
import '../app/device_sync.dart';
import '../app/preferences.dart';
import '../app/sealed_backup.dart';
import '../budget/budget_math.dart';
import '../budget/schedule.dart';
import '../budget/settings.dart';
import '../core/money.dart';
import '../core/month.dart';
import '../data/database.dart';
import '../import/bank_api.dart';
import '../import/bank_sync.dart';
import '../import/classify.dart';
import '../import/rules.dart';
import '../import/statement.dart';
import '../l10n/l10n.dart';
import '../sync/problem.dart';
import '../sync/sync_store.dart';
import '../theme/pecule_colors.dart';

// What decides or composes a text. A plain string is read from `l10n` where
// it is shown. The examples below are in French.

String monthName(Month month) => l10n.dateMonth('${month.month}');

/// `Décembre 2026`.
String monthTitle(Month month) => _cap(monthYear(month));

/// `décembre 2026`.
String monthYear(Month month) =>
    l10n.dateMonthYear(monthName(month), month.year);

/// `juil.`: the month under a bar of a chart.
String shortMonthName(Month month) => l10n.dateShortMonth('${month.month}');

/// `Déc.`: a month on a chart axis.
String monthAxis(Month month) => _cap(shortMonthName(month));

/// `janv.`.
String shortMonth(DateTime date) => l10n.dateShortMonth('${date.month}');

/// `15 déc.`, from a `YYYY-MM-DD` date.
String shortDate(String date) {
  final day = parseDay(date);
  return l10n.dateShort(day.day, shortMonth(day));
}

/// `1er` or `15`: a day of the month.
String dayOfMonth(int day) => l10n.dateDayOfMonth('$day');

/// `1er janv.`.
String dayMonth(DateTime date) => l10n.dateDayMonth(date.day, shortMonth(date));

/// `1er janv. 2027`.
String dayMonthYear(DateTime date) =>
    l10n.dateWithYear(dayMonth(date), date.year);

/// `1er janvier`.
String longDayMonth(DateTime date) =>
    l10n.dateDayMonth(date.day, l10n.dateMonth('${date.month}'));

/// `20 décembre 2026`.
String longDate(DateTime date) =>
    l10n.dateWithYear(longDayMonth(date), date.year);

/// `25 nov. – 24 déc.`: the days of a budget month that does not start on
/// the 1st.
String periodLabel(({DateTime first, DateTime last}) period) =>
    l10n.datePeriod(dayMonth(period.first), dayMonth(period.last));

/// The days of the week heading a calendar, Monday first.
List<String> get weekdayHeads => [
  for (var day = 1; day <= 7; day++) l10n.dateShortWeekday('$day'),
];

String weekStartLabel(WeekStart start) => Stats.weekday(switch (start) {
  WeekStart.monday => 0,
  WeekStart.sunday => 6,
});

String monthStartLabel(MonthStartKind kind) => switch (kind) {
  MonthStartKind.first => dayOption(1),
  MonthStartKind.payday => l10n.settingsMonthStartPayday,
  MonthStartKind.other => l10n.budgetOtherDay,
};

/// The label of the field holding the day a budget month starts on.
String monthStartDayLabel(MonthStartKind kind) => kind == MonthStartKind.payday
    ? l10n.settingsYourPayday
    : l10n.settingsStartDay;

/// `Le 25`.
String dayOption(int day) => l10n.settingsDayOption(dayOfMonth(day));

/// What a budget month covers once it starts on another day than the 1st.
String periodSentence(Month month, ({DateTime first, DateTime last}) period) =>
    l10n.settingsPeriodSentence(
      monthName(month),
      longDayMonth(period.first),
      longDayMonth(period.last),
    );

String statusLabel(CategoryStatus status) => switch (status) {
  CategoryStatus.over => l10n.budgetStatusOver,
  CategoryStatus.under => l10n.budgetFilterUnder,
  CategoryStatus.onTrack => l10n.budgetStatusOnTrack,
  CategoryStatus.spent => l10n.commonSpent,
  CategoryStatus.empty => l10n.budgetStatusEmpty,
  CategoryStatus.funded => l10n.budgetStatusFunded,
  CategoryStatus.paused => l10n.budgetStatusPaused,
  CategoryStatus.available => l10n.commonAvailable,
  CategoryStatus.card => l10n.budgetStatusCard,
};

/// When the goal falls due, worded to follow « d’ici » or « pour ».
String? goalDue(CategoryRow category, Month month) {
  switch (category.goalKind) {
    case 'monthly':
      final day = category.goalDay;
      return day == null
          ? l10n.budgetEndOfMonth
          : l10n.dateTheDay(dayOfMonth(day));
    case 'yearly':
    case 'target':
      final m = goalDueMonth(category, month);
      return m == null ? null : monthYear(m);
    default:
      return null;
  }
}

/// How often a goal comes back, [months] apart, worded to follow an amount.
String periodText(int months) => months % 12 == 0
    ? l10n.budgetEveryYears(months ~/ 12)
    : l10n.budgetEveryMonths(months);

String goalText(CategoryRow category, Month month) {
  if (category.goalKind == null || category.goalAmount == null) {
    return l10n.budgetNoGoal;
  }
  final amount = formatCents(category.goalAmount!);
  final due = goalDue(category, month);
  return switch (category.goalKind) {
    'monthly' =>
      category.goalRefill
          ? l10n.budgetGoalTextRefill(amount)
          : l10n.budgetGoalTextMonthly(amount),
    'yearly' => switch (periodText(goalPeriod(category))) {
      final every when due == null => l10n.budgetGoalTextEvery(amount, every),
      final every => l10n.budgetGoalTextEveryDue(amount, every, due),
    },
    'target' => due == null ? amount : l10n.budgetGoalTextTarget(amount, due),
    _ => l10n.budgetGoalTextReserve(amount),
  };
}

String statusHint(CategoryBudget line, Month month) {
  final due = goalDue(line.category, month);
  switch (line.status) {
    case CategoryStatus.over:
      return l10n.commonOverspentBy(formatCents(-line.available));
    case CategoryStatus.under:
      final missing = formatCents(line.missing);
      return due == null
          ? l10n.budgetHintUnder(missing)
          : l10n.budgetHintUnderDue(missing, due);
    case CategoryStatus.onTrack:
      final goal = formatCents(line.category.goalAmount!);
      return due == null
          ? l10n.budgetHintOnTrack(line.percent, goal)
          : l10n.budgetHintOnTrackDue(line.percent, goal, due);
    case CategoryStatus.card:
      return l10n.budgetHintCard;
    case CategoryStatus.spent:
      return l10n.budgetHintSpent;
    case CategoryStatus.empty:
      return l10n.budgetHintEmpty;
    case CategoryStatus.paused:
      return l10n.budgetHintPaused;
    case CategoryStatus.funded:
    case CategoryStatus.available:
      if (line.activity < 0) {
        return l10n.budgetHintSpentOf(
          formatCents(-line.activity),
          formatCents(line.assigned + line.carry),
        );
      }
      return line.hasGoal ? l10n.budgetStatusFunded : l10n.budgetNoGoal;
  }
}

String toAssignLabel(BudgetMonth budget) => switch (budget.shortfall) {
  Shortfall.overassigned => l10n.budgetOverassigned,
  _? => l10n.budgetShort,
  null when budget.toAssign > 0 => l10n.commonLeftToAssign,
  null => l10n.budgetAllAssigned,
};

String toAssignLine(BudgetMonth budget) => budget.toAssign == 0
    ? toAssignLabel(budget)
    : l10n.commonLabelValue(
        toAssignLabel(budget),
        formatCents(budget.toAssign.abs()),
      );

String toAssignHint(BudgetMonth budget) {
  final toAssign = budget.toAssign;
  switch (budget.shortfall) {
    case Shortfall.overassigned:
      return l10n.budgetTakeBackFrom(formatCents(-toAssign));
    case Shortfall.toReview:
      return l10n.budgetShortToReview(budget.unreviewed.length);
    case Shortfall.uncategorized:
      return l10n.commonUncategorized(budget.uncategorized.length);
    case Shortfall.overspent:
      return l10n.budgetShortOverspent;
    case null:
  }
  if (toAssign == 0) {
    return budget.unassigned > 0
        ? l10n.budgetTakenLater(formatCents(budget.unassigned))
        : l10n.budgetNothingToShare;
  }
  final count = budget.underfunded.length;
  if (count == 0) {
    final paused = budget.categories.where((c) => c.paused).length;
    if (paused > 0) return l10n.budgetGoalsPaused(paused);
    return budget.categories.any((c) => c.hasGoal && !c.isCard)
        ? l10n.budgetGoalsFunded
        : l10n.budgetToShareOut;
  }
  return l10n.budgetUnderfunded(count, formatCents(budget.missing));
}

/// A navigation entry read aloud with what waits behind it.
String reviewEntry(String label, int count) =>
    '$label, ${l10n.commonWaiting(count).toLowerCase()}';

/// What an account asks for, in a few words; empty when it asks nothing.
String attentionLabel(Attention attention) => [
  if (attention.toReview > 0) l10n.registerReviewShort(attention.toReview),
  if (attention.uncategorized > 0)
    l10n.budgetUncategorizedShort(attention.uncategorized),
].join(', ');

/// What can be added to a category to satisfy its goal, each with its label.
List<(String, int)> goalFills(CategoryBudget line) {
  final goal = line.category.goalAmount;
  final whole = !line.hasGoal || line.category.goalKind == 'monthly'
      ? 0
      : goal! - line.available;
  return [
    if (line.missing > 0 && line.missing != whole)
      (l10n.budgetFillMonth, line.missing),
    if (whole > 0) (l10n.budgetReachGoal, whole),
  ];
}

/// Confirms what the transaction form just recorded.
String savedLabel(String payee, int amount, {required bool planned}) =>
    '${planned ? l10n.transactionPlanned : l10n.transactionSaved} · '
    '${payee.isEmpty ? l10n.commonNoPayee : payee} · ${formatCents(amount)}';

/// As offered in the transaction form.
String repeatChoice(Repeat? every) => switch (every) {
  null => l10n.commonNever,
  Repeat.week => l10n.commonEveryWeek,
  Repeat.twoWeeks => l10n.scheduledTwoWeeks,
  Repeat.month => l10n.commonEveryMonth,
  Repeat.quarter => l10n.scheduledQuarter,
  Repeat.year => l10n.commonEveryYear,
};

/// As shown on a scheduled transaction.
String repeatLabel(Repeat? every) =>
    every == null ? l10n.scheduledOnce : repeatChoice(every);

/// `Chaque mois · le 5`: how often, and on which day.
String cadence(Repeat? every, DateTime next, int? day) {
  final on = switch (every) {
    Repeat.week ||
    Repeat.twoWeeks => l10n.dateOnWeekday(l10n.dateWeekday('${next.weekday}')),
    Repeat.month ||
    Repeat.quarter => l10n.dateOnTheDay(dayOfMonth(day ?? next.day)),
    Repeat.year || null => l10n.dateOnDate(dayMonth(next)),
  };
  return '${repeatLabel(every)} · $on';
}

/// `12,3`, from 12.34.
String _oneDecimal(double value) => ((value * 10).round() / 10)
    .toStringAsFixed(1)
    .replaceAll('.', l10n.numberDecimalSeparator);

/// `12,3 %`: a share with one decimal.
String percent1(double value) => l10n.numberPercent(_oneDecimal(value));

/// `12 %`: a share rounded to the unit.
String percent0(double value) => l10n.numberPercent('${value.round()}');

/// `+12,3 %` or `−4,0 %`.
String signedPercent(double value) {
  final sign = value > 0
      ? '+'
      : value < 0
      ? '\u2212'
      : '';
  return '$sign${percent1(value.abs())}';
}

/// `850 octets`, `2 Ko`, `1,4 Mo`.
String fileSize(int bytes) => bytes < 1000
    ? l10n.commonFileBytes(bytes)
    : bytes < 1000000
    ? l10n.commonFileKilobytes((bytes / 1000).round())
    : l10n.commonFileMegabytes(_oneDecimal(bytes / 1000000));

String _cap(String s) => '${s[0].toUpperCase()}${s.substring(1)}';

String _two(int n) => n.toString().padLeft(2, '0');

String _clock(DateTime at) => '${_two(at.hour)}:${_two(at.minute)}';

/// The first [count] of [names], and how many others there are.
String _firstOf(List<String> names, int count) => names.length <= count
    ? names.join(', ')
    : l10n.commonAndOthers(names.take(count).join(', '), names.length - count);

/// `1 104`, with a narrow no-break space between thousands.
String thousands(int n) => l10n.numberThousands(n);

const appName = 'Pécule';

/// The version shown in the settings; kept equal to pubspec.yaml's by a test.
const appVersion = '1.0.0';

/// Where the source code of the app lives.
const sourceUrl = 'https://github.com/DataHearth/pecule';

/// Where each new version is published.
const releasesUrl = '$sourceUrl/releases';

String currencyLabel(Currency c) => switch (c) {
  Currency.eur => l10n.currencyEur,
  Currency.chf => l10n.currencyChf,
  Currency.gbp => l10n.currencyGbp,
  Currency.usd => l10n.currencyUsd,
};

String numberStyleLabel(NumberStyle s) => switch (s) {
  NumberStyle.french => '1\u202F234,56',
  NumberStyle.german => '1.234,56',
  NumberStyle.english => '1,234.56',
};

/// The budget, a category and the panels that move money.
abstract final class BudgetLabels {
  static (String, String) autoOption(AutoAssign option, Month month) {
    final previous = monthName(month.previous);
    return switch (option) {
      AutoAssign.goals => (l10n.budgetAutoGoals, l10n.budgetAutoGoalsText),
      AutoAssign.lastMonth => (
        l10n.budgetLikeLastMonth,
        l10n.budgetAutoLastMonthText(previous),
      ),
      AutoAssign.spentLastMonth => (
        l10n.budgetAutoSpent,
        l10n.budgetAutoSpentText(previous),
      ),
      AutoAssign.averageAssigned => (
        l10n.budgetAutoAverage,
        l10n.budgetAutoAverageText(averageMonths),
      ),
      AutoAssign.averageSpent => (
        l10n.budgetAverageSpent,
        l10n.budgetAutoAverageSpentText(averageMonths),
      ),
      AutoAssign.reset => (l10n.budgetAutoReset, l10n.budgetAutoResetText),
      AutoAssign.emptyAvailable => (
        l10n.budgetAutoEmpty,
        l10n.budgetAutoEmptyText,
      ),
    };
  }

  static String autoBatch(AutoAssign option, Month month) =>
      l10n.budgetAutoBatch(autoOption(option, month).$1.toLowerCase());

  /// `Aujourd’hui, 11 h 58`, `Hier, 19 h 12` or `12 déc.`.
  static String movedAt(DateTime at, DateTime now) {
    final time = l10n.dateTime('${at.hour}', _two(at.minute));
    return switch (daysBetween(at, now)) {
      0 => l10n.dateTodayAt(time),
      1 => l10n.dateYesterdayAt(time),
      _ => dayMonth(at),
    };
  }

  /// What deleting a category does, given what it holds and how many
  /// transactions of the month it has.
  static String removeText(int available, int transactions) => [
    if (available > 0) l10n.budgetRemoveAvailable(formatCents(available)),
    if (available < 0) l10n.budgetRemoveOverspent(formatCents(-available)),
    if (transactions > 0) l10n.budgetRemoveTransactions(transactions),
    l10n.budgetRemoveGoal,
  ].join(' ');

  static String historyNote(int spent, int assigned) => spent > 0
      ? l10n.budgetHistoryAverage(formatCents(spent), formatCents(assigned))
      : l10n.budgetHistoryNoSpending(formatCents(assigned));

  static String assignOrTake(int delta) => delta > 0
      ? l10n.budgetAssignAmount(formatCents(delta))
      : l10n.budgetTakeAmount(formatCents(-delta));
}

/// The import of a bank file.
abstract final class ImportLabels {
  static String separator(String character) => switch (character) {
    ';' => l10n.importSemicolon,
    ',' => l10n.importComma,
    _ => l10n.importTab,
  };

  static const encodings = {
    StatementEncoding.utf8: 'UTF-8',
    StatementEncoding.latin1: 'ISO-8859-1',
  };

  static String field(CsvField field) => switch (field) {
    CsvField.date => l10n.commonDate,
    CsvField.label => l10n.importFieldLabel,
    CsvField.amount => l10n.commonAmount,
    CsvField.debit => l10n.importFieldDebit,
    CsvField.credit => l10n.importFieldCredit,
    CsvField.memo => l10n.commonNote,
    CsvField.ignore => l10n.importFieldIgnore,
  };

  static String dateOrder(DateOrder order) => switch (order) {
    DateOrder.dayFirst => l10n.importDayFirst,
    DateOrder.monthFirst => l10n.importMonthFirst,
    DateOrder.yearFirst => l10n.importYearFirst,
  };

  /// `9 lignes · 2 Ko`.
  static String fileMeta(int lines, int bytes) =>
      '${l10n.importLineCount(lines)} · ${fileSize(bytes)}';

  static String status(LineStatus status) => switch (status) {
    LineStatus.fresh => l10n.importStatusFresh,
    LineStatus.match => l10n.importStatusMatch,
    LineStatus.duplicate => l10n.reviewDuplicate,
    LineStatus.unreadable => l10n.importStatusUnreadable,
  };

  /// What follows the count on a chip of the preview: `nouvelles`.
  static String statusCount(LineStatus status, int count) => switch (status) {
    LineStatus.fresh => l10n.importCountFresh(count),
    LineStatus.match => l10n.importCountMatch(count),
    LineStatus.duplicate => l10n.importCountDuplicate(count),
    LineStatus.unreadable => l10n.importCountUnreadable(count),
  };

  /// `Du 28 nov. au 15 déc. 2026`, from two `YYYY-MM-DD` dates.
  static String dateRange(String from, String to) {
    final year = parseDay(from).year;
    final lastYear = parseDay(to).year;
    final last = l10n.dateWithYear(shortDate(to), lastYear);
    if (from == to) return l10n.statsOn(last);
    return l10n.importDateRange(
      year == lastYear
          ? shortDate(from)
          : l10n.dateWithYear(shortDate(from), year),
      last,
    );
  }

  static String linesRead(int count, {required int shown}) => count > shown
      ? l10n.importLinesReadSome(count, shown)
      : l10n.importLinesRead(count);

  static String doneText(
    ImportCounts counts, {
    required String account,
    required bool toReview,
    required bool presetSaved,
  }) => [
    if (counts.added > 0)
      toReview
          ? l10n.importDoneWaiting(account)
          : l10n.importDoneApproved(counts.added, account),
    if (counts.merged > 0) l10n.importDoneMerged(counts.merged),
    l10n.importDoneSkipped(counts.duplicates, counts.unreadable),
    if (presetSaved) l10n.importDonePreset,
  ].join(' ');
}

/// The scheduled transactions screen.
abstract final class Planned {
  static String nextOn(DateTime date, int days) => days > 1
      ? l10n.scheduledInDays(dayMonthYear(date), days)
      : dayMonthYear(date);
}

/// The statistics screen.
abstract final class Stats {
  static String fromTo(Month from, Month to) =>
      l10n.statsFromTo('${from.month}', monthName(from), monthName(to));

  static String yearSince(Month first) => first.month == 1
      ? l10n.statsSinceJanuary
      : l10n.statsDataSince(monthName(first));

  static String spentVs(double change, int day, Month previous) {
    final share = percent0(change.abs());
    final on = l10n.dateDayMonth(day, monthName(previous));
    return change <= 0
        ? l10n.statsSpentLess(share, on)
        : l10n.statsSpentMore(share, on);
  }

  static String incomeVs(int gap, String amount, Month previous) {
    final month = monthName(previous);
    if (gap == 0) return l10n.statsIncomeSame(month);
    return gap > 0
        ? l10n.statsIncomeMore(amount, month)
        : l10n.statsIncomeLess(amount, month);
  }

  static String paceSay(int day, int gap, String amount, Month previous) {
    final month = monthName(previous);
    return gap <= 0
        ? l10n.statsPaceLess(dayOfMonth(day), amount, month)
        : l10n.statsPaceMore(dayOfMonth(day), amount, month);
  }

  static String heldSay(int over, int count) =>
      over == 0 ? l10n.statsHeldAll : l10n.statsHeldSome(count - over, count);

  /// `Lundi`, from 0.
  static String weekday(int weekday) =>
      _cap(l10n.dateWeekday('${weekday + 1}'));

  static String weekdayShort(int weekday) => _cap(weekdayHeads[weekday]);

  static String chargeLine(String cadence, DateTime next, String? perMonth) =>
      perMonth == null
      ? l10n.statsChargeLine(cadence, dayMonth(next))
      : l10n.statsChargeLinePerMonth(cadence, dayMonth(next), perMonth);

  static String bufferSay(int now, int? gap, Month? since) {
    final days = l10n.statsDays(now);
    if (gap == null || since == null) return l10n.statsBufferNow(days);
    return gap >= 0
        ? l10n.statsBufferMore(days, gap, monthName(since))
        : l10n.statsBufferLess(days, -gap, monthName(since));
  }

  static String worthSay(String change, int months) => months == 0
      ? l10n.statsWorthSay
      : l10n.statsWorthSayChange(change, months);

  static String goalsSay(int late, int count) =>
      late == 0 ? l10n.statsGoalsOnTime : l10n.statsGoalsLate(late, count);

  /// The name of each tab, the title of its page and what it holds.
  static List<(String, String, String)> get tabs => [
    (l10n.statsExpenses, l10n.statsExpenses, l10n.statsTabSpendingText),
    (l10n.statsIncome, l10n.statsTabIncomeTitle, l10n.statsTabIncomeText),
    (l10n.statsWorth, l10n.statsWorth, l10n.statsTabWorthText),
    (
      l10n.statsTabForecasts,
      l10n.statsTabForecasts,
      l10n.statsTabForecastsText,
    ),
    (l10n.statsTabHabits, l10n.statsTabHabits, l10n.statsTabHabitsText),
  ];

  /// What the exported file of each tab is named after.
  static List<String> get fileSections => [
    l10n.statsFileSpending,
    l10n.statsFileIncome,
    l10n.statsFileWorth,
    l10n.statsFileForecasts,
    l10n.statsFileHabits,
  ];

  /// `Janv. 2027`.
  static String monthAxisYear(Month month) =>
      l10n.dateMonthYear(monthAxis(month), month.year);

  static String inProgressIf(String month, bool current) =>
      current ? l10n.statsInProgress(month) : month;

  static String estimateIf(String label, bool estimate) =>
      estimate ? l10n.statsEstimated(label) : label;

  static String averageSay(String amount, Month current) =>
      l10n.statsAverageSay(amount, _cap(monthName(current)));

  static String changedLine(int gap, String amount, String usual) => gap > 0
      ? l10n.statsChangedMore(amount, usual)
      : l10n.statsChangedLess(amount, usual);

  static String accountShare(String type, bool asset) =>
      asset ? l10n.statsShareOfAssets(type) : l10n.statsShareOfDebts(type);

  static String endSay(
    String expected,
    String low,
    String high,
    int gap,
    String amount,
  ) => gap > 0
      ? l10n.statsEndMore(expected, low, high, amount)
      : l10n.statsEndLess(expected, low, high, amount);

  static String longDay(DateTime day) => _cap(longDayMonth(day));

  static String cashNote(List<String> payees, String account) =>
      l10n.statsCashNote(
        payees.isEmpty ? l10n.statsCashNone : _firstOf(payees, 4),
        account,
      );

  static String goalLine(String left, String rate, Month? due) => due == null
      ? l10n.statsGoalLine(left, rate)
      : l10n.statsGoalLineDue(left, rate, monthYear(due));

  static String withExtra(String extra, Month? when, int sooner) {
    final reached = when == null ? l10n.statsNotSoon : monthYear(when);
    return sooner > 0
        ? l10n.statsWithExtraSooner(extra, reached, sooner)
        : l10n.statsWithExtra(extra, reached);
  }

  static String bufferNote(double slope) {
    final rounded = (slope.abs() * 10).round() / 10;
    final text = rounded == rounded.roundToDouble()
        ? '${rounded.round()}'
        : _oneDecimal(rounded);
    return l10n.statsBufferNote('${slope >= 0 ? '+' : '\u2212'}$text', rounded);
  }

  static String worthAheadSay(
    String expected,
    String low,
    String high,
    String? loans,
  ) => loans == null
      ? l10n.statsWorthAheadSay(expected, low, high)
      : l10n.statsWorthAheadLoans(expected, low, high, loans);

  /// The initial of each day of the week, Monday first.
  static List<String> get weekHeads => [
    for (final head in weekdayHeads) head[0].toUpperCase(),
  ];

  static String _heatDay(DateTime day) =>
      l10n.statsHeatDay(weekday(day.weekday - 1), dayOfMonth(day.day));

  static String heatRead(DateTime day, String? amount, int count) =>
      l10n.commonLabelValue(
        _heatDay(day),
        amount == null
            ? l10n.statsUpcoming
            : '$amount · ${l10n.settingsOps(count)}',
      );

  static String heatAria(DateTime day, String? amount) => amount == null
      ? '${_heatDay(day)}, ${l10n.statsUpcoming}'
      : l10n.commonLabelValue(_heatDay(day), amount);

  static String heatRow(DateTime day) =>
      l10n.statsHeatRow(weekdayShort(day.weekday - 1), day.day);
}

/// The list of budgets.
abstract final class BudgetsLabels {
  /// `Ouvert aujourd’hui`, `Ouvert hier`, `Ouvert le 3 déc.`.
  static String openedOn(DateTime day, DateTime now) =>
      switch (daysBetween(day, now)) {
        0 => l10n.budgetsOpenedToday,
        1 => l10n.budgetsOpenedYesterday,
        _ => l10n.budgetsOpenedOn(
          day.year == now.year ? dayMonth(day) : dayMonthYear(day),
        ),
      };
}

/// The settings.
abstract final class Prefs {
  static String scheduledDesc(String? payee, DateTime? next) => next == null
      ? l10n.settingsNothingScheduled
      : l10n.settingsNextScheduled(
          payee == null || payee.isEmpty ? l10n.settingsATransaction : payee,
          dayMonth(next),
        );

  static String backupWhen(DateTime at, DateTime today) {
    final sameDay =
        at.year == today.year && at.month == today.month && at.day == today.day;
    return sameDay
        ? l10n.settingsBackupToday(_clock(at))
        : l10n.settingsBackupOn(dayMonth(at), _clock(at));
  }

  static String backupEveryLabel(BackupEvery every) => switch (every) {
    BackupEvery.day => l10n.commonEveryDay,
    BackupEvery.week => l10n.commonEveryWeek,
    BackupEvery.month => l10n.commonEveryMonth,
  };

  static String backupProblem(BackupProblem problem) => switch (problem) {
    BackupProblem.unknown => l10n.settingsRestoreBad,
    BackupProblem.damaged => l10n.settingsRestoreDamaged,
    BackupProblem.newer => l10n.settingsRestoreNewer,
  };

  static String restoreFrom(String? budget) => switch (budget) {
    null => l10n.settingsRestoreFromDeleted,
    '' => l10n.settingsUntitled,
    final name => l10n.settingsRestoreFrom(name),
  };

  static String ruleKind(RuleKind kind) => switch (kind) {
    RuleKind.contains => l10n.settingsRuleContains,
    RuleKind.startsWith => l10n.settingsRuleStartsWith,
    RuleKind.endsWith => l10n.settingsRuleEndsWith,
    RuleKind.equals => l10n.settingsRuleEquals,
    RuleKind.regex => l10n.settingsRuleRegex,
  };

  static String ruleText(RuleKind kind, String pattern) =>
      l10n.settingsRuleText(ruleKind(kind), pattern);

  static String ruleAmount(String? min, String? max) => switch ((min, max)) {
    (final min?, final max?) => l10n.settingsAmountBetween(min, max),
    (final min?, null) => l10n.settingsAmountFrom(min),
    (null, final max?) => l10n.settingsAmountUpTo(max),
    _ => '',
  };

  /// Each language is named in itself.
  static String languageLabel(Language l) => switch (l) {
    Language.system => l10n.settingsSystemLanguage,
    Language.french => l10n.settingsFrench,
    Language.english => l10n.settingsEnglish,
  };

  static String themeLabel(ThemeChoice t) => switch (t) {
    ThemeChoice.system => l10n.settingsThemeSystem,
    ThemeChoice.light => l10n.settingsThemeLight,
    ThemeChoice.dark => l10n.settingsThemeDark,
  };

  static String accentLabel(PeculeAccent accent) => switch (accent) {
    PeculeAccent.sarcelle => l10n.settingsAccentTeal,
    PeculeAccent.bleu => l10n.settingsAccentBlue,
    PeculeAccent.violet => l10n.settingsAccentPurple,
    PeculeAccent.terracotta => l10n.settingsAccentTerracotta,
    PeculeAccent.graphite => l10n.settingsAccentGraphite,
  };

  static String startLabel(StartScreen s) => switch (s) {
    StartScreen.budget => l10n.commonBudget,
    StartScreen.accounts => l10n.commonAccounts,
    StartScreen.review => l10n.commonToReview,
    StartScreen.reports => l10n.commonStatistics,
  };

  static String lockAfterLabel(LockAfter a) => switch (a) {
    LockAfter.now => l10n.settingsLockNow,
    LockAfter.minute => l10n.settingsMinutes(1),
    LockAfter.five => l10n.settingsMinutes(5),
    LockAfter.fifteen => l10n.settingsMinutes(15),
  };

  static String hideInSwitcherDesc({required bool blocksScreenshots}) => [
    l10n.settingsSwitcherBlank,
    if (blocksScreenshots) l10n.settingsSwitcherScreenshots,
  ].join(' ');
}

/// The takeover of a YNAB budget.
abstract final class Ynab {
  /// Pairs of words YNAB and Pécule use for the same thing.
  static List<(String, String)> get wordPairs => [
    ('Payee', l10n.commonPayee),
    ('Memo', l10n.commonNote),
    ('Cleared', l10n.commonCleared),
    ('Reconciled', l10n.commonCleared),
    ('Target', l10n.commonGoal),
    ('Ready to Assign', l10n.commonLeftToAssign),
  ].where((pair) => pair.$1 != pair.$2).toList();

  static List<String> get steps => [
    l10n.ynabSource,
    l10n.ynabContent,
    l10n.ynabStepCheck,
    l10n.commonDone,
  ];

  static String stepLine(int index) => l10n.importStepLine(
    index + 1,
    steps.length,
    [
      l10n.ynabStepSourceLong,
      l10n.ynabStepContentLong,
      l10n.ynabCheckTitle,
      l10n.commonDone,
    ][index],
  );

  static String filesFound(int files, int bytes) =>
      '${l10n.ynabFilesFound(files)} · ${fileSize(bytes)}';

  static String detected({
    required bool tabs,
    required bool decimalComma,
    required String dates,
  }) => l10n.ynabDetected(
    tabs ? 'tab' : 'comma',
    decimalComma ? 'comma' : 'point',
    dates,
  );

  static String accountSub(int operations, {required bool tracking}) {
    final count = l10n.ynabOperationCount(operations);
    return tracking ? l10n.ynabOffBudget(count) : count;
  }

  static String allMatch(int accounts, {required bool toAssign}) => toAssign
      ? l10n.ynabAllMatchToAssign(accounts)
      : l10n.ynabAllMatch(accounts);

  static String skippedGoalsText(List<String> names) =>
      l10n.ynabSkippedGoalsText(_named(names));

  static String skippedScheduledText(List<String> names) =>
      l10n.ynabSkippedScheduledText(_named(names), names.length);

  static String _named(List<String> names) =>
      _firstOf([for (final n in names) n.isEmpty ? l10n.commonNoPayee : n], 3);
}

/// Bank sync.
abstract final class BankLabels {
  static const appIdHint = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee';
  static const returnHint = 'https://…?code=…';

  /// `à l’instant`, `il y a 12 min`, `il y a 3 h`, `hier`, `il y a 4 jours`.
  static String ago(DateTime at, DateTime now) {
    final gap = now.difference(at);
    if (gap.inMinutes < 1) return l10n.dateJustNow;
    if (gap.inMinutes < 60) return l10n.dateMinutesAgo(gap.inMinutes);
    if (gap.inHours < 24) return l10n.dateHoursAgo(gap.inHours);
    final days = daysBetween(at, now);
    return days <= 1 ? l10n.dateYesterday : l10n.dateDaysAgo(days);
  }

  /// `Aujourd’hui 11:52`, `Hier 23:52`, `18 déc. 11:52`.
  static String logAt(DateTime at, DateTime now) {
    final day = switch (daysBetween(at, now)) {
      0 => l10n.commonToday,
      1 => l10n.transactionYesterday,
      _ => dayMonth(at),
    };
    return '$day ${_clock(at)}';
  }

  static String problem(BankProblem problem) => switch (problem) {
    BankProblem.refused => l10n.bankRefused,
    BankProblem.tooMany => l10n.bankTooMany,
    BankProblem.rejected => l10n.bankRejected,
    BankProblem.unreachable => l10n.bankUnreachable,
  };

  static String entry(BankLogEntry e) => e.closed
      ? l10n.bankClosedEntry
      : e.expired
      ? l10n.bankExpiredEntry
      : e.problem != null
      ? problem(e.problem!)
      : l10n.bankAdded(e.added);

  static String appSub(BankAppSettings app) {
    if (app.id.trim().isEmpty && app.pem.isEmpty) return l10n.bankAppNotSet;
    if (app.key == null) return l10n.bankAppNoKey;
    if (app.id.trim().isEmpty) return l10n.bankAppNoId;
    return l10n.bankAppReady(switch (app.environment) {
      BankEnvironment.sandbox => l10n.bankSandbox,
      BankEnvironment.production => l10n.bankProduction,
      null => l10n.bankAppNotTested,
    });
  }

  static String connectionSub(int accounts, DateTime? last, DateTime now) =>
      '${l10n.bankAccounts(accounts)} · '
      '${last == null ? l10n.bankNeverSyncedShort : l10n.bankSyncedShort(ago(last, now))}';

  static String status(BankStatus status) => switch (status) {
    BankStatus.connected => l10n.bankStatusConnected,
    BankStatus.renewSoon => l10n.bankStatusRenew,
    BankStatus.failing => l10n.bankStatusFailing,
    BankStatus.expired => l10n.bankStatusExpired,
  };

  static String synced(DateTime? last, DateTime now) =>
      last == null ? l10n.bankNeverSynced : l10n.bankSynced(ago(last, now));

  static String frequencyName(BankFrequency f) => switch (f.unit) {
    _ when f == BankFrequency.manual => l10n.bankManual,
    BankUnit.minutes => l10n.bankEveryMinutes(f.count),
    BankUnit.hours => l10n.bankEveryHours(f.count),
    BankUnit.days when f.count == 1 => l10n.commonEveryDay,
    BankUnit.days => l10n.bankEveryDays(f.count),
    BankUnit.weeks when f.count == 1 => l10n.commonEveryWeek,
    BankUnit.weeks => l10n.bankEveryWeeks(f.count),
  };

  /// Short enough for the choices to share one line on a phone.
  static String frequencyShort(BankFrequency f) => switch (f) {
    BankFrequency.every6h => l10n.bankFrequencyHours(f.count),
    BankFrequency.daily => l10n.bankFrequencyDay,
    _ => frequencyName(f),
  };

  static String unit(BankUnit unit) => switch (unit) {
    BankUnit.minutes => l10n.bankUnitMinutes,
    BankUnit.hours => l10n.bankUnitHours,
    BankUnit.days => l10n.bankUnitDays,
    BankUnit.weeks => l10n.bankUnitWeeks,
  };

  static List<(String, String)> get countries => [
    ('FR', l10n.bankFrance),
    ('BE', l10n.bankBelgium),
    ('DE', l10n.bankGermany),
    ('ES', l10n.bankSpain),
    ('IT', l10n.bankItaly),
    ('LU', l10n.bankLuxembourg),
    ('NL', l10n.bankNetherlands),
    ('PT', l10n.bankPortugal),
  ];

  /// What allowing the reading means, each with its icon.
  static List<(String, String, String)> facts(String bank, int? days) => [
    ('shield', l10n.bankFactSite, l10n.bankFactSiteText(bank)),
    ('lock', l10n.bankFactPassword, l10n.bankFactPasswordText),
    ('eye', l10n.bankFactReadOnly, l10n.bankFactReadOnlyText),
    ('clock', l10n.bankFactDays(days ?? 180), l10n.bankFactDaysText),
  ];

  static String flowProblem(BankProblem problem) => switch (problem) {
    BankProblem.refused => l10n.bankFlowRefused,
    BankProblem.tooMany => l10n.bankFlowTooMany,
    BankProblem.rejected => l10n.bankFlowRejected,
    BankProblem.unreachable => l10n.bankTestUnreachable,
  };

  static String cashType(String type) => switch (type) {
    'CACC' => l10n.storedChecking,
    'SVGS' => l10n.storedSavings,
    'CARD' => l10n.bankCard,
    'LOAN' => l10n.storedLoan,
    'CASH' => l10n.storedCash,
    _ => l10n.bankOther,
  };

  static String nextIn(BankFrequency f) => switch (f.unit) {
    _ when f == BankFrequency.manual => l10n.bankManual,
    BankUnit.minutes => l10n.bankInMinutes(f.count),
    BankUnit.hours => l10n.bankInHours(f.count),
    BankUnit.days when f.count == 1 => l10n.bankInHours(24),
    BankUnit.days => l10n.bankInDays(f.count),
    BankUnit.weeks => l10n.bankInWeeks(f.count),
  };

  static String settingsDesc(
    BankConnectionRow? first,
    DateTime? last,
    DateTime now, {
    required bool renew,
    required bool keyMissing,
  }) => first == null
      ? l10n.bankNoConnection
      : keyMissing
      ? l10n.bankKeyMissingHere
      : renew
      ? l10n.bankRenewConsent
      : synced(last, now);

  static String sidebarSub(DateTime? last, DateTime now) => last == null
      ? l10n.bankAccountNeverSynced
      : l10n.accountsSyncedAgo(ago(last, now));
}

/// The first-launch setup.
abstract final class Onboard {
  /// The names the setup proposes for the first groups.
  static List<String> get starterGroups => [
    l10n.onboardingGroupFixed,
    l10n.onboardingGroupEveryday,
    l10n.onboardingGroupSavings,
    l10n.onboardingGroupLeisure,
  ];

  static List<(String, String)> get methodLines => [
    (l10n.onboardingMethodAssign, l10n.onboardingMethodAssignText),
    (l10n.onboardingMethodAhead, l10n.onboardingMethodAheadText),
    (l10n.onboardingMethodAdjust, l10n.onboardingMethodAdjustText),
    (l10n.onboardingMethodBuffer, l10n.onboardingMethodBufferText),
  ];
}

/// The accounts overview.
abstract final class AccountLabels {
  /// `20 déc.`, `30 nov. 2025`: the day of the last reconciliation.
  static String reconciledDay(String? day, DateTime today) {
    if (day == null) return l10n.commonNever;
    final year = parseDay(day).year;
    return year == today.year
        ? shortDate(day)
        : l10n.dateWithYear(shortDate(day), year);
  }
}

/// The transactions of an account, or of all of them.
abstract final class RegisterLabels {
  static String reconciledOn(String day, DateTime today) => day == dayKey(today)
      ? l10n.registerReconciledToday
      : l10n.registerReconciledOn(AccountLabels.reconciledDay(day, today));
}

/// The transaction form.
abstract final class TxnLabels {
  static String partOf(String memo, int whole) => [
    if (memo.isNotEmpty) memo,
    l10n.transactionPartOf(formatCents(whole.abs())),
  ].join(' · ');

  /// `Aujourd’hui · 20 déc.`, `Hier · 19 déc.`, `12 déc.`; the year when it
  /// is not that of [now].
  static String dateValue(DateTime date, DateTime now) {
    final day = date.year == now.year ? dayMonth(date) : dayMonthYear(date);
    if (date == now) return '${l10n.commonToday} · $day';
    if (date == DateTime(now.year, now.month, now.day - 1)) {
      return '${l10n.transactionYesterday} · $day';
    }
    return day;
  }

  /// `20 décembre`, with the year when it is not that of [now].
  static String dateLong(DateTime date, DateTime now) =>
      date.year == now.year ? longDayMonth(date) : longDate(date);

  static String flagNameLabel(String color) =>
      l10n.transactionFlagName(flagColorName(color).toLowerCase());

  /// `Rouge`: what a marker is called until the user names it.
  static String flagColorName(String color) => switch (color) {
    'red' => l10n.transactionRed,
    'orange' => l10n.transactionOrange,
    'green' => l10n.transactionGreen,
    'blue' => l10n.transactionBlue,
    'teal' => l10n.transactionTeal,
    _ => l10n.transactionGray,
  };
}

/// The review of bank lines.
abstract final class ReviewLabels {
  static String emptyText(String? ago, String? bank) => ago == null
      ? l10n.reviewEmpty
      : bank == null
      ? l10n.reviewEmptySynced(ago)
      : l10n.reviewEmptySyncedWith(ago, bank);
}

/// The sync between devices.
abstract final class SyncLabels {
  static const addressHint = '192.168.1.24:47800';
  static const codeHint = '4827-9153';

  static String name(DeviceInfo device) =>
      device.name.isEmpty ? unnamedDevice(device.kind) : device.name;

  static String upToDate(String? ago) => [l10n.syncUpToDate, ?ago].join(' · ');

  static String summary(int devices) =>
      devices == 0 ? l10n.syncSummaryAlone : l10n.syncSummary(devices);

  static String _lastSync(String place, String? ago) =>
      '$place · '
      '${ago == null ? l10n.syncDeviceNeverSynced : l10n.syncDeviceSynced(ago)}';

  static String near(String? ago) => _lastSync(l10n.syncNear, ago);
  static String silent(String? ago) => _lastSync(l10n.syncSilent, ago);
  static String far(String? ago) => _lastSync(l10n.syncFar, ago);
  static String otherBudget(String? ago) =>
      _lastSync(l10n.syncOtherBudget, ago);

  static String removeText({required bool others}) =>
      [l10n.syncRemoveText, if (others) l10n.syncRemoveTextOthers].join(' ');

  static String state(SyncStanding standing) => switch (standing) {
    SyncStanding.alone => l10n.syncNoDevice,
    SyncStanding.running => l10n.syncInProgress,
    SyncStanding.failing => l10n.syncToCheck,
    SyncStanding.away ||
    SyncStanding.elsewhere ||
    SyncStanding.behind => l10n.syncWaitingState,
    SyncStanding.upToDate => l10n.syncUpToDateState,
  };

  static String stateUpToDate(String? ago) =>
      ago == null ? l10n.syncAllExchanged : l10n.syncLastExchange(ago);

  /// Two groups of three digits.
  static String digits(String code) => code.length == 6
      ? '${code.substring(0, 3)}\u00A0${code.substring(3)}'
      : code;

  /// One digit after the other: read as a number, it could not be compared.
  static String spokenDigits(String code) => code.split('').join(' ');

  static String notOffering(List<String> names) => names.length == 1
      ? l10n.syncNotOfferingOne(names.single)
      : l10n.syncNotOfferingMany;

  /// Why the last exchange with a paired device failed, and what to do.
  static String exchangeProblem(SyncProblem problem) => switch (problem) {
    SyncProblem.unreachable => l10n.syncExchangeUnreachable,
    SyncProblem.connectionLost ||
    SyncProblem.timeout ||
    SyncProblem.cancelled ||
    SyncProblem.peerCancelled ||
    SyncProblem.busy => l10n.syncExchangeInterrupted,
    SyncProblem.protocol => l10n.syncExchangeProtocol,
    SyncProblem.tampered => l10n.syncTampered,
    SyncProblem.unsupportedVersion => l10n.syncExchangeUnsupportedVersion,
    SyncProblem.cannotListen => l10n.syncCannotListen,
    SyncProblem.unknownDevice => l10n.syncExchangeUnknownDevice,
    SyncProblem.otherBudget => l10n.syncStateElsewhere,
    SyncProblem.wrongKey ||
    SyncProblem.wrongCode ||
    SyncProblem.badInvite ||
    SyncProblem.noOffer ||
    SyncProblem.tooManyAttempts ||
    SyncProblem.offerExpired ||
    SyncProblem.refused ||
    SyncProblem.notEmpty ||
    SyncProblem.peerNotEmpty => l10n.syncExchangeWrongKey,
    SyncProblem.localOutdated => l10n.syncExchangeLocalOutdated,
    SyncProblem.peerOutdated => l10n.syncExchangePeerOutdated,
    SyncProblem.clockSkew => l10n.syncExchangeClockSkew,
    SyncProblem.sameDevice => l10n.syncExchangeSameDevice,
    SyncProblem.storeFailed => l10n.syncExchangeStoreFailed,
    SyncProblem.peerFailed => l10n.syncExchangePeerFailed,
  };

  /// Why this device could not join another, and what to do.
  static String joinProblem(SyncProblem problem) => switch (problem) {
    SyncProblem.unreachable => l10n.syncJoinUnreachable,
    SyncProblem.connectionLost ||
    SyncProblem.timeout => l10n.syncJoinInterrupted,
    SyncProblem.protocol => l10n.syncJoinProtocol,
    SyncProblem.tampered => l10n.syncTampered,
    SyncProblem.unsupportedVersion => l10n.syncJoinUnsupportedVersion,
    SyncProblem.cannotListen => l10n.syncJoinCannotListen,
    SyncProblem.unknownDevice ||
    SyncProblem.otherBudget ||
    SyncProblem.wrongKey ||
    SyncProblem.wrongCode => l10n.syncJoinWrongCode,
    SyncProblem.localOutdated => l10n.syncJoinLocalOutdated,
    SyncProblem.peerOutdated => l10n.syncJoinPeerOutdated,
    SyncProblem.clockSkew => l10n.syncJoinClockSkew,
    SyncProblem.sameDevice => l10n.syncJoinSameDevice,
    SyncProblem.notEmpty || SyncProblem.peerNotEmpty => l10n.syncJoinNotEmpty,
    SyncProblem.badInvite => l10n.syncJoinBadInvite,
    SyncProblem.noOffer => l10n.syncJoinNoOffer,
    SyncProblem.busy => l10n.syncJoinBusy,
    SyncProblem.tooManyAttempts => l10n.syncJoinTooManyAttempts,
    SyncProblem.offerExpired => l10n.syncJoinOfferExpired,
    SyncProblem.refused => l10n.syncJoinRefused,
    SyncProblem.cancelled => l10n.syncJoinCancelled,
    SyncProblem.peerCancelled => l10n.syncJoinPeerCancelled,
    SyncProblem.storeFailed => l10n.syncJoinStoreFailed,
    SyncProblem.peerFailed => l10n.syncJoinPeerFailed,
  };

  /// Why a new device could not join this one, and what to do.
  static String hostProblem(SyncProblem problem) => switch (problem) {
    SyncProblem.connectionLost ||
    SyncProblem.timeout ||
    SyncProblem.unreachable ||
    SyncProblem.noOffer ||
    SyncProblem.busy => l10n.syncHostInterrupted,
    SyncProblem.protocol => l10n.syncHostProtocol,
    SyncProblem.tampered => l10n.syncTampered,
    SyncProblem.unsupportedVersion => l10n.syncHostUnsupportedVersion,
    SyncProblem.cannotListen => l10n.syncCannotListen,
    SyncProblem.unknownDevice ||
    SyncProblem.otherBudget ||
    SyncProblem.wrongKey ||
    SyncProblem.wrongCode ||
    SyncProblem.badInvite => l10n.syncHostWrongCode,
    SyncProblem.localOutdated => l10n.syncHostLocalOutdated,
    SyncProblem.peerOutdated => l10n.syncHostPeerOutdated,
    SyncProblem.clockSkew => l10n.syncHostClockSkew,
    SyncProblem.sameDevice => l10n.syncHostSameDevice,
    SyncProblem.notEmpty || SyncProblem.peerNotEmpty => l10n.syncHostNotEmpty,
    SyncProblem.tooManyAttempts => l10n.syncHostTooManyAttempts,
    SyncProblem.offerExpired => l10n.syncHostOfferExpired,
    SyncProblem.refused => l10n.syncHostRefused,
    SyncProblem.cancelled => l10n.syncHostCancelled,
    SyncProblem.peerCancelled => l10n.syncHostPeerCancelled,
    SyncProblem.storeFailed => l10n.syncHostStoreFailed,
    SyncProblem.peerFailed => l10n.syncHostPeerFailed,
  };
}
