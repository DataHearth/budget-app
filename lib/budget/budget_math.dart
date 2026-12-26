import 'dart:math' as math;

import '../core/month.dart';
import '../data/database.dart';
import 'settings.dart';
import 'split.dart';

enum CategoryStatus {
  /// More was spent than the category held.
  over,

  /// The goal still needs money this month.
  under,

  /// A savings goal (target or reserve) that needs nothing more this month.
  onTrack,

  /// Everything assigned was spent.
  spent,

  /// Nothing assigned, nothing spent.
  empty,

  /// Money left, and the goal of the month is met.
  funded,

  /// The goal is paused this month: it asks for nothing, met or not.
  paused,

  /// Money left, in a category without a goal.
  available,

  /// The money kept for the bill of a credit card.
  card,
}

class CategoryBudget {
  const CategoryBudget({
    required this.category,
    required this.carry,
    required this.assigned,
    required this.activity,
    required this.need,
    this.paused = false,
  });

  final CategoryRow category;

  /// What was left at the end of the previous month. Never negative:
  /// overspending is taken out of « à attribuer » instead of following the
  /// category.
  final int carry;
  final int assigned;

  /// Sum of the month's transactions; negative when money went out.
  final int activity;

  /// What the goal asks to assign this month; 0 without a goal.
  final int need;

  /// Whether the goal is paused this month.
  final bool paused;

  int get available => carry + assigned + activity;

  int get missing => math.max(0, need - assigned);

  bool get hasGoal => category.goalKind != null && category.goalAmount != null;

  /// Keeps the money of a credit card's bill instead of being spent from.
  bool get isCard => category.accountId != null;

  bool get _savesTowardsAmount =>
      hasGoal &&
      (category.goalKind == 'target' || category.goalKind == 'balance');

  CategoryStatus get status {
    if (isCard) return CategoryStatus.card;
    if (available < 0) return CategoryStatus.over;
    if (missing > 0) return CategoryStatus.under;
    if (paused && !(available == 0 && activity < 0)) {
      return CategoryStatus.paused;
    }
    if (_savesTowardsAmount) return CategoryStatus.onTrack;
    if (available == 0) {
      return activity < 0 ? CategoryStatus.spent : CategoryStatus.empty;
    }
    return hasGoal ? CategoryStatus.funded : CategoryStatus.available;
  }

  /// Fill of the progress bar, 0 to 100. What it measures depends on
  /// [status]: goal funding when under, savings progress when on track,
  /// share spent otherwise.
  int get percent {
    switch (status) {
      case CategoryStatus.over:
      case CategoryStatus.spent:
      case CategoryStatus.card:
        return 100;
      case CategoryStatus.empty:
        return 0;
      case CategoryStatus.under:
        return (100 * assigned / need).round().clamp(0, 100);
      case CategoryStatus.onTrack:
        final goal = category.goalAmount!;
        return goal <= 0 ? 100 : (100 * available / goal).round().clamp(0, 100);
      case CategoryStatus.funded:
      case CategoryStatus.paused:
      case CategoryStatus.available:
        final budgeted = assigned + carry;
        return budgeted <= 0
            ? 0
            : (100 * -activity / budgeted).round().clamp(0, 100);
    }
  }
}

class GroupBudget {
  const GroupBudget(this.group, this.categories);

  final GroupRow group;
  final List<CategoryBudget> categories;

  int get assigned => categories.fold(0, (sum, c) => sum + c.assigned);
  int get activity => categories.fold(0, (sum, c) => sum + c.activity);
  int get available => categories.fold(0, (sum, c) => sum + c.available);
}

/// What brings a negative [BudgetMonth.toAssign] back to zero.
enum Shortfall {
  /// Taking back what a category still holds.
  overassigned,

  /// Giving their category to the bank lines that wait for a review.
  toReview,

  /// Giving a category to the transactions that have none.
  uncategorized,

