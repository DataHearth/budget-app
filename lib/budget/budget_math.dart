import 'dart:math' as math;

import '../core/month.dart';
import '../data/database.dart';
import 'settings.dart';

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

  /// Money left, in a category without a goal.
  available,
}

class CategoryBudget {
  const CategoryBudget({
    required this.category,
    required this.carry,
    required this.assigned,
    required this.activity,
    required this.need,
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

  int get available => carry + assigned + activity;

  int get missing => math.max(0, need - assigned);

  bool get hasGoal => category.goalKind != null && category.goalAmount != null;

  bool get _savesTowardsAmount =>
      hasGoal &&
      (category.goalKind == 'target' || category.goalKind == 'balance');

  CategoryStatus get status {
    if (available < 0) return CategoryStatus.over;
    if (missing > 0) return CategoryStatus.under;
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
        return 100;
      case CategoryStatus.empty:
        return 0;
      case CategoryStatus.under:
        return (100 * assigned / need).round().clamp(0, 100);
      case CategoryStatus.onTrack:
        final goal = category.goalAmount!;
        return goal <= 0 ? 100 : (100 * available / goal).round().clamp(0, 100);
      case CategoryStatus.funded:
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

class BudgetMonth {
  const BudgetMonth({
    required this.month,
    required this.toAssign,
    required this.income,
    required this.groups,
    this.uncategorized = const [],
    this.startDay = 1,
  });

  final Month month;

  /// The day of the calendar month budget months start on.
  final int startDay;

  ({DateTime first, DateTime last}) get period => monthPeriod(month, startDay);

  /// Income not yet given to a category; negative when more was assigned
  /// than there is.
  final int toAssign;

  /// Income received during the month.
  final int income;
  final List<GroupBudget> groups;

  /// The transactions through this month that still wait for a category,
  /// latest first, except the bank lines waiting for a review, which get
  /// their category there. Their amounts are already out of [toAssign].
  final List<TransactionRow> uncategorized;

  int get uncategorizedTotal =>
      uncategorized.fold(0, (sum, t) => sum + t.amount);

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
    this.settings = const [],
    this.bankConnections = const [],
    this.bankLinks = const [],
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
  final List<SettingRow> settings;
  final List<BankConnectionRow> bankConnections;
  final List<BankLinkRow> bankLinks;
}

/// Payee of the transaction that brings a new account to its balance.
const openingPayee = 'Solde de départ';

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
/// Each entered transaction answers for one bank line only.
(List<TransactionRow>, List<Duplicate>) splitDuplicates(
  List<TransactionRow> rows,
) {
  bool live(TransactionRow t) => !t.deleted && t.date != null;
  final entered = [
    for (final t in rows)
      if (live(t) && !t.pending && t.bankLabel.isEmpty) t,
  ];
  final duplicates = <Duplicate>[];
  final taken = <String>{};
  final pending = rows.where((t) => live(t) && t.pending).toList()
    ..sort((a, b) => a.id.compareTo(b.id));
  for (final bank in pending) {
    final date = DateTime.parse(bank.date!);
    TransactionRow? closest;
    var gap = duplicateWindow + 1;
    for (final t in entered) {
      if (taken.contains(t.id) ||
          t.accountId != bank.accountId ||
          t.amount != bank.amount) {
        continue;
      }
      final days = date.difference(DateTime.parse(t.date!)).inDays.abs();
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

/// The bank transactions that wait for the user's approval, latest first.
List<TransactionRow> awaitingReview(BudgetData data) {
  return [
    for (final t in data.transactions)
      if (!t.deleted && t.pending && t.date != null) t,
    for (final d in data.duplicates) d.bank,
  ]..sort((a, b) {
    final byDate = b.date!.compareTo(a.date!);
    return byDate != 0 ? byDate : a.id.compareTo(b.id);
  });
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

/// What the goal of [category] asks to assign in [month], given what the
/// category carried over; 0 without a goal.
int goalNeed(CategoryRow category, Month month, int carry) {
  final amount = category.goalAmount;
  if (amount == null) return 0;
  switch (category.goalKind) {
    case 'monthly':
      return amount;
    case 'yearly':
      return (amount / 12).ceil();
    case 'target':
      final due = category.goalMonth;
      final monthsLeft = due == null
          ? 1
          : math.max(1, month.monthsUntil(Month.parse(due)) + 1);
      return math.max(0, ((amount - carry) / monthsLeft).ceil());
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
  final activity = <(String, Month), int>{};
  final inflows = <Month, int>{};
  Month first = month;
  for (final t in data.transactions) {
    final date = t.date;
    if (t.deleted || date == null || !budgetAccounts.contains(t.accountId)) {
      continue;
    }
    final m = monthOf(date);
    if (m.compareTo(first) < 0) first = m;
    if (t.inflow) {
      inflows[m] = (inflows[m] ?? 0) + t.amount;
    } else if (t.categoryId != null) {
      final key = (t.categoryId!, m);
      activity[key] = (activity[key] ?? 0) + t.amount;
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
        need: goalNeed(c, m, carry[c.id]!),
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

  final groups = data.groups.where((g) => !g.deleted).toList()
    ..sort((a, b) => a.position.compareTo(b.position));
  return BudgetMonth(
    month: month,
    startDay: startDay,
    toAssign: toAssign,
    income: inflows[month] ?? 0,
    uncategorized:
        loose
            .where((t) => !t.pending && monthOf(t.date!).compareTo(month) <= 0)
            .toList()
          ..sort((a, b) => b.date!.compareTo(a.date!)),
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
