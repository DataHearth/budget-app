import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/budget/settings.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/data/database.dart';

const _december = Month(2026, 12);

CategoryRow _category(
  String id, {
  String? goalKind,
  int? goalAmount,
  String? goalMonth,
  bool hidden = false,
  int? goalEvery,
  bool goalRefill = false,
  bool goalRepeat = false,
  String? goalSnoozed,
  String? accountId,
}) => CategoryRow(
  id: id,
  groupId: 'g',
  name: id,
  position: 0,
  hidden: hidden,
  deleted: false,
  goalKind: goalKind,
  goalAmount: goalAmount,
  goalMonth: goalMonth,
  goalEvery: goalEvery,
  goalRefill: goalRefill,
  goalRepeat: goalRepeat,
  goalSnoozed: goalSnoozed,
  accountId: accountId,
);

AssignmentRow _assign(String category, String month, int amount) =>
    AssignmentRow(
      id: '$category|$month',
      categoryId: category,
      month: month,
      amount: amount,
    );

TransactionRow _txn(
  String date,
  int amount, {
  String? category,
  bool inflow = false,
  String account = 'bank',
  String? id,
  String payee = '',
  String? transfer,
}) => TransactionRow(
  id: id ?? '$date$amount$category',
  accountId: account,
  date: date,
  payee: payee,
  memo: '',
  amount: amount,
  categoryId: category,
  pending: false,
  bankLabel: '',
  inflow: inflow,
  cleared: false,
  transferId: transfer,
  deleted: false,
  reconciled: false,
);

BudgetMonth _budget({
  required List<CategoryRow> categories,
  List<AssignmentRow> assignments = const [],
  List<TransactionRow> transactions = const [],
  Month month = _december,
  String? monthStart,
}) => computeBudget(
  BudgetData(
    groups: const [GroupRow(id: 'g', name: 'G', position: 0, deleted: false)],
    categories: categories,
    assignments: assignments,
    accounts: const [
      AccountRow(
        id: 'bank',
        name: 'Banque',
        kind: 'cash',
        deleted: false,
        pinned: false,
      ),
      AccountRow(
        id: 'pea',
        name: 'PEA',
        kind: 'tracking',
        deleted: false,
        pinned: false,
      ),
      AccountRow(
        id: 'cash',
        name: 'Espèces',
        kind: 'cash',
        deleted: false,
        pinned: false,
      ),
    ],
    transactions: transactions,
    settings: [
      if (monthStart != null)
        SettingRow(id: SettingKey.monthStart, value: monthStart),
    ],
  ),
  month,
);

