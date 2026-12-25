import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/budget/schedule.dart';
import 'package:pecule/budget/stats.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/data/database.dart';

const _december = Month(2026, 12);
final _today = DateTime(2026, 12, 20);

CategoryRow _category(
  String id,
  String group, {
  int position = 0,
  String? goalKind,
  int? goalAmount,
  String? goalMonth,
}) => CategoryRow(
  id: id,
  groupId: group,
  name: id,
  position: position,
  hidden: false,
  deleted: false,
  goalKind: goalKind,
  goalAmount: goalAmount,
  goalMonth: goalMonth,
  goalRefill: false,
  goalRepeat: false,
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
  bool deleted = false,
}) => TransactionRow(
  id: id ?? '$account$date$amount$category$payee',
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
  deleted: deleted,
  reconciled: false,
);

ScheduledRow _planned(
  String id,
  String date,
  int amount, {
  String? every,
  String? category,
  String payee = '',
  bool inflow = false,
  String? transferTo,
  String account = 'bank',
}) => ScheduledRow(
  id: id,
  accountId: account,
  date: date,
  payee: payee,
  memo: '',
  amount: amount,
  categoryId: category,
  inflow: inflow,
  transferAccountId: transferTo,
  every: every,
  day: int.parse(date.substring(8)),
  deleted: false,
);

final _data = BudgetData(
  groups: const [
    GroupRow(id: 'fixed', name: 'Charges fixes', position: 0, deleted: false),
    GroupRow(id: 'daily', name: 'Quotidien', position: 1, deleted: false),
    GroupRow(id: 'save', name: 'Épargne', position: 2, deleted: false),
  ],
  categories: [
    _category('rent', 'fixed', goalKind: 'monthly', goalAmount: 72000),
    _category('food', 'daily'),
    _category('eat', 'daily', position: 1),
    _category('fun', 'daily', position: 2),
    _category(
      'gifts',
      'daily',
      position: 3,
      goalKind: 'target',
      goalAmount: 15000,
      goalMonth: '2026-12',
    ),
    _category(
      'trip',
      'save',
      goalKind: 'target',
      goalAmount: 150000,
      goalMonth: '2027-07',
    ),
    _category(
      'emerg',
      'save',
      position: 1,
      goalKind: 'balance',
      goalAmount: 600000,
    ),
  ],
  assignments: [
    _assign('rent', '2026-10', 72000),
    _assign('rent', '2026-11', 72000),
    _assign('rent', '2026-12', 72000),
    _assign('food', '2026-10', 30000),
    _assign('food', '2026-11', 40000),
    _assign('food', '2026-12', 40000),
    _assign('eat', '2026-11', 10000),
    _assign('eat', '2026-12', 10000),
    _assign('gifts', '2026-12', 5000),
    _assign('trip', '2026-10', 10000),
    _assign('trip', '2026-11', 20000),
    _assign('trip', '2026-12', 12000),
    _assign('emerg', '2026-12', 30000),
  ],
  accounts: const [
    AccountRow(
      id: 'bank',
      name: 'Banque',
      kind: 'cash',
      deleted: false,
      pinned: false,
    ),
    AccountRow(
      id: 'card',
      name: 'Carte',
      kind: 'credit',
      deleted: false,
      pinned: false,
    ),
    AccountRow(
      id: 'savings',
      name: 'Livret',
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
      id: 'loan',
      name: 'Prêt',
      kind: 'tracking',
      deleted: false,
      pinned: false,
    ),
  ],
  transactions: [
    _txn('2026-10-01', 100000, inflow: true, payee: openingPayee),
    _txn('2026-10-01', 500000, account: 'pea', payee: openingPayee),
    _txn('2026-10-01', -300000, account: 'loan', payee: openingPayee),
    _txn('2026-10-01', 295000, inflow: true, payee: 'ACME'),
    _txn('2026-10-05', -72000, category: 'rent', payee: 'Propriétaire'),
    _txn('2026-10-10', -30000, category: 'food', payee: 'Lidl'),
    _txn('2026-11-01', 300000, inflow: true, payee: 'ACME'),
    _txn('2026-11-05', -72000, category: 'rent', payee: 'Propriétaire'),
    _txn('2026-11-12', -40000, category: 'food', payee: 'Lidl'),
    _txn(
      '2026-11-20',
      -10000,
      category: 'eat',
      payee: 'Bistrot',
      account: 'card',
    ),
    _txn('2026-12-01', 295000, inflow: true, payee: 'ACME'),
    _txn('2026-12-01', 10000, account: 'loan', payee: 'Mensualité'),
    // Entered from the scheduled rent, under another name.
    _txn(
      '2026-12-05',
      -72000,
      category: 'rent',
      payee: 'Loyer décembre',
      id: 'sRent|2026-12-05',
    ),
    _txn('2026-12-07', -12000, category: 'food', payee: 'Lidl'),
    _txn('2026-12-07', 2000, category: 'food', payee: 'Lidl'),
    _txn(
      '2026-12-10',
      -9000,
      category: 'eat',
      payee: 'Bistrot',
      account: 'card',
    ),
    _txn(
      '2026-12-12',
      -3000,
      category: 'fun',
      payee: 'Cinéma',
      account: 'card',
    ),
    _txn('2026-12-14', -6400, payee: 'SNCF', account: 'card'),
    _txn('2026-12-18', -20000, id: 'tr1', transfer: 'tr2', payee: 'Virement'),
    _txn(
      '2026-12-18',
      20000,
      id: 'tr2',
      transfer: 'tr1',
      account: 'savings',
      payee: 'Virement',
    ),
    _txn('2026-12-25', -5000, category: 'food', payee: 'Lidl'),
    _txn('2026-12-09', -99999, category: 'food', deleted: true),
  ],
  scheduled: [
    _planned('sGym', '2026-12-22', -1000, every: 'week', payee: 'Salle'),
    _planned(
      'sSalary',
      '2026-12-28',
      295000,
      every: 'month',
      inflow: true,
      payee: 'ACME',
    ),
    _planned('sOnce', '2027-01-02', -5000, payee: 'Garage'),
    _planned(
      'sRent',
      '2027-01-05',
      -72000,
      every: 'month',
      category: 'rent',
      payee: 'Propriétaire',
    ),
    _planned(
      'sSave',
      '2027-01-06',
      -20000,
      every: 'month',
      transferTo: 'savings',
      payee: 'Virement',
    ),
    _planned('sIns', '2027-04-14', -48000, every: 'year', payee: 'Assurance'),
  ],
);

