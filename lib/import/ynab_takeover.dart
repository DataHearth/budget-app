import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;

import '../budget/account_types.dart';
import '../budget/budget_math.dart';
import '../core/month.dart';
import '../data/database.dart';
import 'ynab.dart';

/// How much history a takeover brings.
enum YnabRange {
  /// Every transaction and every month.
  all,

  /// From the 1st of January: one opening line per account replaces what
  /// came before.
  year,

  /// Only the balances, the categories and what is assigned from the
  /// current month on.
  balances,
}

/// What the user kept of a plan, and how.
class YnabChoices {
  const YnabChoices({
    this.off = const {},
    this.types = const {},
    this.hidden = true,
    this.range = YnabRange.all,
  });

  /// The accounts left out, by plan id.
  final Set<String> off;

  /// The account types the user changed, by plan id.
  final Map<String, String> types;

  /// Whether the hidden categories come along, hidden.
  final bool hidden;
  final YnabRange range;

  YnabChoices copyWith({
    Set<String>? off,
    Map<String, String>? types,
    bool? hidden,
    YnabRange? range,
  }) => YnabChoices(
    off: off ?? this.off,
    types: types ?? this.types,
    hidden: hidden ?? this.hidden,
    range: range ?? this.range,
  );
}

/// The first month a [range] keeps, or null when it keeps them all.
Month? firstKept(YnabRange range, DateTime today) => switch (range) {
  YnabRange.all => null,
  YnabRange.year => Month(today.year, 1),
  YnabRange.balances => Month.of(today),
};

/// The payee Pécule writes for a line YNAB names [payee].
String _payee(String payee) {
  if (payee == ynabStartingBalance) return openingPayee;
  final transfer = RegExp(r'^Transfer : (.+)$').firstMatch(payee);
  if (transfer != null) return '$transferPrefix${transfer[1]}';
  return payee;
}

/// Brings each account followed off the budget to the balance YNAB gives it:
/// a loan can owe more there than its lines add up to. A budget account is
/// left as it is, since the line would have to be filed somewhere: the check
/// before the takeover shows the gap.
List<TransactionRow> _adjustments(
  YnabPlan plan,
  List<AccountRow> accounts,
  String Function(String planId) id,
  String Function() newId,
  String day,
) {
  if (plan.source != YnabSource.api) return const [];
  final tracked = {
    for (final a in accounts)
      if (a.kind == 'tracking') a.id,
  };
  final sums = <String, int>{};
  for (final t in plan.transactions) {
    sums[t.accountId] = (sums[t.accountId] ?? 0) + t.amount;
  }
  return [
    for (final a in plan.accounts)
      if (tracked.contains(id(a.id)) && a.balance != (sums[a.id] ?? 0))
        TransactionRow(
          id: newId(),
          accountId: id(a.id),
          date: day,
          payee: adjustmentPayee,
          memo: '',
          amount: a.balance - (sums[a.id] ?? 0),
          inflow: false,
          cleared: true,
          pending: false,
          bankLabel: '',
          deleted: false,
          reconciled: false,
        ),
  ];
}

/// The budget [plan] becomes with [choices], as the rows Pécule stores,
/// each given an id by [newId]. Reading it as a budget gives the balances
/// and the « à attribuer » the takeover will show.
///
/// With a [YnabRange] other than [YnabRange.all], what comes before the
/// first month kept is summed up: each account opens with its balance on
/// that day, and each category starts with what it had left, added to what
/// it is assigned that month. The « à attribuer » then comes out as it would
/// with the whole history.
BudgetData ynabBudget(
  YnabPlan plan,
  YnabChoices choices, {
  required DateTime today,
  required String Function() newId,
}) {
  final ids = <String, String>{};
  String id(String planId) => ids.putIfAbsent(planId, newId);

  // YNAB says an account is closed, not when.
  final lastLine = <String, String>{};
  for (final t in plan.transactions) {
    final last = lastLine[t.accountId];
    if (last == null || t.date.compareTo(last) > 0) {
      lastLine[t.accountId] = t.date;
    }
  }
  final accounts = [
    for (final a in plan.accounts)
      if (!choices.off.contains(a.id))
        () {
          final type = choices.types[a.id] ?? a.type;
          final loan = type == loanType ? a.loan : null;
          return AccountRow(
            id: id(a.id),
            name: a.name,
            kind: kindOfType(type),
            type: type,
            deleted: false,
            pinned: false,
            closedOn: a.closed ? lastLine[a.id] ?? dayKey(today) : null,
            reconciledOn: a.reconciledOn,
            loanRate: loan?.rate,
            loanInsurance: loan?.insurance == 0 ? null : loan?.insurance,
            loanFrom: loan == null ? null : Month.of(today).key,
          );
        }(),
  ];
  final kept = {
    for (final a in plan.accounts)
      if (!choices.off.contains(a.id)) a.id,
  };
  final groups = [
    for (final (i, g) in plan.groups.indexed)
      GroupRow(id: id(g.id), name: g.name, position: i, deleted: false),
  ];
  final position = <String, int>{};
  final categories = [
    for (final c in plan.categories)
      if (choices.hidden || !c.hidden)
        CategoryRow(
          id: id(c.id),
          groupId: id(c.groupId),
          name: c.name,
          position: position.update(c.groupId, (p) => p + 1, ifAbsent: () => 0),
          hidden: c.hidden,
          deleted: false,
          goalKind: c.goal?.kind,
          goalAmount: c.goal?.amount,
          goalDay: c.goal?.day,
          goalMonth: c.goal?.month,
          goalEvery: c.goal?.every,
          goalRefill: c.goal?.refill ?? false,
          goalRepeat: false,
          goalSnoozed: c.goal?.snoozed,
        ),
  ];
  final keptCategories = {
    for (final c in plan.categories)
      if (choices.hidden || !c.hidden) c.id,
  };
  String? category(String? planId) =>
      planId != null && keptCategories.contains(planId) ? id(planId) : null;

  final byId = {for (final t in plan.transactions) t.id: t};
  final transactions = [
    for (final t in plan.transactions)
      if (kept.contains(t.accountId))
        () {
          final other = byId[t.transferId];
          final paired = other != null && kept.contains(other.accountId);
          return TransactionRow(
            id: id(t.id),
            accountId: id(t.accountId),
            date: t.date,
            payee: paired ? '' : _payee(t.payee),
            memo: t.memo,
            amount: t.amount,
            categoryId: category(t.categoryId),
            inflow: t.inflow,
            cleared: t.cleared,
            transferId: paired ? id(other.id) : null,
            pending: false,
            bankLabel: '',
            deleted: false,
            reconciled: t.reconciled,
          );
        }(),
    ..._adjustments(plan, accounts, id, newId, dayKey(today)),
  ];
  final assignments = [
    for (final MapEntry(key: (planId, month), value: amount)
        in plan.assignments.entries)
      if (category(planId) case final c?)
        AssignmentRow(
          id: '$c|$month',
          categoryId: c,
          month: month,
          amount: amount,
        ),
  ];
  final scheduled = [
    for (final s in plan.scheduled)
      if (kept.contains(s.accountId))
        ScheduledRow(
          id: id(s.id),
          accountId: id(s.accountId),
          date: s.date,
          payee:
              s.transferAccountId != null && kept.contains(s.transferAccountId)
              ? ''
              : _payee(s.payee),
          memo: s.memo,
          amount: s.amount,
          categoryId: category(s.categoryId),
          inflow: s.inflow,
          transferAccountId:
              s.transferAccountId != null && kept.contains(s.transferAccountId)
              ? id(s.transferAccountId!)
              : null,
          every: s.every?.name,
          day: int.parse(s.date.substring(8, 10)),
          deleted: false,
        ),
  ];

  final whole = BudgetData(
    groups: groups,
    categories: categories,
    assignments: assignments,
    accounts: accounts,
    transactions: transactions,
    scheduled: scheduled,
  );
  final first = firstKept(choices.range, today);
  if (first == null) return whole;
  return _from(whole, first, newId);
}

