import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/budget/payees.dart';
import 'package:pecule/budget/split.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/data/journal.dart';
import 'package:pecule/import/classify.dart';
import 'package:pecule/import/statement.dart';

void main() {
  late AppDatabase db;
  late BudgetRepository repo;
  late String bank;
  late String food;
  late String home;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = BudgetRepository(db, await Journal.open(db));
    bank = await repo.createAccount('Courant', kind: 'cash');
    final group = await repo.createGroup('Quotidien', position: 0);
    food = await repo.createCategory('Courses', groupId: group, position: 0);
    home = await repo.createCategory('Maison', groupId: group, position: 1);
  });

  tearDown(() => db.close());

  Future<List<TransactionRow>> held() => db.select(db.transactions).get();
  Future<List<PayeeRow>> payees() => db.select(db.payees).get();

  Future<TransactionRow> row(String id) async =>
      (await held()).singleWhere((t) => t.id == id);

  Future<AccountRow> account() async =>
      (await db.select(db.accounts).get()).single;

  Future<void> import(List<StatementLine> lines) async {
    await repo.importStatement(
      await account(),
      classifyLines(lines, bank, await held(), payees: await payees()),
      pending: true,
    );
  }

  StatementLine line(String label, {int amount = -2360, String? reference}) =>
      StatementLine(
        date: '2026-12-14',
        amount: amount,
        label: label,
        reference: reference,
      );

  test('the bank keeps its reference, through a merge too', () async {
    await import([
      line('CB CARREFOUR CITY 14/12', reference: 'FIT-1'),
      line('CB SANS REFERENCE', amount: -100),
    ]);
    final rows = await held();
    expect(
      {for (final t in rows) t.bankLabel: t.bankReference},
      {'CB CARREFOUR CITY 14/12': 'FIT-1', 'CB SANS REFERENCE': null},
    );

    final typed = await repo.saveTransaction(
      TransactionInput(
        accountId: bank,
        date: '2026-12-15',
        amount: -480,
        payee: 'Boulangerie',
      ),
    );
    await import([line('CB BOULANGERIE', amount: -480, reference: 'FIT-2')]);
    final entered = await row(typed);
    expect(
      (entered.bankLabel, entered.bankReference),
      ('CB BOULANGERIE', 'FIT-2'),
    );

    await repo.saveTransaction(
      TransactionInput(
        accountId: bank,
        date: '2026-12-01',
        amount: -999,
        payee: 'Marché',
      ),
    );
    final twin = (await held()).singleWhere((t) => t.payee == 'Marché');
    await repo.importStatement(await account(), [
      ImportRow(
        line('CB MARCHE', amount: -999, reference: 'FIT-3'),
        LineStatus.fresh,
      ),
    ], pending: true);
    final bankLine = (await held()).singleWhere(
      (t) => t.bankLabel == 'CB MARCHE',
    );
    await repo.mergeDuplicate(bankLine, twin);
    expect((await row(twin.id)).bankReference, 'FIT-3');
  });

  test('approving with the rule files the payee\'s future lines', () async {
    await import([line('CB CARREFOUR CITY TOULOUSE 14/12')]);
    final waiting = (await held()).single;
    expect(waiting.payee, 'Carrefour City Toulouse');
    await repo.categorize(
      waiting,
      category: (await db.select(db.categories).get()).firstWhere(
        (c) => c.id == food,
      ),
    );
    await repo.approveWithRule(await row(waiting.id));

    final approved = await row(waiting.id);
    expect((approved.pending, approved.categoryId), (false, food));
    final payee = (await payees()).single;
    expect(
      (payee.name, payee.categoryId, payee.labelContains),
      ('Carrefour City Toulouse', food, 'CARREFOUR CITY TOULOUSE'),
    );

    await import([line('CB CARREFOUR CITY TOULOUSE 18/12', amount: -1200)]);
    final next = (await held()).singleWhere((t) => t.amount == -1200);
    expect(
      (next.payee, next.categoryId, next.pending),
      ('Carrefour City Toulouse', food, true),
    );

    await repo.undo();
    await repo.undo();
    expect((await row(waiting.id)).pending, isTrue);
    expect((await payees()).where((p) => !p.deleted), isEmpty);
  });

  test('a payee\'s rule keeps its text when approved again', () async {
    await import([line('PRLV SEPA FREE MOBILE')]);
    final payee = PayeeEntry('Free Mobile');
    await repo.setPayeeRule(payee, categoryId: home, labelContains: 'FREE');
    final waiting = (await held()).single;
    final renamed = waiting.copyWith(
      payee: 'Free Mobile',
      categoryId: Value(food),
    );
    await repo.approveWithRule(renamed);
    final rule = (await payees()).single;
    expect((rule.labelContains, rule.categoryId), ('FREE', food));
  });

  test('a line without a category is approved without a rule', () async {
    await import([line('CB INCONNU')]);
    await repo.approveWithRule((await held()).single);
    expect((await held()).single.pending, isFalse);
    expect(await payees(), isEmpty);
  });

  test('a line is split, merged by category, and unsplit', () async {
    final id = await repo.saveTransaction(
      TransactionInput(
        accountId: bank,
        date: '2026-12-14',
        amount: -6400,
        payee: 'Carrefour',
        categoryId: food,
      ),
    );
    await repo.splitTransaction(await row(id), [
      (categoryId: food, amount: -4000),
      (categoryId: home, amount: -1400),
      (categoryId: home, amount: -1000),
    ]);
    final split = await row(id);
    expect(split.categoryId, isNull);
    expect(split.splitShares, [
      (categoryId: food, amount: -4000),
      (categoryId: home, amount: -2400),
    ]);

    expect(
      () async => repo.splitTransaction(await row(id), [
        (categoryId: food, amount: -100),
        (categoryId: home, amount: -100),
      ]),
      throwsArgumentError,
    );

    await repo.splitTransaction(await row(id), [
      (categoryId: home, amount: -6000),
      (categoryId: home, amount: -400),
    ]);
    final one = await row(id);
    expect(one.categoryId, home);
    expect(one.isSplit, isFalse);
  });
}
