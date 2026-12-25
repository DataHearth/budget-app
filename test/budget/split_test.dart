import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/budget/split.dart';
import 'package:pecule/budget/stats.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/ui/settings/settings_screen.dart';

const _december = Month(2026, 12);

CategoryRow _category(String id, {String? accountId}) => CategoryRow(
  id: id,
  groupId: 'g',
  name: id,
  position: 0,
  hidden: false,
  deleted: false,
  goalRefill: false,
  goalRepeat: false,
  accountId: accountId,
);

AccountRow _account(String id, String kind) =>
    AccountRow(id: id, name: id, kind: kind, deleted: false, pinned: false);

TransactionRow _txn(
  String id,
  int amount, {
  String? category,
  List<SplitShare> split = const [],
  String account = 'bank',
}) => TransactionRow(
  id: id,
  accountId: account,
  date: '2026-12-10',
  payee: id,
  memo: '',
  amount: amount,
  categoryId: category,
  pending: false,
  bankLabel: '',
  inflow: false,
  cleared: false,
  deleted: false,
  reconciled: false,
  split: encodeSplit(split),
);

BudgetData _data(List<TransactionRow> transactions) => BudgetData(
  groups: const [GroupRow(id: 'g', name: 'G', position: 0, deleted: false)],
  categories: [
    _category('food'),
    _category('home'),
    _category('visa', accountId: 'card'),
  ],
  assignments: const [],
  accounts: [_account('bank', 'cash'), _account('card', 'credit')],
  transactions: transactions,
);

int _activity(BudgetData data, String category) => computeBudget(
  data,
  _december,
).categories.firstWhere((l) => l.category.id == category).activity;

void main() {
  const shares = [
    (categoryId: 'food', amount: -5210),
    (categoryId: 'home', amount: -1040),
  ];

  test('shares survive the column they are stored in', () {
    final stored = encodeSplit(shares);
    expect(decodeSplit(stored), shares);
    expect(encodeSplit(shares.take(1).toList()), isNull);
    expect(encodeSplit(const []), isNull);
    expect(decodeSplit(null), isEmpty);
    expect(decodeSplit('pas du json'), isEmpty);
    expect(decodeSplit('[{"category":"food","amount":-5}]'), isEmpty);
  });

  test('each share counts in its own category, and is not loose', () {
    final data = _data([_txn('carrefour', -6250, split: shares)]);
    expect(_activity(data, 'food'), -5210);
    expect(_activity(data, 'home'), -1040);
    expect(uncategorized(data), isEmpty);
  });

  test('a split spent on a card is owed to the card', () {
    final data = _data([
      _txn('carrefour', -6250, split: shares, account: 'card'),
    ]);
    expect(_activity(data, 'food'), -5210);
    expect(_activity(data, 'visa'), 6250);
  });

  test('a category sees its part of a split transaction', () {
    final t = _txn('carrefour', -6250, split: shares);
    expect(t.isSplit, isTrue);
    expect(t.shares, shares);
    expect(t.partFor('home')!.amount, -1040);
    expect(t.partFor('visa'), isNull);

    final plain = _txn('lidl', -900, category: 'food');
    expect(plain.isSplit, isFalse);
    expect(plain.shares, [(categoryId: 'food', amount: -900)]);
    expect(plain.partFor('food'), plain);
    expect(plain.partFor('home'), isNull);
  });

  test('statistics spend each share in its category', () {
    final lines = spendingLines(
      _data([_txn('carrefour', -6250, split: shares)]),
    );
    expect(
      [for (final l in lines) (l.categoryId, l.amount)],
      [('food', 5210), ('home', 1040)],
    );
  });

  test('the CSV export says how a split transaction is shared', () {
    final table = transactionsTable(
      _data([_txn('carrefour', -6250, split: shares)]),
    );
    expect(table.rows.single[3], 'food -52,10 + home -10,40');
  });
}