final _lines = spendingLines(_data);

int _spentIn(Month month) =>
    spentBetween(_lines, firstDay(month), lastDay(month));
final _budget = computeBudget(_data, _december);

void main() {
  test('spending leaves out income, transfers, openings and tracking', () {
    expect(_spentIn(const Month(2026, 10)), 102000);
    expect(_spentIn(const Month(2026, 11)), 122000);
    // The 25th is counted in the month, the deleted line is not.
    expect(_spentIn(_december), 72000 + 10000 + 9000 + 3000 + 6400 + 5000);
    expect(_lines.where((l) => l.categoryId == null).single.payee, 'SNCF');
  });

  test('recurring charges are fixed, by their id or by their payee', () {
    final fixed = _lines.where((l) => l.fixed).map((l) => l.payee).toList();
    expect(fixed, ['Propriétaire', 'Propriétaire', 'Loyer décembre']);
    final odd = spendingLines(
      BudgetData(
        groups: _data.groups,
        categories: _data.categories,
        assignments: const [],
        accounts: _data.accounts,
        transactions: [
          _txn('2026-12-05', -72000, category: 'rent', payee: ' PROPRIÉTAIRE'),
          _txn('2026-12-05', -1000, category: 'food', payee: 'Propriétaire'),
        ],
        scheduled: _data.scheduled,
      ),
    );
    expect([for (final l in odd) l.fixed], [true, false]);
  });

  test('spending per day, per payment and added up', () {
    final days = spentByDay(_lines, _december);
    expect(days.length, 32);
    expect(
      {
        for (final (d, v) in days.indexed)
          if (v != 0) d: v,
      },
      {5: 72000, 7: 10000, 10: 9000, 12: 3000, 14: 6400, 25: 5000},
    );
    expect(spentByDay(_lines, _december, variableOnly: true)[5], 0);
    final payments = paymentsByDay(_lines, _december);
    expect(payments[7], 1);
    expect(payments.fold(0, (a, b) => a + b), 6);
    expect(cumulative([0, 5, 0, 7])[3], 12);
  });

  test('the month so far and its day-to-day pace', () {
    final now = monthPace(_lines, _december, _today);
    expect(now.day, 20);
    expect(now.days, 31);
    expect(now.spent, 100400);
    expect(now.fixed, 72000);
    expect(now.pace, 1420);
    expect(now.running[20], 100400);
    expect(expectedBy(now, 1420, 31), 100400 + 1420 * 11);
    expect(expectedBy(now, 1420, 31, 0.8), 100400 + 12496);
    final november = monthPace(_lines, const Month(2026, 11), _today);
    expect(november.day, 30);
    expect(november.spent, 122000);
    expect(november.pace, 1667);
  });

  test('income leaves out opening balances', () {
    expect(incomeIn(_data, _december), 295000);
    expect(incomeIn(_data, const Month(2026, 11)), 300000);
    expect(incomeIn(_data, const Month(2026, 10)), 295000);
    expect(savedShare(295000, 100400), closeTo(65.97, 0.01));
    expect(savedShare(0, 100), 0);
  });

  test('balances, worth and loans on a day', () {
    final balances = balancesOn(_data, _today);
    expect(balances, {
      'bank': 674000,
      'card': -28400,
      'savings': 20000,
      'pea': 500000,
      'loan': -290000,
    });
    final worth = worthOn(_data, _today);
    expect(worth.assets, 1194000);
    expect(worth.debts, 318400);
    expect(worth.net, 875600);
    expect(loansOn(_data, _today), 290000);
    expect(worthOn(_data, DateTime(2026, 9, 30)).net, 0);
  });

  test('history starts with the first month that has a transaction', () {
    expect(monthsWithData(_data, monthsUpTo(_december, 6)), const [
      Month(2026, 10),
      Month(2026, 11),
      Month(2026, 12),
    ]);
    expect(monthsUpTo(const Month(2027, 1), 3), const [
      Month(2026, 11),
      Month(2026, 12),
      Month(2027, 1),
    ]);
  });

  test('the buffer is cash over the daily spending of three months', () {
    expect(bufferDays(_data, _lines, _december, _today), 157);
    expect(bufferDays(_data, _lines, const Month(2026, 11), _today), 119);
    expect(bufferDays(_data, _lines, const Month(2026, 9), _today), isNull);
    expect(bufferDays(_data, const [], _december, _today), isNull);
  });

  test('day-to-day spending per weekday, Monday first', () {
    expect(weekdayAverages(_lines, _today), [2343, 0, 0, 7000, 1429, 429, 0]);
    expect(weekdayAverages(const [], _today), List.filled(7, 0));
  });

  test('payees by what went to them', () {
    expect(topPayees(_lines, DateTime(2026, 12), _today, count: 3), [
      (payee: 'Loyer décembre', total: 72000, count: 1),
      (payee: 'Lidl', total: 12000, count: 1),
      (payee: 'Bistrot', total: 9000, count: 1),
    ]);
    expect(topPayees(_lines, DateTime(2026, 10), _today, count: 5), [
      (payee: 'Propriétaire', total: 144000, count: 2),
      (payee: 'Lidl', total: 82000, count: 3),
      (payee: 'Loyer décembre', total: 72000, count: 1),
      (payee: 'Bistrot', total: 19000, count: 2),
      (payee: 'SNCF', total: 6400, count: 1),
    ]);
  });

  test('recurring charges cost per month, income and transfers aside', () {
    final charges = recurringCharges(_data);
    expect(
      [for (final c in charges) (c.row.id, c.perMonth)],
      [('sGym', 4333), ('sRent', 72000), ('sIns', 4000)],
    );
  });

  test('savings goals and when they are reached', () {
    expect(savesAhead(_data.categories[4], _december), isFalse);
    expect(savesAhead(_data.categories[5], _december), isTrue);
    expect(savesAhead(_data.categories[6], _december), isTrue);
    expect(savesAhead(_data.categories[0], _december), isFalse);

    final goals = goalForecasts(_data, _budget, extra: 5000);
    expect([for (final g in goals) g.line.category.id], ['trip', 'emerg']);
    final trip = goals.first;
    expect(trip.have, 42000);
    expect(trip.left, 108000);
    expect(trip.rate, 14000);
    expect(trip.months, 8);
    expect(trip.monthsWithExtra, 6);
    expect(trip.dueIn, 7);
    expect(trip.late, isTrue);
    expect(trip.share, 28);
    final emergency = goals.last;
    expect(emergency.rate, 30000);
    expect(emergency.months, 19);
    expect(emergency.monthsWithExtra, 17);
    expect(emergency.dueIn, isNull);
    expect(emergency.late, isFalse);
  });

  test('what the spending categories were given', () {
    expect(assignedToSpend(_budget), 127000);
  });

  test('categories over, or running out before the month ends', () {
    final list = risks(_budget, _lines, _today);
    expect(
      [for (final r in list) (r.line.category.id, r.day, r.perDay)],
      [('fun', 0, 150), ('eat', 23, 450)],
    );
    // At twice the pace, the groceries run out on the 46th: still not this
    // month. At ten times, on the 26th.
    expect(risks(_budget, _lines, _today, factor: 2).length, 2);
    final fast = risks(_budget, _lines, _today, factor: 10);
    expect(
      [for (final r in fast) (r.line.category.id, r.day)],
      [('fun', 0), ('eat', 21), ('food', 26)],
    );
  });

  test('the cash forecast of the main account', () {
    expect(mainAccount(_data, _today), 'bank');
    final cash = cashForecast(_data, 'bank', _today, pace: 1000, days: 20);
    expect(cash.balance.length, 21);
    expect(cash.balance[0], 674000);
    expect(cash.balance[5], 663000);
    expect(cash.balance[8], 955000);
    expect(cash.balance[20], 844000);
    expect(cash.events[16], [
      (payee: 'Salle', amount: -1000),
      (payee: 'Propriétaire', amount: -72000),
    ]);
    final savings = cashForecast(_data, 'savings', _today, pace: 0, days: 20);
    expect(savings.events[17], [(payee: 'Virement', amount: 20000)]);
    expect(savings.balance[20], 40000);
  });

  test('what strays from the usual level at this point of the month', () {
    final list = shifts(_lines, _december, _today)!;
    expect(list, [
      (categoryId: 'food', now: 10000, usual: 22581),
      (categoryId: null, now: 6400, usual: 0),
      (categoryId: 'eat', now: 9000, usual: 3226),
      (categoryId: 'fun', now: 3000, usual: 0),
    ]);
    expect(shifts(_lines, const Month(2026, 10), _today), isNull);
    expect(shifts(const [], _december, _today), isNull);
  });

  test('spending per category over several months', () {
    expect(spentByCategory(_lines, const [Month(2026, 11), _december]), {
      'rent': 144000,
      'food': 55000,
      'eat': 19000,
      'fun': 3000,
      null: 6400,
    });
  });

  test('the largest shares, the rest folded together', () {
    final shares = [
      for (final (id, amount) in const [
        ('a', 100),
        ('b', 300),
        ('c', 0),
        ('d', 200),
        ('e', 50),
        ('f', 50),
        ('g', 10),
      ])
        (id: id, name: id, amount: amount),
    ];
    expect(topShares(shares, 3, 'Autres'), [
      (id: 'b', name: 'b', amount: 300),
      (id: 'd', name: 'd', amount: 200),
      (id: 'a', name: 'a', amount: 100),
      (id: '', name: 'Autres', amount: 110),
    ]);
    expect(topShares(shares.take(2).toList(), 3, 'Autres').length, 2);
  });

  test('round grid steps', () {
    expect(niceTicks(330000), [0, 100000, 200000, 300000]);
    expect(niceTicks(0), [0]);
    expect(niceTicks(3999), [0, 1000, 2000, 3000]);
    expect(perMonth(1200, Repeat.quarter), 400);
    expect(perMonth(1000, Repeat.twoWeeks), 2167);
  });

  test('trends and what they lead to', () {
    expect(
      monthlyTrend(const [
        1438000,
        1462000,
        1489000,
        1521000,
        1556000,
        1579057,
      ]),
      28200,
    );
    expect(monthlyTrend(const [5]), 0);
    expect(bufferAhead(43, 2.4, 6, gain: 28200, recentGain: 28200), 57);
    expect(bufferAhead(43, 2.4, 6, gain: 14100, recentGain: 28200), 50);
    expect(bufferAhead(10, -3, 6, gain: 0, recentGain: 0), 0);
    expect(worthAhead(1579057, 28200, 12), 1917457);
    expect(worthAhead(1579057, 28200, 12, 0.7), 1579057 + 236880);
  });
}
