import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/budget/schedule.dart';
import 'package:pecule/budget/settings.dart';
import 'package:pecule/budget/split.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/data/journal.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late AppDatabase db;
  late BudgetRepository repo;
  late String bank;
  late String savings;
  late String food;
  late String home;
  final today = DateTime(2026, 12, 20);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = BudgetRepository(db, await Journal.open(db));
    bank = await repo.createAccount('Courant', kind: 'cash');
    savings = await repo.createAccount('Livret', kind: 'cash');
    final group = await repo.createGroup('Quotidien', position: 0);
    food = await repo.createCategory('Courses', groupId: group, position: 0);
    home = await repo.createCategory('Maison', groupId: group, position: 1);
  });

  tearDown(() => db.close());

  Future<TransactionRow> row(String id) =>
      (db.select(db.transactions)..where((t) => t.id.equals(id))).getSingle();

  TransactionInput input({
    int amount = -6250,
    String? category,
    List<SplitShare>? split,
    ({String? color})? flag,
    String? to,
    String date = '2026-12-01',
  }) => TransactionInput(
    accountId: bank,
    date: date,
    amount: amount,
    payee: 'Carrefour',
    categoryId: category,
    split: split,
    flag: flag,
    transferAccountId: to,
  );

  List<SplitShare> shares() => [
    (categoryId: food, amount: -5210),
    (categoryId: home, amount: -1040),
  ];

  test('a split is saved whole, without a category, and undone', () async {
    final id = await repo.saveTransaction(input(split: shares()));
    final saved = await row(id);
    expect(saved.categoryId, isNull);
    expect(saved.splitShares, shares());
    expect(await repo.undoable(), 'Opération Carrefour');

    await repo.saveTransaction(
      input(split: const [], category: food),
      existing: saved,
    );
    expect((await row(id)).isSplit, isFalse);
    await repo.undo();
    expect((await row(id)).splitShares, shares());
  });

  test('a change of amount alone moves the last share', () async {
    final id = await repo.saveTransaction(input(split: shares()));
    await repo.saveTransaction(input(amount: -7000), existing: await row(id));
    expect((await row(id)).splitShares, [
      (categoryId: food, amount: -5210),
      (categoryId: home, amount: -1790),
    ]);
  });

  test('a category, income or transfer ends the split', () async {
    final id = await repo.saveTransaction(input(split: shares()));
    await repo.saveTransaction(
      input(category: home, split: shares()),
      existing: await row(id),
    );
    expect(((await row(id)).categoryId, (await row(id)).split), (home, null));

    final other = await repo.saveTransaction(input(split: shares()));
    await repo.saveTransaction(input(to: savings), existing: await row(other));
    expect((await row(other)).split, isNull);
  });

  test('filing a split transaction from a list replaces its shares', () async {
    final data = await repo.watch().first;
    final id = await repo.saveTransaction(input(split: shares()));
    await repo.categorize(
      await row(id),
      category: data.categories.firstWhere((c) => c.id == food),
    );
    expect(((await row(id)).categoryId, (await row(id)).split), (food, null));

    final other = await repo.saveTransaction(input(split: shares()));
    await repo.categorizeMany([await row(other)], inflow: true);
    expect((await row(other)).split, isNull);
  });

  test('a copy keeps the shares', () async {
    final id = await repo.saveTransaction(input(split: shares()));
    final copy = await repo.duplicateTransaction(await row(id));
    expect((await row(copy)).splitShares, shares());
  });

  test('the budget counts each share in its category', () async {
    await repo.saveTransaction(input(split: shares()));
    final budget = computeBudget(
      await repo.watch().first,
      const Month(2026, 12),
    );
    int activity(String id) =>
        budget.categories.firstWhere((l) => l.category.id == id).activity;
    expect((activity(food), activity(home)), (-5210, -1040));
  });

  test('a marker is set, kept when not given, then taken off', () async {
    final id = await repo.saveTransaction(input(flag: (color: 'red')));
    expect((await row(id)).flag, 'red');
    await repo.saveTransaction(input(amount: -100), existing: await row(id));
    expect((await row(id)).flag, 'red');
    await repo.saveTransaction(
      input(flag: (color: null)),
      existing: await row(id),
    );
    expect((await row(id)).flag, isNull);
  });

  test('markers are named, and an empty name gives the colour back', () async {
    await repo.setFlagName('red', '  À rembourser ');
    expect(await repo.undoable(), 'Nom du marqueur');
    var names = flagNames((await repo.watch().first).settings);
    expect(names, {'red': 'À rembourser'});
    await repo.setFlagName('red', ' ');
    names = flagNames((await repo.watch().first).settings);
    expect(names, isEmpty);
  });

  test('a scheduled split with a marker is entered as such', () async {
    await repo.saveScheduled(
      input(split: shares(), flag: (color: 'blue'), date: '2027-01-01'),
      every: Repeat.month,
      today: today,
    );
    final planned = (await db.select(db.scheduledTransactions).get()).single;
    expect(planned.splitShares, shares());
    expect(planned.flag, 'blue');
    expect(planned.categoryId, isNull);

    await repo.enterDue(DateTime(2027, 1, 1));
    final entered = (await db.select(db.transactions).get()).single;
    expect(entered.splitShares, shares());
    expect(entered.flag, 'blue');

    await repo.saveScheduled(
      input(category: food, date: '2027-02-01'),
      existing: (await db.select(db.scheduledTransactions).get()).single,
      today: today,
    );
    final changed = (await db.select(db.scheduledTransactions).get()).single;
    expect((changed.categoryId, changed.split), (food, null));
    expect(changed.flag, 'blue');
  });

  test('a version 9 database is upgraded', () async {
    final raw = sqlite3.openInMemory();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final before = AppDatabase(
      NativeDatabase.opened(raw, closeUnderlyingOnClose: false),
    );
    final beforeRepo = BudgetRepository(before, await Journal.open(before));
    final account = await beforeRepo.createAccount('Courant', kind: 'cash');
    await before.close();
    raw
      ..execute('DROP TABLE payee_rules')
      ..execute('ALTER TABLE accounts DROP COLUMN loan_rate')
      ..execute('ALTER TABLE accounts DROP COLUMN loan_insurance')
      ..execute('ALTER TABLE accounts DROP COLUMN loan_other')
      ..execute('ALTER TABLE accounts DROP COLUMN loan_from')
      ..execute('ALTER TABLE categories DROP COLUMN goal_every')
      ..execute('ALTER TABLE categories DROP COLUMN goal_refill')
      ..execute('ALTER TABLE payees DROP COLUMN from_label')
      ..execute('ALTER TABLE transactions DROP COLUMN split')
      ..execute('ALTER TABLE transactions DROP COLUMN bank_reference')
      ..execute('ALTER TABLE scheduled_transactions DROP COLUMN split')
      ..execute('ALTER TABLE scheduled_transactions DROP COLUMN flag')
      ..execute('PRAGMA user_version = 9');

    final old = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(old.close);
    final oldRepo = BudgetRepository(old, await Journal.open(old));
    await oldRepo.saveTransaction(
      TransactionInput(
        accountId: account,
        date: '2026-12-01',
        amount: -300,
        payee: 'Marché',
        split: const [
          (categoryId: 'a', amount: -100),
          (categoryId: 'b', amount: -200),
        ],
      ),
    );
    await oldRepo.saveScheduled(
      TransactionInput(
        accountId: account,
        date: '2027-01-05',
        amount: -300,
        payee: 'Marché',
        flag: (color: 'green'),
      ),
      today: today,
    );
    final data = await oldRepo.watch().first;
    expect(data.transactions.single.splitShares.length, 2);
    expect(data.scheduled.single.flag, 'green');
    expect(raw.select('PRAGMA user_version').single.values.single, 15);
  });
}
