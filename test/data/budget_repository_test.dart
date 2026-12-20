import 'package:drift/drift.dart' show OrderingTerm, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/data/journal.dart';
import 'package:pecule/import/classify.dart';
import 'package:pecule/import/statement.dart';
import 'package:sqlite3/sqlite3.dart';

const _transactionsBeforePointing =
    'CREATE TABLE transactions (id TEXT NOT NULL PRIMARY KEY, '
    'account_id TEXT, date TEXT, '
    "payee TEXT NOT NULL DEFAULT '', memo TEXT NOT NULL DEFAULT '', "
    'amount INTEGER NOT NULL DEFAULT 0, category_id TEXT, '
    'inflow INTEGER NOT NULL DEFAULT 0, '
    'deleted INTEGER NOT NULL DEFAULT 0)';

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
      ..execute(_transactionsBeforePointing)
      ..execute('PRAGMA user_version = 1');
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final old = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(old.close);

    final account = (await old.select(old.accounts).get()).single;
    expect((account.name, account.type), ('Livret A', null));
  });

  test('a database from before pointing is upgraded in place', () async {
    final raw = sqlite3.openInMemory()
      ..execute(_transactionsBeforePointing)
      ..execute("INSERT INTO transactions (id, amount) VALUES ('t1', -500)")
      ..execute('PRAGMA user_version = 2');
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final old = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(old.close);

    final row = (await old.select(old.transactions).get()).single;
    expect((row.amount, row.cleared, row.transferId), (-500, false, null));
  });

  test('a database from before bank lines is upgraded in place', () async {
    final raw = sqlite3.openInMemory()
      ..execute(
        '${_transactionsBeforePointing.substring(0, _transactionsBeforePointing.length - 1)}, '
        'cleared INTEGER NOT NULL DEFAULT 0, transfer_id TEXT)',
      )
      ..execute("INSERT INTO transactions (id, amount) VALUES ('t1', -500)")
      ..execute('PRAGMA user_version = 3');
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final old = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(old.close);

    final row = (await old.select(old.transactions).get()).single;
    expect((row.amount, row.pending, row.bankLabel), (-500, false, ''));
  });

  group('bank lines', () {
    late String bank;

    Future<TransactionRow> line(int amount, {String? label}) async {
      final id = await repo.saveTransaction(
        TransactionInput(
          accountId: bank,
          date: label == null ? '2026-12-13' : '2026-12-14',
          amount: amount,
          payee: 'Boulangerie',
          pending: label != null,
          bankLabel: label ?? '',
        ),
      );
      return (db.select(
        db.transactions,
      )..where((t) => t.id.equals(id))).getSingle();
    }

    setUp(() async => bank = await repo.createAccount('Courant', kind: 'cash'));

    test('one that repeats an entry counts nowhere until merged', () async {
      final entered = await line(-480);
      final sent = await line(-480, label: 'CB BOULANGERIE 13/12');
      await line(-900, label: 'CB AUTRE');

      var data = await repo.watch().first;
      expect(data.duplicates.single.bank.id, sent.id);
      expect(data.duplicates.single.entered.id, entered.id);
      expect(accountBalances(data)[bank], -1380);
      expect(awaitingReview(data), hasLength(2));

      await repo.mergeDuplicate(sent, entered);
      data = await repo.watch().first;
      expect(data.duplicates, isEmpty);
      final kept = data.transactions.singleWhere((t) => t.id == entered.id);
      expect((kept.cleared, kept.bankLabel), (true, 'CB BOULANGERIE 13/12'));
      expect(accountBalances(data)[bank], -1380);

      await repo.undo();
      data = await repo.watch().first;
      expect(data.duplicates.single.bank.id, sent.id);
    });

    test('editing one leaves it waiting, approving it does not', () async {
      final sent = await line(-900, label: 'CB AUTRE');
      await repo.saveTransaction(
        TransactionInput(
          accountId: bank,
          date: '2026-12-14',
          amount: -950,
          payee: 'Autre',
        ),
        existing: sent,
      );
      var row = (await repo.watch().first).transactions.singleWhere(
        (t) => t.id == sent.id,
      );
      expect(
        (row.amount, row.pending, row.bankLabel),
        (-950, true, 'CB AUTRE'),
      );

      await repo.approve([row]);
      row = (await repo.watch().first).transactions.singleWhere(
        (t) => t.id == sent.id,
      );
      expect(row.pending, isFalse);
      expect(awaitingReview(await repo.watch().first), isEmpty);
    });
  });

  test('moving money changes both categories in one action', () async {
    const month = Month(2026, 12);
    final group = await repo.createGroup('Quotidien', position: 0);
    await repo.createCategory('Courses', groupId: group, position: 0);
    await repo.createCategory('Loisirs', groupId: group, position: 1);
    final [food, fun] = await (db.select(
      db.categories,
    )..orderBy([(c) => OrderingTerm.asc(c.position)])).get();
    await repo.assign(food, month, 30000);

    // Undoing the first assignment of a category leaves its row behind,
    // emptied; the budget reads no category on it and skips it.
    Future<Map<String, int>> assigned() async => {
      for (final a in await db.select(db.assignments).get())
        if (a.categoryId != null) a.categoryId!: a.amount,
    };

    await repo.moveMoney(month, from: food, to: fun, amount: 4000);
    expect(await assigned(), {food.id: 26000, fun.id: 4000});
    expect(await repo.undoable(), 'Déplacement vers Loisirs');

    await repo.moveMoney(month, from: fun, amount: 1000);
    expect(await assigned(), {food.id: 26000, fun.id: 3000});

    await repo.undo();
    await repo.undo();
    expect(await assigned(), {food.id: 30000});
  });

  test('a goal is set, changed and removed, each undone on its own', () async {
    final group = await repo.createGroup('Quotidien', position: 0);
    await repo.createCategory('Courses', groupId: group, position: 0);
    Future<CategoryRow> food() => db.select(db.categories).getSingle();
    Future<(String?, int?, int?, String?)> goal() async {
      final c = await food();
      return (c.goalKind, c.goalAmount, c.goalDay, c.goalMonth);
    }

    await repo.setGoal(await food(), kind: 'monthly', amount: 38000, day: 5);
    expect(await goal(), ('monthly', 38000, 5, null));

    await repo.setGoal(
      await food(),
      kind: 'target',
      amount: 90000,
      month: '2027-07',
    );
    expect(await goal(), ('target', 90000, null, '2027-07'));

    final ops = (await db.select(db.ops).get()).length;
    await repo.setGoal(
      await food(),
      kind: 'target',
      amount: 90000,
      month: '2027-07',
    );
    expect((await db.select(db.ops).get()).length, ops);

    await repo.setGoal(await food());
    expect(await goal(), (null, null, null, null));
    expect(await repo.undoable(), 'Suppression de l’objectif de Courses');

    await repo.undo();
    expect(await goal(), ('target', 90000, null, '2027-07'));
    await repo.undo();
    expect(await goal(), ('monthly', 38000, 5, null));
  });

  group('transactions', () {
    late String bank;
    late String savings;
    late String shares;

    Future<List<TransactionRow>> rows() async =>
        (await db.select(db.transactions).get())
            .where((t) => !t.deleted)
            .toList();

    setUp(() async {
      bank = await repo.createAccount('Courant', kind: 'cash');
      savings = await repo.createAccount('Livret', kind: 'cash');
      shares = await repo.createAccount('PEA', kind: 'tracking');
    });

    test('changing one journals only what changed', () async {
      final id = await repo.saveTransaction(
        TransactionInput(
          accountId: bank,
          date: '2026-12-20',
          amount: -1234,
          payee: 'Marché',
        ),
      );
      final before = (await db.select(db.ops).get()).length;
      await repo.saveTransaction(
        TransactionInput(
          accountId: bank,
          date: '2026-12-20',
          amount: -1500,
          payee: 'Marché',
        ),
        existing: (await rows()).single,
      );
      expect((await db.select(db.ops).get()).length, before + 1);
      expect((await rows()).single.amount, -1500);
      expect(await repo.undoable(), 'Modification de Marché');

      await repo.undo();
      final undone = (await rows()).single;
      expect((undone.id, undone.amount), (id, -1234));
    });

    test('a transfer is two halves, made and undone together', () async {
      await repo.saveTransaction(
        TransactionInput(
          accountId: bank,
          date: '2026-12-20',
          amount: -10000,
          payee: 'Virement',
          transferAccountId: savings,
        ),
      );
      final halves = await rows();
      final out = halves.singleWhere((t) => t.accountId == bank);
      final into = halves.singleWhere((t) => t.accountId == savings);
      expect((out.amount, into.amount), (-10000, 10000));
      expect((out.transferId, into.transferId), (into.id, out.id));
      expect((out.inflow, into.inflow), (false, false));

      await repo.undo();
      expect(await rows(), isEmpty);
    });

    test(
      'a transfer follows the accounts and amount it is changed to',
      () async {
        await repo.saveTransaction(
          TransactionInput(
            accountId: bank,
            date: '2026-12-20',
            amount: -10000,
            transferAccountId: savings,
          ),
        );
        final out = (await rows()).singleWhere((t) => t.accountId == bank);
        await repo.saveTransaction(
          TransactionInput(
            accountId: bank,
            date: '2026-12-20',
            amount: -2500,
            transferAccountId: shares,
          ),
          existing: out,
        );
        final halves = await rows();
        expect(halves, hasLength(2));
        expect(halves.singleWhere((t) => t.accountId == shares).amount, 2500);

        await repo.saveTransaction(
          TransactionInput(accountId: bank, date: '2026-12-20', amount: -2500),
          existing: halves.singleWhere((t) => t.accountId == bank),
        );
        final alone = (await rows()).single;
        expect((alone.accountId, alone.transferId), (bank, null));
      },
    );

    test('money coming from a tracked account is income to assign', () async {
      await repo.saveTransaction(
        TransactionInput(
          accountId: shares,
          date: '2026-12-20',
          amount: -30000,
          transferAccountId: bank,
        ),
      );
      final data = await repo.watch().first;
      expect(computeBudget(data, const Month(2026, 12)).toAssign, 30000);
    });

    test('deleting a transfer deletes both halves', () async {
      await repo.saveTransaction(
        TransactionInput(
          accountId: bank,
          date: '2026-12-20',
          amount: -10000,
          transferAccountId: savings,
        ),
      );
      await repo.deleteTransaction((await rows()).first);
      expect(await rows(), isEmpty);
    });

    test('pointing is its own action', () async {
      await repo.saveTransaction(
        TransactionInput(accountId: bank, date: '2026-12-20', amount: -500),
      );
      await repo.setCleared((await rows()).single, true);
      expect((await rows()).single.cleared, isTrue);
      await repo.undo();
      expect((await rows()).single.cleared, isFalse);
    });
  });

  test('an import adds, confirms and is undone as one action', () async {
    final id = await repo.createAccount('Compte courant', kind: 'cash');
    final typed = await repo.saveTransaction(
      TransactionInput(
        accountId: id,
        date: '2026-12-12',
        amount: -6130,
        payee: 'EDF',
      ),
    );
    Future<List<TransactionRow>> held() async =>
        (await db.select(db.transactions).get())
            .where((t) => !t.deleted)
            .toList();
    const lines = [
      StatementLine(
        date: '2026-12-18',
        amount: -1845,
        label: 'CB MONOPRIX 18/12',
        memo: 'Courses',
      ),
      StatementLine(date: '2026-12-12', amount: -6130, label: 'PRLV SEPA EDF'),
      StatementLine(date: null, amount: null, label: 'TOTAL'),
    ];
    final account = (await db.select(db.accounts).get()).single;
    final counts = await repo.importStatement(
      account,
      classifyLines(lines, id, await held()),
      pending: true,
    );
    expect(counts, (1, 1));

    final after = await held();
    expect(after, hasLength(2));
    final added = after.singleWhere((t) => t.id != typed);
    expect(
      (added.payee, added.memo, added.pending, added.bankLabel, added.amount),
      ('Monoprix', 'Courses', true, 'CB MONOPRIX 18/12', -1845),
    );
    final edf = after.singleWhere((t) => t.id == typed);
    expect(
      (edf.cleared, edf.bankLabel, edf.pending),
      (true, 'PRLV SEPA EDF', false),
    );

    // The same file again brings nothing new.
    final again = classifyLines(lines, id, after);
    expect(
      [for (final r in again) r.status],
      [LineStatus.duplicate, LineStatus.duplicate, LineStatus.unreadable],
    );
    expect(await repo.importStatement(account, again, pending: true), (0, 0));

    await repo.undo();
    final undone = await held();
    expect(undone.single.id, typed);
    expect((undone.single.cleared, undone.single.bankLabel), (false, ''));
  });

  test('a CSV preset is kept per account', () async {
    const settings = CsvSettings(
      separator: ';',
      header: true,
      columns: [CsvField.date, CsvField.label, CsvField.amount],
      dateOrder: DateOrder.dayFirst,
      decimalComma: true,
      invert: true,
    );
    expect(await repo.csvPreset('a'), isNull);
    await repo.saveCsvPreset('a', settings);
    expect((await repo.csvPreset('a'))!.toJson(), settings.toJson());
    expect(await repo.csvPreset('b'), isNull);
  });
}