  /// Money coming in: more went out than there was.
  overspent;

  /// Whether transactions left to look at are all there is to it, rather than
  /// a mistake.
  bool get toCheck => this == toReview || this == uncategorized;
}

class BudgetMonth {
  const BudgetMonth({
    required this.month,
    required this.unassigned,
    this.neededLater = 0,
    required this.income,
    required this.groups,
    this.uncategorized = const [],
    this.unreviewed = const [],
    this.holdsMoney = false,
    this.startDay = 1,
  });

  final Month month;

  /// The day of the calendar month budget months start on.
  final int startDay;

  ({DateTime first, DateTime last}) get period => monthPeriod(month, startDay);

  /// Income through this month not given to a category by its end; negative
  /// when more was assigned than there is.
  final int unassigned;

  /// What the months after this one assign beyond their own income.
  final int neededLater;

  /// What is left of [unassigned] once the later months have taken what they
  /// already assigned. It stops at zero: beyond, those months are the ones
  /// that assign too much, and they say so.
  int get toAssign => toAssignAfter(0);

  /// [toAssign] once [delta] more is assigned this month.
  int toAssignAfter(int delta) {
    final left = unassigned - delta;
    return left <= 0 ? left : math.max(0, left - neededLater);
  }

  /// Income received during the month.
  final int income;
  final List<GroupBudget> groups;

  /// The transactions through this month that still wait for a category,
  /// latest first, except the bank lines waiting for a review, which get
  /// their category there. Their amounts are already out of [toAssign].
  final List<TransactionRow> uncategorized;

  /// The bank lines [uncategorized] leaves to the review. Their amounts are
  /// out of [toAssign] as well.
  final List<TransactionRow> unreviewed;

  /// Whether a category, hidden ones included, has money to give back.
  final bool holdsMoney;

  int get uncategorizedTotal =>
      uncategorized.fold(0, (sum, t) => sum + t.amount);

  /// Null while [toAssign] is not negative.
  Shortfall? get shortfall {
    if (toAssign >= 0) return null;
    if (holdsMoney) return Shortfall.overassigned;
    if (unreviewed.fold(0, (sum, t) => sum + t.amount) < 0) {
      return Shortfall.toReview;
    }
    return uncategorizedTotal < 0
        ? Shortfall.uncategorized
        : Shortfall.overspent;
  }

  Iterable<CategoryBudget> get categories => groups.expand((g) => g.categories);

  int get carry => categories.fold(0, (sum, c) => sum + c.carry);
  int get assigned => categories.fold(0, (sum, c) => sum + c.assigned);
  int get activity => categories.fold(0, (sum, c) => sum + c.activity);
  int get available => categories.fold(0, (sum, c) => sum + c.available);

  Iterable<CategoryBudget> get underfunded =>
      categories.where((c) => c.status == CategoryStatus.under);

  Iterable<CategoryBudget> get overspent =>
      categories.where((c) => c.status == CategoryStatus.over);

  int get missing => underfunded.fold(0, (sum, c) => sum + c.missing);
}

/// The raw rows the budget is computed from.
class BudgetData {
  const BudgetData({
    required this.groups,
    required this.categories,
    required this.assignments,
    required this.accounts,
    required this.transactions,
    this.duplicates = const [],
    this.scheduled = const [],
    this.payees = const [],
    this.payeeRules = const [],
    this.settings = const [],
    this.bankConnections = const [],
    this.bankLinks = const [],
    this.monthNotes = const [],
  });

  final List<GroupRow> groups;
  final List<CategoryRow> categories;
  final List<AssignmentRow> assignments;
  final List<AccountRow> accounts;

  /// Without the bank lines of [duplicates].
  final List<TransactionRow> transactions;

  /// Counted nowhere until the user merges or keeps them: until then they
  /// are presumed to be a second record of the same payment.
  final List<Duplicate> duplicates;

