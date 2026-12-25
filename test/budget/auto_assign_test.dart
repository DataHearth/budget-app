import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/data/database.dart';

const _december = Month(2026, 12);

CategoryRow _category(
  String id, {
  String? goalKind,
  int? goalAmount,
  String? goalMonth,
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
  hidden: false,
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
  String? transfer,
}) => TransactionRow(
  id: id ?? '$date$amount$category$account',
  accountId: account,
  date: date,
  payee: '',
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

BudgetData _data({
  required List<CategoryRow> categories,
  List<AssignmentRow> assignments = const [],
  List<TransactionRow> transactions = const [],
}) => BudgetData(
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
      id: 'visa',
      name: 'Visa',
      kind: 'credit',
      deleted: false,
      pinned: false,
    ),
  ],
  transactions: transactions,
  settings: const [],
);

CategoryBudget _line(BudgetMonth budget, String id) => lineOf(budget, id)!;

void main() {
  group('goals', () {
    test('a balance asks for all it lacks, whatever the month', () {
      final reserve = _category(
        'reserve',
        goalKind: 'balance',
        goalAmount: 300000,
      );
      final budget = computeBudget(
        _data(
          categories: [reserve],
          assignments: [_assign('reserve', '2026-11', 140000)],
        ),
        _december,
      );
      final line = _line(budget, 'reserve');
      expect(line.carry, 140000);
      expect(line.need, 160000);
      expect(line.status, CategoryStatus.under);

      final full = computeBudget(
        _data(
          categories: [reserve],
          assignments: [_assign('reserve', '2026-11', 320000)],
        ),
        _december,
      );
      expect(_line(full, 'reserve').need, 0);
    });

    test('a paused goal asks nothing that month, and again the next', () {
      final paused = _category(
        'gym',
        goalKind: 'monthly',
        goalAmount: 3000,
        goalSnoozed: '2026-12',
      );
      expect(goalNeed(paused, _december, 0), 0);
      expect(goalNeed(paused, _december.next, 0), 3000);
    });

    test('a repeating target moves on a year once its month is past', () {
      final insurance = _category(
        'insurance',
        goalKind: 'target',
        goalAmount: 60000,
        goalMonth: '2026-03',
        goalRepeat: true,
      );
      expect(goalDueMonth(insurance, _december), const Month(2027, 3));
      // December to March: four months to put 600 € aside.
      expect(goalNeed(insurance, _december, 0), 15000);

      final once = insurance.copyWith(goalRepeat: false);
      expect(goalDueMonth(once, _december), const Month(2026, 3));
      expect(goalNeed(once, _december, 0), 60000);
    });
  });

  group('card payments', () {
    final categories = [
      _category('food'),
      _category('visa-pay', accountId: 'visa'),
    ];

    test('what a card spends from a category moves to its payment', () {
      final budget = computeBudget(
        _data(
          categories: categories,
          assignments: [_assign('food', '2026-12', 20000)],
          transactions: [
            _txn('2026-12-03', -4500, category: 'food', account: 'visa'),
            _txn('2026-12-05', 1000, category: 'food', account: 'visa'),
            _txn('2026-12-06', -2000, category: 'food'),
          ],
        ),
        _december,
      );
      expect(_line(budget, 'food').activity, -5500);
      expect(_line(budget, 'food').available, 14500);
      final card = _line(budget, 'visa-pay');
      expect(card.isCard, isTrue);
      expect(card.status, CategoryStatus.card);
      expect(card.activity, 3500);
      expect(card.available, 3500);
    });

    test('paying the card from a budget account takes it out', () {
      final budget = computeBudget(
        _data(
          categories: categories,
          assignments: [_assign('food', '2026-12', 20000)],
          transactions: [
            _txn('2026-12-03', -4500, category: 'food', account: 'visa'),
            _txn('2026-12-10', -3000, id: 'out', transfer: 'in'),
            _txn(
              '2026-12-10',
              3000,
              id: 'in',
              transfer: 'out',
              account: 'visa',
            ),
          ],
        ),
        _december,
      );
      expect(_line(budget, 'visa-pay').available, 1500);
    });

    test('card spending without a category is not set aside', () {
      final budget = computeBudget(
        _data(
          categories: categories,
          transactions: [_txn('2026-12-03', -4500, account: 'visa')],
        ),
        _december,
      );
      expect(_line(budget, 'visa-pay').activity, 0);
    });
  });

  group('auto-assign', () {
    final categories = [
      _category('rent', goalKind: 'monthly', goalAmount: 80000),
      _category('food'),
      _category('visa-pay', accountId: 'visa'),
    ];
    final data = _data(
      categories: categories,
      assignments: [
        _assign('rent', '2026-10', 80000),
        _assign('food', '2026-10', 30000),
        _assign('rent', '2026-11', 80000),
        _assign('food', '2026-11', 40000),
        _assign('rent', '2026-12', 50000),
        _assign('food', '2026-12', 45000),
      ],
      transactions: [
        _txn('2026-10-01', 500000, inflow: true),
        _txn('2026-10-05', -25000, category: 'food'),
        _txn('2026-11-05', -35000, category: 'food'),
        _txn('2026-12-05', -10000, category: 'food', account: 'visa'),
      ],
    );
    final budget = computeBudget(data, _december);
    final past = pastBudgets(data, _december);
    Map<String, int> plan(AutoAssign option) => {
      for (final c in autoAssign(budget, past, option))
        c.line.category.id: c.target,
    };

    test('looks back no further than the first month of the budget', () {
      expect(
        [for (final b in past) b.month],
        [const Month(2026, 11), const Month(2026, 10)],
      );
      expect(averageAssigned(past, 'food'), 35000);
      expect(averageSpent(past, 'food'), 30000);
      expect(averageSpent(const [], 'food'), isNull);
    });

    test('each option sets only the categories it changes', () {
      expect(plan(AutoAssign.goals), {'rent': 80000});
      expect(plan(AutoAssign.lastMonth), {'rent': 80000, 'food': 40000});
      expect(plan(AutoAssign.spentLastMonth), {'rent': 0, 'food': 35000});
      expect(plan(AutoAssign.averageAssigned), {'rent': 80000, 'food': 35000});
      expect(plan(AutoAssign.averageSpent), {'rent': 0, 'food': 30000});
      expect(plan(AutoAssign.reset), {'rent': 0, 'food': 0});
      // What is left goes back, carry-over included: rent has 2 100 € from
      // three months of assignments and no spending.
      expect(_line(budget, 'food').available, 45000);
      expect(_line(budget, 'rent').available, 210000);
      expect(plan(AutoAssign.emptyAvailable), {
        'rent': 50000 - 210000,
        'food': 0,
      });
    });

    test('card payment categories are never touched', () {
      expect(_line(budget, 'visa-pay').available, 10000);
      for (final option in AutoAssign.values) {
        expect(plan(option).containsKey('visa-pay'), isFalse);
      }
    });

    test('without a past month, the options that need one change nothing', () {
      final first = computeBudget(data, const Month(2026, 10));
      final none = pastBudgets(data, const Month(2026, 10));
      expect(none, isEmpty);
      for (final option in [
        AutoAssign.lastMonth,
        AutoAssign.spentLastMonth,
        AutoAssign.averageAssigned,
        AutoAssign.averageSpent,
      ]) {
        expect(autoAssign(first, none, option), isEmpty);
      }
    });
  });
}
