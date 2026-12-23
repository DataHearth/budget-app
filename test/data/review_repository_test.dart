import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/budget/payees.dart';
import 'package:pecule/budget/split.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/data/journal.dart';
import 'package:pecule/import/classify.dart';
import 'package:pecule/import/rules.dart';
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
  Future<List<PayeeRuleRow>> rules() async => [
    for (final r in await db.select(db.payeeRules).get())
      if (!r.deleted) r,
  ];

  Future<TransactionRow> row(String id) async =>
      (await held()).singleWhere((t) => t.id == id);

  Future<AccountRow> account() async =>
      (await db.select(db.accounts).get()).single;

  Future<void> import(List<StatementLine> lines) async {
    await repo.importStatement(
      await account(),
      classifyLines(
        lines,
        bank,
        await held(),
        payees: await payees(),
        rules: await rules(),
      ),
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
    expect(waiting.payee, 'CB CARREFOUR CITY TOULOUSE 14/12');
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
      (payee.name, payee.categoryId, (await rules()).single.pattern),
      ('CB CARREFOUR CITY TOULOUSE 14/12', food, 'CARREFOUR CITY TOULOUSE'),
    );

    // The payee was never renamed: the next line keeps its own label.
    await import([line('CB CARREFOUR CITY TOULOUSE 18/12', amount: -1200)]);
    final next = (await held()).singleWhere((t) => t.amount == -1200);
    expect(
      (next.payee, next.categoryId, next.pending),
      ('CB CARREFOUR CITY TOULOUSE 18/12', food, true),
    );

    // Renamed, it names the lines its rule caught and the next ones.
    await repo.renamePayee(
      PayeeEntry(payee.name, row: payee),
      'Carrefour City',
    );
    expect((await row(next.id)).payee, 'Carrefour City');
    await import([line('CB CARREFOUR CITY TOULOUSE 20/12', amount: -800)]);
    final renamed = (await held()).singleWhere((t) => t.amount == -800);
    expect((renamed.payee, renamed.categoryId), ('Carrefour City', food));
    await repo.undo();
    await repo.undo();

    await repo.undo();
    await repo.undo();
    expect((await row(waiting.id)).pending, isTrue);
    expect((await payees()).where((p) => !p.deleted), isEmpty);
    expect(await rules(), isEmpty);
  });

  test('a payee\'s rule keeps its text when approved again', () async {
    await import([line('PRLV SEPA FREE MOBILE')]);
    await repo.setPayeeCategory(const PayeeEntry('Free Mobile'), home);
    final row = (await payees()).single;
    await repo.savePayeeRule(PayeeEntry('Free Mobile', row: row), (
      kind: RuleKind.contains,
      pattern: 'FREE',
      accountId: null,
      amountMin: null,
      amountMax: null,
    ));
    final waiting = (await held()).single;
    final renamed = waiting.copyWith(
      payee: 'Free Mobile',
      categoryId: Value(food),
    );
    await repo.approveWithRule(renamed);
    expect((await payees()).single.categoryId, food);
    expect([for (final r in await rules()) r.pattern], ['FREE']);
  });

  Future<CategoryRow> category(String id) async =>
      (await db.select(db.categories).get()).singleWhere((c) => c.id == id);

  Future<TransactionRow> waiting(String label) async =>
      (await held()).singleWhere((t) => t.bankLabel == label);

  Future<List<PayeeRow>> live() async => [
    for (final p in await payees())
      if (!p.deleted) p,
  ];

  test('a later line of a payee with a rule moves its category', () async {
    await import([line('CB CARREFOUR CITY 14/12')]);
    await repo.categorize(
      await waiting('CB CARREFOUR CITY 14/12'),
      category: await category(food),
    );
    await repo.approveWithRule(await waiting('CB CARREFOUR CITY 14/12'));
    await import([line('CB CARREFOUR CITY 18/12', amount: -500)]);
    await repo.categorize(
      await waiting('CB CARREFOUR CITY 18/12'),
      category: await category(home),
    );
    await repo.approveWithRule(await waiting('CB CARREFOUR CITY 18/12'));

    // One rule, which files under the new category.
    expect(
      [for (final p in await live()) (p.name, p.categoryId)],
      [('CB CARREFOUR CITY 14/12', home)],
    );
    await import([line('CB CARREFOUR CITY 20/12', amount: -900)]);
    final next = await waiting('CB CARREFOUR CITY 20/12');
    expect((next.payee, next.categoryId), ('CB CARREFOUR CITY 20/12', home));
  });

  test('a rule of a payee the bank named leaves the waiting lines their '
      'labels', () async {
    await import([
      line('CB CARREFOUR CITY 14/12'),
      line('CB CARREFOUR CITY 18/12', amount: -500),
    ]);
    await repo.categorize(
      await waiting('CB CARREFOUR CITY 14/12'),
      category: await category(food),
    );
    await repo.approveWithRule(await waiting('CB CARREFOUR CITY 14/12'));
    final other = await waiting('CB CARREFOUR CITY 18/12');
    expect((other.payee, other.categoryId), ('CB CARREFOUR CITY 18/12', food));
    expect((await live()).single.fromLabel, isTrue);
  });

  test('renaming one line leaves its payee named by the bank', () async {
    await import([line('CB CARREFOUR CITY 14/12')]);
    await repo.categorize(
      await waiting('CB CARREFOUR CITY 14/12'),
      category: await category(food),
    );
    final first = await waiting('CB CARREFOUR CITY 14/12');
    await repo.approveWithRule(first);
    await repo.saveTransaction(
      TransactionInput(
        accountId: bank,
        date: first.date!,
        amount: first.amount,
        payee: 'Carrefour',
        categoryId: food,
        bankLabel: first.bankLabel,
      ),
      existing: await row(first.id),
    );
    await import([line('CB CARREFOUR CITY 20/12', amount: -900)]);
    expect(
      (await waiting('CB CARREFOUR CITY 20/12')).payee,
      'CB CARREFOUR CITY 20/12',
    );
  });

  test('a payee the bank named takes its new name, now and on the next '
      'lines', () async {
    await import([
      line('VIR SEPA CEC', amount: 5000),
      line('VIR SEPA CEC', amount: 7000),
      line('CB BOULANGERIE 14/12', amount: -480),
      line('CB BOULANGERIE 18/12', amount: -520),
    ]);
    await repo.renamePayee(const PayeeEntry('VIR SEPA CEC'), 'Cécile Langlois');
    await repo.renamePayee(
      const PayeeEntry('CB BOULANGERIE 14/12'),
      'Boulangerie',
    );
    expect(
      {for (final t in await held()) t.payee},
      {'Cécile Langlois', 'Boulangerie'},
    );
    expect(
      {
        for (final p in await live())
          (
            p.name,
            (await rules()).singleWhere((r) => r.payeeId == p.id).pattern,
            p.fromLabel,
            p.categoryId,
          ),
      },
      {
        ('Cécile Langlois', ruleTextOf('VIR SEPA CEC'), false, null),
        ('Boulangerie', ruleTextOf('CB BOULANGERIE 14/12'), false, null),
      },
    );

    await import([
      line('VIR SEPA CEC', amount: 6000),
      line('CB BOULANGERIE 21/12', amount: -300),
    ]);
    final next = {for (final t in await held()) t.amount: t.payee};
    expect((next[6000], next[-300]), ('Cécile Langlois', 'Boulangerie'));
  });

  test('a payee chosen to gather others names their next lines', () async {
    await import([line('CB MONOPRIX 14/12')]);
    await repo.saveTransaction(
      TransactionInput(
        accountId: bank,
        date: '2026-12-10',
        amount: -100,
        payee: 'Monoprix',
      ),
    );
    await repo.mergePayees([
      const PayeeEntry('CB MONOPRIX 14/12'),
    ], const PayeeEntry('Monoprix'));
    await import([line('CB MONOPRIX 20/12', amount: -900)]);
    expect((await waiting('CB MONOPRIX 20/12')).payee, 'Monoprix');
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