  /// Not counted anywhere until they are entered.
  final List<ScheduledRow> scheduled;

  final List<PayeeRow> payees;
  final List<PayeeRuleRow> payeeRules;
  final List<SettingRow> settings;
  final List<BankConnectionRow> bankConnections;
  final List<BankLinkRow> bankLinks;
  final List<MonthNoteRow> monthNotes;
}

/// Payee of the transaction that brings a new account to its balance.
const openingPayee = 'Solde de départ';

/// Payee of the transaction a reconciliation adds when the cleared balance
/// and the bank's differ.
const adjustmentPayee = 'Ajustement de rapprochement';

/// What the payee of both halves of a transfer starts with, before the
/// accounts.
const transferPrefix = 'Virement\u00A0: ';

String transferPayee(String from, String to) => '$transferPrefix$from → $to';

/// [rows] with a payee on every transfer: those brought in from YNAB are
/// stored without one.
List<TransactionRow> nameTransfers(
  List<TransactionRow> rows,
  List<AccountRow> accounts,
) {
  final names = {for (final a in accounts) a.id: a.name};
  final accountOf = {for (final t in rows) t.id: t.accountId};
  return [
    for (final t in rows)
      if (t.payee.isEmpty && accountOf.containsKey(t.transferId))
        t.copyWith(
          payee: _between(
            names[t.accountId],
            names[accountOf[t.transferId]],
            t.amount,
          ),
        )
      else
        t,
  ];
}

/// The same for scheduled transactions.
List<ScheduledRow> nameScheduledTransfers(
  List<ScheduledRow> rows,
  List<AccountRow> accounts,
) {
  final names = {for (final a in accounts) a.id: a.name};
  return [
    for (final s in rows)
      if (s.payee.isEmpty && s.transferAccountId != null)
        s.copyWith(
          payee: _between(
            names[s.accountId],
            names[s.transferAccountId],
            s.amount,
          ),
        )
      else
        s,
  ];
}

String _between(String? account, String? other, int amount) => amount > 0
    ? transferPayee(other ?? '', account ?? '')
    : transferPayee(account ?? '', other ?? '');

/// The group a credit account's payment category is created in when the
/// budget has none yet.
const cardGroupName = 'Paiements carte';
const cardGroupId = 'card-payments';

/// The transactions of budget accounts that say neither where the money came
/// from nor what it was spent on. A transfer between two budget accounts needs
/// no category, and neither does an opening balance.
List<TransactionRow> uncategorized(BudgetData data) {
  final budgetAccounts = {
    for (final a in data.accounts)
      if (!a.deleted && a.kind != 'tracking') a.id,
  };
  final accountOf = {
    for (final t in data.transactions)
      if (!t.deleted) t.id: t.accountId,
  };
  return [
    for (final t in data.transactions)
      if (!t.deleted &&
          t.date != null &&
          budgetAccounts.contains(t.accountId) &&
          !t.inflow &&
          t.categoryId == null &&
          !t.isSplit &&
          t.payee != openingPayee &&
          !budgetAccounts.contains(accountOf[t.transferId]))
        t,
  ];
}

/// A bank line set aside because it most likely repeats [entered], which the
/// user typed.
typedef Duplicate = ({TransactionRow bank, TransactionRow entered});

/// How far apart, in days, the bank may date a payment from the day the user
/// wrote it down: a card payment often clears a few days later.
const duplicateWindow = 4;

