import 'package:budget_app/data/budget_repository.dart';
import 'package:budget_app/data/database.dart';
import 'package:budget_app/data/journal.dart';
import 'package:drift/drift.dart' show OrderingTerm, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late AppDatabase db;
  late BudgetRepository repo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = BudgetRepository(db, await Journal.open(db));
  });

  tearDown(() => db.close());

  test('setup is asked once, even when no group is kept', () async {
    expect(await repo.needsSetup(), isTrue);
    await repo.finishSetup(const []);
    expect(await repo.needsSetup(), isFalse);
  });

  test('a budget that already holds data needs no setup', () async {
    await repo.createGroup('Quotidien', position: 0);
    expect(await repo.needsSetup(), isFalse);
  });

  test('starter groups keep their order', () async {
    await repo.finishSetup(const ['Charges fixes', 'Quotidien']);
    final groups = await (db.select(
      db.categoryGroups,
    )..orderBy([(g) => OrderingTerm.asc(g.position)])).get();
    expect(groups.map((g) => g.name), ['Charges fixes', 'Quotidien']);
  });

  test('an account and its opening balance are undone together', () async {
    await repo.createAccount(
      'Compte joint',
      kind: 'cash',
      type: 'Épargne',
      balance: 150000,
      today: DateTime(2026, 12, 20),
    );
    final opening = (await db.select(db.transactions).get()).single;
    expect(
      (opening.amount, opening.date, opening.inflow),
      (150000, '2026-12-20', true),
    );
    expect((await db.select(db.accounts).get()).single.type, 'Épargne');

    await repo.undo();
    expect((await db.select(db.accounts).get()).single.deleted, isTrue);
    expect((await db.select(db.transactions).get()).single.deleted, isTrue);
  });

  test('a debt is not income', () async {
    await repo.createAccount('Visa', kind: 'credit', balance: -20000);
    expect((await db.select(db.transactions).get()).single.inflow, isFalse);
  });

  test('a database from before account types is upgraded in place', () async {
    final raw = sqlite3.openInMemory()
      ..execute(
        'CREATE TABLE accounts (id TEXT NOT NULL PRIMARY KEY, '
        "name TEXT NOT NULL DEFAULT '', kind TEXT NOT NULL DEFAULT 'cash', "
        'deleted INTEGER NOT NULL DEFAULT 0)',
      )
      ..execute("INSERT INTO accounts (id, name) VALUES ('a1', 'Livret A')")
      ..execute('PRAGMA user_version = 1');
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final old = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(old.close);

    final account = (await old.select(old.accounts).get()).single;
    expect((account.name, account.type), ('Livret A', null));
  });
}