/// [whole] from [first] on, what came before summed up.
BudgetData _from(BudgetData whole, Month first, String Function() newId) {
  final start = '${first.key}-01';
  final before = [
    for (final t in whole.transactions)
      if (t.date!.compareTo(start) < 0) t,
  ];
  // Carry over what each category had left, as the budget computes it. A
  // hidden category still carries money, but the budget only lists the
  // visible ones.
  final visible = BudgetData(
    groups: whole.groups,
    categories: [for (final c in whole.categories) c.copyWith(hidden: false)],
    assignments: whole.assignments,
    accounts: whole.accounts,
    transactions: whole.transactions,
  );
  final carry = <String, int>{};
  final hasPast =
      before.isNotEmpty ||
      whole.assignments.any((a) => a.month!.compareTo(first.key) < 0);
  if (hasPast) {
    for (final c in computeBudget(visible, first.previous).categories) {
      carry[c.category.id] = math.max(0, c.available);
    }
  }

  final budgetAccounts = {
    for (final a in whole.accounts)
      if (a.kind != 'tracking') a.id,
  };
  final accountOf = {for (final t in whole.transactions) t.id: t.accountId};
  final counted = <String, int>{};
  final silent = <String, int>{};
  for (final t in before) {
    final account = t.accountId!;
    // An opening balance nobody filed is left out of « à attribuer »: so is
    // the line that replaces it.
    final ignored =
        budgetAccounts.contains(account) &&
        t.payee == openingPayee &&
        !t.inflow &&
        t.categoryId == null &&
        !budgetAccounts.contains(accountOf[t.transferId]);
    final into = ignored || !budgetAccounts.contains(account)
        ? silent
        : counted;
    into[account] = (into[account] ?? 0) + t.amount;
  }

  final dropped = {for (final t in before) t.id};
  // The line that stands for several is locked once all of them were.
  final unlocked = {
    for (final t in before)
      if (!t.reconciled) t.accountId,
  };
  final openings = <TransactionRow>[
    for (final a in whole.accounts)
      for (final (amount, inflow) in [
        (counted[a.id] ?? 0, true),
        (silent[a.id] ?? 0, false),
      ])
        if (amount != 0)
          TransactionRow(
            id: newId(),
            accountId: a.id,
            date: start,
            payee: openingPayee,
            memo: '',
            amount: amount,
            inflow: inflow,
            cleared: true,
            pending: false,
            bankLabel: '',
            deleted: false,
            reconciled: !unlocked.contains(a.id),
          ),
  ];
  final assigned = {
    for (final a in whole.assignments)
      if (a.month!.compareTo(first.key) >= 0) a.id: a,
  };
  for (final MapEntry(key: category, value: amount) in carry.entries) {
    if (amount == 0) continue;
    final key = '$category|${first.key}';
    assigned[key] = AssignmentRow(
      id: key,
      categoryId: category,
      month: first.key,
      amount: (assigned[key]?.amount ?? 0) + amount,
    );
  }
  return BudgetData(
    groups: whole.groups,
    categories: whole.categories,
    assignments: assigned.values.toList(),
    accounts: whole.accounts,
    transactions: [
      ...openings,
      for (final t in whole.transactions)
        if (!dropped.contains(t.id))
          dropped.contains(t.transferId)
              ? t.copyWith(transferId: const Value(null))
              : t,
    ],
    scheduled: whole.scheduled,
  );
}