/// Separates from [rows] the pending bank lines that repeat a transaction
/// entered by hand: same account, same amount, a few days apart at most.
/// Each entered transaction answers for one bank line only. The order of
/// [rows], which differs between devices, changes nothing to the pairs.
(List<TransactionRow>, List<Duplicate>) splitDuplicates(
  List<TransactionRow> rows,
) {
  bool live(TransactionRow t) => !t.deleted && t.date != null;
  final entered = [
    for (final t in rows)
      if (live(t) && !t.pending && t.bankLabel.isEmpty) t,
  ]..sort((a, b) => a.id.compareTo(b.id));
  final duplicates = <Duplicate>[];
  final taken = <String>{};
  final pending = rows.where((t) => live(t) && t.pending).toList()
    ..sort((a, b) => a.id.compareTo(b.id));
  for (final bank in pending) {
    final date = parseDay(bank.date!);
    TransactionRow? closest;
    var gap = duplicateWindow + 1;
    for (final t in entered) {
      if (taken.contains(t.id) ||
          t.accountId != bank.accountId ||
          t.amount != bank.amount) {
        continue;
      }
      final days = daysBetween(date, parseDay(t.date!)).abs();
      if (days < gap) {
        closest = t;
        gap = days;
      }
    }
    if (closest != null) {
      taken.add(closest.id);
      duplicates.add((bank: bank, entered: closest));
    }
  }
  final aside = {for (final d in duplicates) d.bank.id};
  return (rows.where((t) => !aside.contains(t.id)).toList(), duplicates);
}

/// Latest first, then by what the bank wrote, the payee and the amount.
/// Ids are random: ordered by them, the transactions of one day would come
/// in another order on each device and each import.
int newestFirst(TransactionRow a, TransactionRow b) {
  final byDate = (b.date ?? '').compareTo(a.date ?? '');
  if (byDate != 0) return byDate;
  final byLabel = a.bankLabel.compareTo(b.bankLabel);
  if (byLabel != 0) return byLabel;
  final byPayee = a.payee.compareTo(b.payee);
  if (byPayee != 0) return byPayee;
  final byAmount = a.amount.compareTo(b.amount);
  return byAmount != 0 ? byAmount : a.id.compareTo(b.id);
}

/// The bank transactions that wait for the user's approval, in the order
/// of [newestFirst].
List<TransactionRow> awaitingReview(BudgetData data) {
  return [
    for (final t in data.transactions)
      if (!t.deleted && t.pending && t.date != null) t,
    for (final d in data.duplicates) d.bank,
  ]..sort(newestFirst);
}

/// What an account still asks of the user: bank lines to review, and
/// transactions entered by hand that have no category yet.
typedef Attention = ({int toReview, int uncategorized});

Map<String, Attention> accountAttention(BudgetData data) {
  final byAccount = <String, Attention>{};
  void count(TransactionRow t, {required bool review}) {
    final account = t.accountId;
    if (account == null) return;
    final now = byAccount[account] ?? (toReview: 0, uncategorized: 0);
    byAccount[account] = (
      toReview: now.toReview + (review ? 1 : 0),
      uncategorized: now.uncategorized + (review ? 0 : 1),
    );
  }

  for (final t in awaitingReview(data)) {
    count(t, review: true);
  }
  for (final t in uncategorized(data)) {
    // A bank line gets its category in the review, where it is counted.
    if (!t.pending) count(t, review: false);
  }
  return byAccount;
}

Attention totalAttention(Iterable<Attention> accounts) => accounts.fold(
  (toReview: 0, uncategorized: 0),
  (sum, a) => (
    toReview: sum.toReview + a.toReview,
    uncategorized: sum.uncategorized + a.uncategorized,
  ),
);

/// Months between two due dates of a goal that comes back.
int goalPeriod(CategoryRow category) => math.max(1, category.goalEvery ?? 12);

/// The month the goal of [category] falls due for [month]: a goal that comes
/// back moves on to its next due date once its month has passed.
Month? goalDueMonth(CategoryRow category, Month month) {
  final key = category.goalMonth;
  if (key == null) return null;
  var due = Month.parse(key);
  if (category.goalKind == 'yearly' ||
      (category.goalKind == 'target' && category.goalRepeat)) {
    final period = goalPeriod(category);
    while (due.compareTo(month) < 0) {
      due = due.plus(period);
    }
  }
  return due;
}