void main() {
  test('budget months follow the day they start on', () {
    final transactions = [
      _txn('2026-11-24', 100000, inflow: true),
      _txn('2026-11-25', 200000, inflow: true),
      _txn('2026-12-20', -3000, category: 'food'),
      _txn('2026-12-24', -4000, category: 'food'),
      _txn('2026-12-25', -5000, category: 'food'),
    ];
    final calendar = _budget(
      categories: [_category('food')],
      transactions: transactions,
    );
    expect(calendar.startDay, 1);
    expect(calendar.income, 0);
    expect(calendar.categories.single.activity, -12000);

    // From the 25th, December runs from 25 November to 24 December.
    final payday = _budget(
      categories: [_category('food')],
      transactions: transactions,
      monthStart: 'payday:25',
    );
    expect(payday.startDay, 25);
    expect(payday.period, (
      first: DateTime(2026, 11, 25),
      last: DateTime(2026, 12, 24),
    ));
    expect(payday.income, 200000);
    expect(payday.categories.single.activity, -7000);
    expect(payday.toAssign, 300000);

    final january = _budget(
      categories: [_category('food')],
      transactions: transactions,
      month: const Month(2027, 1),
      monthStart: 'payday:25',
    );
    expect(january.categories.single.activity, -5000);
    expect(january.categories.single.carry, 0);
  });

  test('to assign is income minus what categories received', () {
    final budget = _budget(
      categories: [_category('rent'), _category('food')],
      assignments: [
        _assign('rent', '2026-12', 72000),
        _assign('food', '2026-12', 38000),
      ],
      transactions: [_txn('2026-12-01', 295000, inflow: true)],
    );
    expect(budget.toAssign, 185000);
    expect(budget.income, 295000);
  });

  test('what is left in a category carries to the next month', () {
    final budget = _budget(
      categories: [_category('food')],
      assignments: [
        _assign('food', '2026-11', 30000),
        _assign('food', '2026-12', 10000),
      ],
      transactions: [
        _txn('2026-11-03', 100000, inflow: true),
        _txn('2026-11-10', -18000, category: 'food'),
        _txn('2026-12-02', -5000, category: 'food'),
      ],
    );
    final food = budget.categories.single;
    expect((food.carry, food.assigned, food.activity), (12000, 10000, -5000));
    expect(food.available, 17000);
    expect(budget.toAssign, 60000);
  });

  test('past overspending comes out of to assign, not of the category', () {
    final budget = _budget(
      categories: [_category('eat')],
      assignments: [_assign('eat', '2026-11', 10000)],
      transactions: [
        _txn('2026-11-03', 100000, inflow: true),
        _txn('2026-11-20', -14000, category: 'eat'),
      ],
    );
    expect(budget.categories.single.carry, 0);
    expect(budget.toAssign, 100000 - 10000 - 4000);
  });

  test('overspending of the current month only marks the category', () {
    final budget = _budget(
      categories: [_category('eat')],
      assignments: [_assign('eat', '2026-12', 12000)],
      transactions: [
        _txn('2026-12-01', 50000, inflow: true),
        _txn('2026-12-05', -22760, category: 'eat'),
      ],
    );
    expect(budget.categories.single.status, CategoryStatus.over);
    expect(budget.categories.single.available, -10760);
    expect(budget.toAssign, 38000);
  });

  test('tracking accounts stay out of the budget', () {
    final budget = _budget(
      categories: [_category('food')],
      transactions: [
        _txn('2026-12-01', 500000, inflow: true, account: 'pea'),
        _txn('2026-12-02', -900, category: 'food', account: 'pea'),
      ],
    );
    expect(budget.toAssign, 0);
    expect(budget.categories.single.activity, 0);
  });

  test('a monthly goal is under until fully assigned', () {
    final under = _budget(
      categories: [_category('subs', goalKind: 'monthly', goalAmount: 3200)],
      assignments: [_assign('subs', '2026-12', 2000)],
    ).categories.single;
    expect(
      (under.status, under.missing, under.percent),
      (CategoryStatus.under, 1200, 63),
    );

    final funded = _budget(
      categories: [_category('subs', goalKind: 'monthly', goalAmount: 3200)],
      assignments: [_assign('subs', '2026-12', 3200)],
      transactions: [_txn('2026-12-02', -800, category: 'subs')],
    ).categories.single;
    expect((funded.status, funded.percent), (CategoryStatus.funded, 100));
  });

  test('a monthly goal that refills counts what is left', () {
    int need(int left, {bool refill = true}) => _budget(
      categories: [
        _category(
          'food',
          goalKind: 'monthly',
          goalAmount: 40000,
          goalRefill: refill,
        ),
      ],
      assignments: [_assign('food', '2026-11', left)],
    ).categories.single.need;
    expect(need(0), 40000);
    expect(need(12500), 27500);
    expect(need(45000), 0);
    expect(need(12500, refill: false), 40000);
  });

  group('a goal that comes back', () {
    CategoryBudget line({
      required String due,
      required Map<String, int> assigned,
      int? every,
      bool refill = false,
      int spent = 0,
    }) => _budget(
      categories: [
        _category(
          'bill',
          goalKind: 'yearly',
          goalAmount: 12000,
          goalMonth: due,
          goalEvery: every,
          goalRefill: refill,
        ),
      ],
      assignments: [
        for (final MapEntry(:key, :value) in assigned.entries)
          _assign('bill', key, value),
      ],
      transactions: [
        if (spent != 0) _txn('2026-11-10', -spent, category: 'bill'),
      ],
    ).categories.single;

    test('spreads what it still lacks over the months left', () {
      // 120,00 less 100,00, over December and January.
      expect(line(due: '2027-01', assigned: {'2026-10': 10000}).need, 1000);
      // All that is missing the month it falls due.
      expect(line(due: '2026-12', assigned: {'2026-10': 2000}).need, 10000);
      expect(line(due: '2027-11', assigned: {}).need, 1000);
    });

    test('leaves out what was assigned before its last due date', () {
      final next = line(
        due: '2026-11',
        assigned: {'2026-11': 12000, '2026-12': 1000},
      );
      expect((next.carry, next.need, next.missing), (12000, 1000, 0));
    });

    test('counts what was assigned even once spent, unless it refills', () {
      const assigned = {'2026-10': 10000};
      expect(line(due: '2027-01', assigned: assigned, spent: 4000).need, 1000);
      expect(
        line(
          due: '2027-01',
          assigned: assigned,
          spent: 4000,
          refill: true,
        ).need,
        3000,
      );
    });

    test('follows its own pace', () {
      const paid = {'2025-06': 6000, '2026-08': 3000};
      // Every two years: what 2025 gave still counts.
      expect(line(due: '2027-02', assigned: paid, every: 24).need, 1000);
      expect(line(due: '2027-02', assigned: paid).need, 3000);
      final quarter = _category(
        'bill',
        goalKind: 'yearly',
        goalAmount: 12000,
        goalMonth: '2026-08',
        goalEvery: 3,
      );
      expect(goalDueMonth(quarter, _december), const Month(2027, 2));
    });
  });

  test('a target spreads what is missing over the months left', () {
    final trip = _budget(
      categories: [
        _category(
          'trip',
          goalKind: 'target',
          goalAmount: 150000,
          goalMonth: '2027-07',
        ),
      ],
      assignments: [
        _assign('trip', '2026-11', 52000),
        _assign('trip', '2026-12', 12250),
      ],
    ).categories.single;
    expect(trip.need, 12250);
    expect((trip.status, trip.percent), (CategoryStatus.onTrack, 43));
  });

  test('status without a goal follows what is left', () {
    CategoryBudget line(int assigned, int spent) => _budget(
      categories: [_category('c')],
      assignments: [_assign('c', '2026-12', assigned)],
      transactions: [if (spent != 0) _txn('2026-12-02', spent, category: 'c')],
    ).categories.single;

    expect(line(0, 0).status, CategoryStatus.empty);
    expect(line(3000, -3000).status, CategoryStatus.spent);
    expect(line(6000, -2450).status, CategoryStatus.available);
    expect(line(0, 0).percent, 0);
    expect(line(6000, 0).percent, 100);
    expect(line(6000, -2450).percent, 100);
  });

  test('hidden categories are not listed but still count', () {
    final budget = _budget(
      categories: [_category('old', hidden: true)],
      assignments: [_assign('old', '2026-12', 5000)],
      transactions: [_txn('2026-12-01', 20000, inflow: true)],
    );
    expect(budget.categories, isEmpty);
    expect(budget.toAssign, 15000);
  });

  test('a deleted category gives back what it had not spent', () {
    final budget = _budget(
      categories: [_category('food').copyWith(deleted: true)],
      assignments: [_assign('food', '2026-11', 10000)],
      transactions: [
        _txn('2026-11-01', 50000, inflow: true),
        _txn('2026-11-10', -3000, category: 'food'),
      ],
    );
    expect(budget.toAssign, 47000);
    expect(budget.categories, isEmpty);
  });

  group('what later months assign', () {
    BudgetMonth budget(
      Month month, {
      int january = 0,
      int february = 0,
      int salary = 0,
    }) => _budget(
      month: month,
      categories: [_category('food')],
      assignments: [
        _assign('food', '2026-12', 40000),
        _assign('food', '2027-01', january),
        _assign('food', '2027-02', february),
        _assign('gone', '2027-01', 90000),
      ],
      transactions: [
        _txn('2026-12-01', 100000, inflow: true),
        if (salary > 0) _txn('2027-01-28', salary, inflow: true),
      ],
    );

    test('is no longer left to assign', () {
      final december = budget(_december, january: 25000);
      expect(december.toAssign, 35000);
      expect(december.unassigned, 60000);
      expect(december.toAssignAfter(10000), 25000);
      expect(december.toAssignAfter(50000), 0);
      expect(december.toAssignAfter(70000), -10000);
    });

    test('takes no more than there is, and shows where it is too much', () {
      expect(budget(_december, january: 80000).toAssign, 0);
      expect(budget(const Month(2027, 1), january: 80000).toAssign, -20000);
    });

    test('comes out of their own income first', () {
      expect(budget(_december, january: 25000, salary: 30000).toAssign, 60000);
      // What January leaves of its income goes to February.
      expect(
        budget(
          _december,
          january: 25000,
          february: 20000,
          salary: 30000,
        ).toAssign,
        45000,
      );
    });
  });

  test('a paused goal is not told as funded', () {
    CategoryBudget line(String snoozed, {int spent = 0}) => _budget(
      categories: [
        _category(
          'fund',
          goalKind: 'monthly',
          goalAmount: 50000,
          goalSnoozed: snoozed,
        ),
      ],
      assignments: [_assign('fund', '2026-12', 10000)],
      transactions: [
        if (spent != 0) _txn('2026-12-05', spent, category: 'fund'),
      ],
    ).categories.single;
    expect(line('2026-12').status, CategoryStatus.paused);
    expect(line('2026-11').status, CategoryStatus.under);
    expect(line('2026-12', spent: -10000).status, CategoryStatus.spent);
    expect(line('2026-12', spent: -12000).status, CategoryStatus.over);
  });

  test('spending without a category is taken out of what is left', () {
    final budget = _budget(
      categories: [_category('food')],
      transactions: [
        _txn('2026-11-01', 50000, inflow: true),
        _txn('2026-11-10', -3000),
        _txn('2026-12-05', -1200),
        _txn('2027-01-02', -900),
      ],
    );
    expect(budget.toAssign, 45800);
    expect(budget.uncategorized.map((t) => t.amount), [-1200, -3000]);
    expect(budget.uncategorizedTotal, -4200);
  });

  test('transfers and opening balances need no category', () {
    final budget = _budget(
      categories: [_category('food')],
      transactions: [
        _txn('2026-12-01', 50000, inflow: true),
        _txn('2026-12-02', -10000, id: 'out', transfer: 'in'),
        _txn('2026-12-02', 10000, id: 'in', transfer: 'out', account: 'cash'),
        _txn('2026-12-03', -70000, payee: openingPayee),
        _txn('2026-12-04', -2000, id: 'saved', transfer: 'kept'),
        _txn('2026-12-04', 2000, id: 'kept', transfer: 'saved', account: 'pea'),
      ],
    );
    expect(budget.uncategorized.map((t) => t.id), ['saved']);
    expect(budget.toAssign, 48000);
  });

  test('a bank line repeats the closest entry, and each entry only once', () {
    TransactionRow sent(String date, String id) => _txn(
      date,
      -480,
      id: id,
    ).copyWith(pending: true, bankLabel: 'CB BOULANGERIE');
    final rows = [
      _txn('2026-12-13', -480, id: 'entered'),
      _txn('2026-12-01', -480, id: 'old'),
      _txn('2026-12-13', -480, id: 'other', account: 'cash'),
      sent('2026-12-14', 'a'),
      sent('2026-12-15', 'b'),
    ];
    final (kept, duplicates) = splitDuplicates(rows);
    expect(
      [for (final d in duplicates) (d.bank.id, d.entered.id)],
      [('a', 'entered')],
    );
    expect(kept.map((t) => t.id), ['entered', 'old', 'other', 'b']);
  });

  test('the pairs do not depend on the order the rows were written in', () {
    TransactionRow sent(String date, String id) => _txn(
      date,
      -480,
      id: id,
    ).copyWith(pending: true, bankLabel: 'CB BOULANGERIE');
    // Two days away from the first line, both of them.
    final rows = [
      _txn('2026-12-08', -480, id: 'before'),
      _txn('2026-12-12', -480, id: 'after'),
      sent('2026-12-10', 'a'),
      sent('2026-12-16', 'b'),
    ];
    List<(String, String)> pairs(Iterable<TransactionRow> rows) => [
      for (final d in splitDuplicates([...rows]).$2) (d.bank.id, d.entered.id),
    ]..sort((x, y) => x.$1.compareTo(y.$1));
    expect(pairs(rows), pairs(rows.reversed));
  });

  test('bank lines of one day wait in an order their ids do not change', () {
    List<String> order(List<String> ids) {
      TransactionRow line(String id, String label, int amount) => _txn(
        '2026-12-15',
        amount,
        id: id,
      ).copyWith(pending: true, bankLabel: label);
      final lines = [
        line(ids[0], 'PRLV SEPA FREE MOBILE', -1299),
        line(ids[1], 'CB CARREFOUR CITY', -2360),
        line(ids[2], 'CB CARREFOUR CITY', -980),
        _txn('2026-12-16', -500, id: ids[3]).copyWith(pending: true),
      ];
      final data = BudgetData(
        groups: const [],
        categories: const [],
        assignments: const [],
        accounts: const [],
        transactions: lines,
      );
      return [for (final t in awaitingReview(data)) '${t.date} ${t.amount}'];
    }

    final first = order(['a', 'b', 'c', 'd']);
    expect(first, [
      '2026-12-16 -500',
      '2026-12-15 -2360',
      '2026-12-15 -980',
      '2026-12-15 -1299',
    ]);
    expect(order(['d', 'c', 'b', 'a']), first);
    expect(order(['b', 'd', 'a', 'c']), first);
  });

  test('what is missing is told by what makes up for it', () {
    Shortfall? shortfall(
      List<TransactionRow> transactions, {
      List<AssignmentRow> assignments = const [],
      bool hidden = false,
    }) => _budget(
      categories: [
        _category('food', hidden: hidden),
        _category('card', accountId: 'cash'),
      ],
      assignments: assignments,
      transactions: transactions,
    ).shortfall;

    final loose = _txn('2026-12-05', -1200);
    final waiting = loose.copyWith(id: 'bank', pending: true);
    expect(shortfall([_txn('2026-12-01', 1200, inflow: true), loose]), isNull);
    expect(shortfall([waiting]), Shortfall.toReview);
    expect(shortfall([loose]), Shortfall.uncategorized);
    expect(shortfall([loose, waiting]), Shortfall.toReview);

    // A category that still holds money can give it back, hidden or not.
    final assigned = [_assign('food', '2026-12', 5000)];
    for (final hidden in [false, true]) {
      expect(
        shortfall([waiting], assignments: assigned, hidden: hidden),
        Shortfall.overassigned,
      );
    }
    // Once it is spent there, there is nothing to take back.
    final spent = _txn('2026-12-06', -5000, category: 'food');
    expect(shortfall([spent], assignments: assigned), Shortfall.overspent);
    // What a card spent is owed to the bank, what was assigned to it is not.
    expect(
      shortfall([
        spent.copyWith(accountId: const Value('cash')),
      ], assignments: assigned),
      Shortfall.overspent,
    );
    expect(
      shortfall([], assignments: [_assign('card', '2026-12', 5000)]),
      Shortfall.overassigned,
    );
  });

  test('a bank line without a category waits in the review only', () {
    final budget = _budget(
      categories: [_category('food')],
      transactions: [
        _txn('2026-12-01', 50000, inflow: true),
        _txn('2026-12-05', -1200).copyWith(pending: true),
      ],
    );
    expect(budget.toAssign, 48800);
    expect(budget.uncategorized, isEmpty);
  });

  test('a day is ordered by what it holds, the id coming last', () {
    final rows = [
      _txn('2026-12-14', -500, id: 'a', payee: 'Zinc'),
      _txn('2026-12-15', -900, id: 'b', payee: 'Marché'),
      _txn('2026-12-15', -300, id: 'c', payee: 'Marché'),
      _txn('2026-12-15', -100, id: 'd', payee: 'Boulangerie'),
      _txn('2026-12-15', -300, id: 'e', payee: 'Marché'),
    ];
    expect(
      [
        for (final t in [...rows]..sort(newestFirst)) t.id,
      ],
      ['d', 'b', 'c', 'e', 'a'],
    );
    expect(
      [for (final t in rows.reversed.toList()..sort(newestFirst)) t.id],
      ['d', 'b', 'c', 'e', 'a'],
    );
  });
}
