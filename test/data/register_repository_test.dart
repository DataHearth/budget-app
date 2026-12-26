import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/data/journal.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late AppDatabase db;
  late BudgetRepository repo;
  late String bank;
  late String savings;
  final today = DateTime(2026, 12, 20);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = BudgetRepository(db, await Journal.open(db));
    bank = await repo.createAccount('Courant', kind: 'cash');
    savings = await repo.createAccount('Livret', kind: 'cash');
  });

  tearDown(() => db.close());

  Future<String> add(
    int amount, {
    String payee = 'EDF',
    bool cleared = false,
    String? to,
    String? account,
  }) => repo.saveTransaction(
    TransactionInput(
      accountId: account ?? bank,
      date: '2026-12-12',
      amount: amount,
      payee: payee,
      cleared: cleared,
      transferAccountId: to,
    ),
  );

  Future<TransactionRow> row(String id) =>
      (db.select(db.transactions)..where((t) => t.id.equals(id))).getSingle();

  Future<AccountRow> account(String id) =>
      (db.select(db.accounts)..where((a) => a.id.equals(id))).getSingle();

  Future<List<TransactionRow>> live() async => [
    for (final t in await db.select(db.transactions).get())
      if (!t.deleted) t,
  ];

  group('reconciliation', () {
    test('locks the cleared transactions and dates the account', () async {
      final a = await add(-500, cleared: true);
      final b = await add(-300);
      final done = await repo.reconcile(await account(bank), today: today);

      expect(done.locked, [a]);
      expect(done.adjustment, isNull);
      expect((await row(a)).reconciled, isTrue);
      expect((await row(b)).reconciled, isFalse);
      expect((await account(bank)).reconciledOn, '2026-12-20');
      expect(await repo.undoable(), 'Vérification du solde de Courant');
    });

    test('adds a cleared adjustment that closes the gap', () async {
      await add(-500, cleared: true);
      final done = await repo.reconcile(
        await account(bank),
        adjustment: 1234,
        today: today,
      );
      final adjustment = await row(done.adjustment!);
      expect(
        (
          adjustment.amount,
          adjustment.payee,
          adjustment.cleared,
          adjustment.reconciled,
          adjustment.inflow,
          adjustment.date,
        ),
        (1234, adjustmentPayee, true, true, true, '2026-12-20'),
      );
      final cleared = (await live())
          .where((t) => t.accountId == bank && t.cleared)
          .fold(0, (sum, t) => sum + t.amount);
      expect(cleared, -500 + 1234);
    });

    test('is taken back without undoing what came after', () async {
      final a = await add(-500, cleared: true);
      final before = await account(bank);
      final done = await repo.reconcile(before, adjustment: -100, today: today);
      await repo.setPinned(await account(savings), true);

      await repo.undoReconcile(done);
      expect((await row(a)).reconciled, isFalse);
      expect((await row(done.adjustment!)).deleted, isTrue);
      expect((await account(bank)).reconciledOn, isNull);
      expect((await account(savings)).pinned, isTrue);
    });

    test('keeps a reconciled transaction cleared', () async {
      final a = await add(-500, cleared: true);
      await repo.reconcile(await account(bank), today: today);
      await repo.setCleared(await row(a), false);
      await repo.setClearedMany([await row(a)], false);
      expect((await row(a)).cleared, isTrue);

      final t = await row(a);
      await repo.saveTransaction(
        TransactionInput(
          accountId: bank,
          date: t.date!,
          amount: t.amount,
          payee: 'EDF modifié',
        ),
        existing: t,
      );
      expect(
        ((await row(a)).cleared, (await row(a)).payee),
        (true, 'EDF modifié'),
      );
    });
  });

  test('clearing many is one action', () async {
    final a = await add(-500);
    final b = await add(-300);
    await repo.setClearedMany([await row(a), await row(b)], true);
    expect([(await row(a)).cleared, (await row(b)).cleared], [true, true]);
    expect(await repo.undoable(), 'Pointage de 2 opérations');
    await repo.undo();
    expect([(await row(a)).cleared, (await row(b)).cleared], [false, false]);
  });

  test('a marker is put, kept and taken off', () async {
    final a = await add(-500);
    final b = await add(-300);
    await repo.setFlag([await row(a)], 'red');
    await repo.setFlag([await row(a), await row(b)], 'blue', keep: true);
    expect(((await row(a)).flag, (await row(b)).flag), ('red', 'blue'));
    await repo.setFlag([await row(a)], null);
    expect((await row(a)).flag, isNull);
    await repo.undo();
    expect((await row(a)).flag, 'red');
  });

  test('filing many leaves transfers out and is one action', () async {
    final a = await add(-500);
    final transfer = await add(-2000, payee: '', to: savings);
    final category = await repo.createCategory(
      'Courses',
      groupId: await repo.createGroup('Quotidien', position: 0),
      position: 0,
    );
    final courses = (await db.select(db.categories).get()).single;
    await repo.categorizeMany([
      await row(a),
      await row(transfer),
    ], category: courses);
    expect((await row(a)).categoryId, category);
    expect((await row(transfer)).categoryId, isNull);
    await repo.categorizeMany([await row(a)], inflow: true);
    expect(((await row(a)).categoryId, (await row(a)).inflow), (null, true));
  });

  test('deleting many takes the other half of transfers along', () async {
    final a = await add(-500);
    final transfer = await add(-2000, payee: '', to: savings);
    final mirror = (await row(transfer)).transferId!;
    await repo.deleteTransactions([await row(a), await row(transfer)]);
    expect(
      [
        (await row(a)).deleted,
        (await row(transfer)).deleted,
        (await row(mirror)).deleted,
      ],
      [true, true, true],
    );
    await repo.undo();
    expect((await row(mirror)).deleted, isFalse);
  });

  test('a duplicate is a new uncleared copy, transfers included', () async {
    final a = await add(-500, cleared: true);
    await repo.setFlag([await row(a)], 'red');
    final copy = await row(await repo.duplicateTransaction(await row(a)));
    expect(copy.id, isNot(a));
    expect(
      (copy.amount, copy.payee, copy.cleared, copy.flag),
      (-500, 'EDF', false, null),
    );

    final transfer = await add(-2000, payee: '', to: savings);
    final twin = await row(
      await repo.duplicateTransaction(await row(transfer)),
    );
    final mirror = await row(twin.transferId!);
    expect((mirror.accountId, mirror.amount), (savings, 2000));
  });

  test('an account is pinned, closed and reopened', () async {
    await repo.setPinned(await account(bank), true);
    expect((await account(bank)).pinned, isTrue);
    await repo.closeAccount(await account(savings), today: today);
    expect((await account(savings)).closedOn, '2026-12-20');
    await repo.reopenAccount(await account(savings));
    expect((await account(savings)).closedOn, isNull);
    await repo.undo();
    expect((await account(savings)).closedOn, '2026-12-20');
  });

  test('a backup from before pins and markers restores', () async {
    final a = await add(-500);
    final copy = await repo.snapshot();
    final tables = copy['tables']! as Map;
    for (final r in (tables['accounts'] as List).cast<Map>()) {
      r
        ..remove('pinned')
        ..remove('closed_on')
        ..remove('reconciled_on');
    }
    for (final r in (tables['transactions'] as List).cast<Map>()) {
      r
        ..remove('reconciled')
        ..remove('flag');
    }
    await repo.setPinned(await account(bank), true);
    await repo.setFlag([await row(a)], 'red');
    await repo.closeAccount(await account(savings), today: today);

    await repo.restore(copy);
    expect((await account(bank)).pinned, isFalse);
    expect((await account(savings)).closedOn, isNull);
    expect((await row(a)).flag, isNull);
  });

  test('a version 8 database is upgraded', () async {
    final raw = sqlite3.openInMemory();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final before = AppDatabase(
      NativeDatabase.opened(raw, closeUnderlyingOnClose: false),
    );
    final beforeRepo = BudgetRepository(before, await Journal.open(before));
    final id = await beforeRepo.createAccount(
      'Courant',
      kind: 'cash',
      balance: 1000,
      today: today,
    );
    await before.close();
    raw
      ..execute('DROP TABLE payee_rules')
      ..execute('ALTER TABLE payees DROP COLUMN from_label')
      ..execute('ALTER TABLE accounts DROP COLUMN pinned')
      ..execute('ALTER TABLE accounts DROP COLUMN closed_on')
      ..execute('ALTER TABLE accounts DROP COLUMN reconciled_on')
      ..execute('ALTER TABLE accounts DROP COLUMN loan_rate')
      ..execute('ALTER TABLE accounts DROP COLUMN loan_insurance')
      ..execute('ALTER TABLE accounts DROP COLUMN loan_other')
      ..execute('ALTER TABLE accounts DROP COLUMN loan_from')
      ..execute('ALTER TABLE categories DROP COLUMN goal_every')
      ..execute('ALTER TABLE categories DROP COLUMN goal_refill')
      ..execute('ALTER TABLE transactions DROP COLUMN reconciled')
      ..execute('ALTER TABLE transactions DROP COLUMN flag')
      ..execute('ALTER TABLE transactions DROP COLUMN split')
      ..execute('ALTER TABLE transactions DROP COLUMN bank_reference')
      ..execute('ALTER TABLE scheduled_transactions DROP COLUMN split')
      ..execute('ALTER TABLE scheduled_transactions DROP COLUMN flag')
      ..execute('PRAGMA user_version = 8');

    final old = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(old.close);
    final oldRepo = BudgetRepository(old, await Journal.open(old));
    final data = await oldRepo.watch().first;
    final kept = data.accounts.single;
    expect(
      (kept.pinned, kept.closedOn, kept.reconciledOn),
      (false, null, null),
    );
    expect(
      (data.transactions.single.reconciled, data.transactions.single.flag),
      (false, null),
    );
    await oldRepo.setPinned(kept, true);
    expect((await oldRepo.watch().first).accounts.single.id, id);
    expect((await oldRepo.watch().first).accounts.single.pinned, isTrue);
    expect(raw.select('PRAGMA user_version').single.values.single, 15);
  });
}