/// What was assigned to [category] for the coming due date of its yearly goal
/// before [month], [assigned] giving what each month was assigned.
int goalSetAside(
  CategoryRow category,
  Month month,
  int Function(Month month) assigned,
) {
  if (category.goalKind != 'yearly') return 0;
  final due = goalDueMonth(category, month);
  if (due == null) return 0;
  var sum = 0;
  for (
    var m = due.plus(1 - goalPeriod(category));
    m.compareTo(month) < 0;
    m = m.next
  ) {
    sum += assigned(m);
  }
  return sum;
}

/// What the goal of [category] asks to assign in [month], given what the
/// category carried over and its [goalSetAside]; 0 without a goal, or in the
/// month it is paused.
int goalNeed(CategoryRow category, Month month, int carry, {int setAside = 0}) {
  final amount = category.goalAmount;
  if (amount == null || category.goalSnoozed == month.key) return 0;
  switch (category.goalKind) {
    case 'monthly':
      return category.goalRefill ? math.max(0, amount - carry) : amount;
    case 'yearly':
      final due = goalDueMonth(category, month);
      final monthsLeft = due == null
          ? goalPeriod(category)
          : month.monthsUntil(due) + 1;
      final have = category.goalRefill ? carry : setAside;
      return math.max(0, ((amount - have) / monthsLeft).ceil());
    case 'target':
      final due = goalDueMonth(category, month);
      final monthsLeft = due == null
          ? 1
          : math.max(1, month.monthsUntil(due) + 1);
      return math.max(0, ((amount - carry) / monthsLeft).ceil());
    case 'balance':
      // No date to spread it over: the reserve asks this month for all it
      // lacks, as YNAB's « have a balance of » does.
      return math.max(0, amount - carry);
    default:
      return 0;
  }
}

/// The day of the calendar month the budget months of [data] start on.
int monthStartDay(BudgetData data) =>
    readSettings(data.settings).monthStart.day;

/// The budget month [date], a `YYYY-MM-DD` key, belongs to in [data].
Month budgetMonthOfDay(BudgetData data, String date) =>
    budgetMonthOf(parseDay(date), monthStartDay(data));

BudgetMonth computeBudget(BudgetData data, Month month) {
  final startDay = monthStartDay(data);
  Month monthOf(String date) => budgetMonthOf(parseDay(date), startDay);
  final budgetAccounts = {
    for (final a in data.accounts)
      if (!a.deleted && a.kind != 'tracking') a.id,
  };
  final payment = {
    for (final c in data.categories)
      if (!c.deleted && c.accountId != null) c.accountId!: c.id,
  };
  final accountOf = {
    for (final t in data.transactions)
      if (!t.deleted) t.id: t.accountId,
  };
  final activity = <(String, Month), int>{};
  final inflows = <Month, int>{};
  Month first = month;
  void add(String category, Month m, int amount) {
    activity[(category, m)] = (activity[(category, m)] ?? 0) + amount;
  }

  for (final t in data.transactions) {
    final date = t.date;
    if (t.deleted || date == null || !budgetAccounts.contains(t.accountId)) {
      continue;
    }
    final m = monthOf(date);
    if (m.compareTo(first) < 0) first = m;
    if (t.inflow) {
      inflows[m] = (inflows[m] ?? 0) + t.amount;
      continue;
    }
    final shares = t.shares;
    for (final share in shares) {
      add(share.categoryId, m, share.amount);
    }
    // What a card spends from a category is owed to the bank: it goes to
    // the card's payment category, and paying the card takes it out.
    final card = payment[t.accountId];
    if (card == null) continue;
    for (final share in shares) {
      if (share.categoryId != card) add(card, m, -share.amount);
    }
    if (shares.isEmpty && budgetAccounts.contains(accountOf[t.transferId])) {
      add(card, m, -t.amount);
    }
  }
  final assigned = <(String, Month), int>{};
  for (final a in data.assignments) {
    if (a.categoryId == null || a.month == null) continue;
    final m = Month.parse(a.month!);
    if (m.compareTo(first) < 0) first = m;
    assigned[(a.categoryId!, m)] = a.amount;
  }

  // Money that left without a category is gone all the same: counting it as
  // still assignable would let the budget promise more than the accounts
  // hold.
  final loose = uncategorized(data);
  final unexplained = <Month, int>{};
  for (final t in loose) {
    final m = monthOf(t.date!);
    unexplained[m] = (unexplained[m] ?? 0) + t.amount;
  }

  var toAssign = 0;
  final carry = {for (final c in data.categories) c.id: 0};
  final current = <String, CategoryBudget>{};
  for (var m = first; m.compareTo(month) <= 0; m = m.next) {
    toAssign += (inflows[m] ?? 0) + (unexplained[m] ?? 0);
    for (final c in data.categories) {
      if (c.deleted) {
        // What was assigned to a deleted category is free again, but what
        // was spent from it is still gone.
        toAssign += activity[(c.id, m)] ?? 0;
        continue;
      }
      final line = CategoryBudget(
        category: c,
        carry: carry[c.id]!,
        assigned: assigned[(c.id, m)] ?? 0,
        activity: activity[(c.id, m)] ?? 0,
        need: m == month
            ? goalNeed(
                c,
                m,
                carry[c.id]!,
                setAside: goalSetAside(c, m, (m) => assigned[(c.id, m)] ?? 0),
              )
            : 0,
        paused:
            c.goalKind != null &&
            c.goalAmount != null &&
            c.goalSnoozed == m.key,
      );
      toAssign -= line.assigned;
      if (m == month) {
        current[c.id] = line;
      } else {
        if (line.available < 0) toAssign += line.available;
        carry[c.id] = math.max(0, line.available);
      }
    }
  }

  final live = {
    for (final c in data.categories)
      if (!c.deleted) c.id,
  };
  final later = <Month, int>{};
  inflows.forEach((m, amount) => later[m] = amount);
  assigned.forEach((key, amount) {
    final (category, m) = key;
    if (live.contains(category)) later[m] = (later[m] ?? 0) - amount;
  });
  // Income of a later month only covers what is assigned from then on.
  var balance = 0;
  var neededLater = 0;
  for (final m
      in later.keys.where((m) => m.compareTo(month) > 0).toList()..sort()) {
    balance += later[m]!;
    neededLater = math.max(neededLater, -balance);
  }

  final groups = data.groups.where((g) => !g.deleted).toList()
    ..sort((a, b) => a.position.compareTo(b.position));
  final past = loose.where((t) => monthOf(t.date!).compareTo(month) <= 0);
  return BudgetMonth(
    month: month,
    startDay: startDay,
    unassigned: toAssign,
    neededLater: neededLater,
    income: inflows[month] ?? 0,
    uncategorized: past.where((t) => !t.pending).toList()
      ..sort((a, b) => b.date!.compareTo(a.date!)),
    unreviewed: past.where((t) => t.pending).toList(),
    // The money of a card is owed to the bank, unless it was assigned there.
    holdsMoney: current.values.any(
      (line) => line.available > 0 && (!line.isCard || line.assigned > 0),
    ),
    groups: [
      for (final g in groups)
        GroupBudget(g, [
          for (final c
              in data.categories
                  .where((c) => c.groupId == g.id && !c.deleted && !c.hidden)
                  .toList()
                ..sort((a, b) => a.position.compareTo(b.position)))
            current[c.id]!,
        ]),
    ],
  );
}

/// The balance of every account that has at least one transaction.
Map<String, int> accountBalances(BudgetData data) {
  final balances = <String, int>{};
  for (final t in data.transactions) {
    final account = t.accountId;
    if (t.deleted || account == null) continue;
    balances[account] = (balances[account] ?? 0) + t.amount;
  }
  return balances;
}

/// The earliest month [data] holds a transaction or an assignment in.
Month? firstBudgetMonth(BudgetData data) {
  final startDay = monthStartDay(data);
  Month? first;
  void see(Month m) {
    if (first == null || m.compareTo(first!) < 0) first = m;
  }

  for (final t in data.transactions) {
    if (!t.deleted && t.date != null) {
      see(budgetMonthOf(parseDay(t.date!), startDay));
    }
  }
  for (final a in data.assignments) {
    if (a.month != null) see(Month.parse(a.month!));
  }
  return first;
}

/// How many months the averages look back over.
const averageMonths = 6;

/// The budgets of the months before [month], latest first: [averageMonths]
/// of them at most, and none from before the budget's first month.
List<BudgetMonth> pastBudgets(BudgetData data, Month month) {
  final first = firstBudgetMonth(data);
  if (first == null) return const [];
  return [
    for (
      var m = month.previous, i = 0;
      i < averageMonths && m.compareTo(first) >= 0;
      m = m.previous, i++
    )
      computeBudget(data, m),
  ];
}

/// What [category] holds in [budget], or null when it is not there.
CategoryBudget? lineOf(BudgetMonth budget, String category) =>
    budget.categories.where((l) => l.category.id == category).firstOrNull;

/// What [category] was assigned on average over [past], or null without
/// any past month.
int? averageAssigned(List<BudgetMonth> past, String category) {
  if (past.isEmpty) return null;
  final sum = past.fold(0, (s, b) => s + (lineOf(b, category)?.assigned ?? 0));
  return (sum / past.length).round();
}

/// What [category] spent on average over [past], refunds left aside, or
/// null without any past month.
int? averageSpent(List<BudgetMonth> past, String category) {
  if (past.isEmpty) return null;
  final sum = past.fold(
    0,
    (s, b) => s + math.max(0, -(lineOf(b, category)?.activity ?? 0)),
  );
  return (sum / past.length).round();
}

/// The ways auto-assign can set the amounts of a month, in the order they
/// are offered.
enum AutoAssign {
  /// Gives each goal what it lacks this month.
  goals,

  /// What each category was assigned the month before.
  lastMonth,

  /// What each category spent the month before.
  spentLastMonth,

  /// What each category was assigned on average.
  averageAssigned,

  /// What each category spent on average.
  averageSpent,

  /// Nothing.
  reset,

  /// Takes back what is left in each category.
  emptyAvailable,
}

/// One category whose amount auto-assign changes, and the amount it sets.
typedef AutoChange = ({CategoryBudget line, int target});

/// What [option] would assign to the categories of [budget], given the
/// [past] months, latest first: only the categories it changes. Card
/// payment categories are left alone, and an option that needs a past
/// month changes nothing without one.
List<AutoChange> autoAssign(
  BudgetMonth budget,
  List<BudgetMonth> past,
  AutoAssign option,
) {
  final last = past.firstOrNull;
  int target(CategoryBudget line) {
    final id = line.category.id;
    return switch (option) {
      AutoAssign.goals =>
        line.status == CategoryStatus.under
            ? line.assigned + line.missing
            : line.assigned,
      AutoAssign.lastMonth =>
        last == null ? line.assigned : lineOf(last, id)?.assigned ?? 0,
      AutoAssign.spentLastMonth =>
        last == null
            ? line.assigned
            : math.max(0, -(lineOf(last, id)?.activity ?? 0)),
      AutoAssign.averageAssigned => averageAssigned(past, id) ?? line.assigned,
      AutoAssign.averageSpent => averageSpent(past, id) ?? line.assigned,
      AutoAssign.reset => 0,
      AutoAssign.emptyAvailable => line.assigned - math.max(0, line.available),
    };
  }

  return [
    for (final line in budget.categories)
      if (!line.isCard)
        if (target(line) case final t when t != line.assigned)
          (line: line, target: t),
  ];
}
