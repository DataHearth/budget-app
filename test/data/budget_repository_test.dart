import 'package:drift/drift.dart' show OrderingTerm, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/budget/payees.dart';
import 'package:pecule/budget/schedule.dart';
import 'package:pecule/budget/settings.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/data/journal.dart';
import 'package:pecule/import/bank_api.dart';
import 'package:pecule/import/bank_sync.dart';
import 'package:pecule/import/classify.dart';
import 'package:pecule/import/statement.dart';
import 'package:pecule/import/ynab.dart';
import 'package:pecule/import/ynab_takeover.dart';
import 'package:sqlite3/sqlite3.dart';

const _transactionsBeforePointing =
    'CREATE TABLE transactions (id TEXT NOT NULL PRIMARY KEY, '
    'account_id TEXT, date TEXT, '
    "payee TEXT NOT NULL DEFAULT '', memo TEXT NOT NULL DEFAULT '', "
    'amount INTEGER NOT NULL DEFAULT 0, category_id TEXT, '
    'inflow INTEGER NOT NULL DEFAULT 0, '
    'deleted INTEGER NOT NULL DEFAULT 0)';

/// The categories as every version before 8 kept them.
const _categoriesBeforeNotes =
    'CREATE TABLE categories (id TEXT NOT NULL PRIMARY KEY, group_id TEXT, '
    "name TEXT NOT NULL DEFAULT '', position INTEGER NOT NULL DEFAULT 0, "
    'hidden INTEGER NOT NULL DEFAULT 0, deleted INTEGER NOT NULL DEFAULT 0, '
    'goal_kind TEXT, goal_amount INTEGER, goal_day INTEGER, goal_month TEXT)';

/// The accounts as versions 2 to 8 kept them.
const _accountsBeforePins =
    'CREATE TABLE accounts (id TEXT NOT NULL PRIMARY KEY, '
    "name TEXT NOT NULL DEFAULT '', kind TEXT NOT NULL DEFAULT 'cash', "
    'type TEXT, deleted INTEGER NOT NULL DEFAULT 0)';

/// Takes out of today's schema what versions 10 and later brought.
void _dropVersion10(Database raw) => raw
  ..execute('DROP TABLE payee_rules')
  ..execute('ALTER TABLE payees DROP COLUMN from_label')
  ..execute('ALTER TABLE transactions DROP COLUMN split')
  ..execute('ALTER TABLE transactions DROP COLUMN bank_reference')
  ..execute('ALTER TABLE scheduled_transactions DROP COLUMN split')
  ..execute('ALTER TABLE scheduled_transactions DROP COLUMN flag');

/// Takes out of today's schema what versions 9 and later brought.
void _dropVersion9(Database raw) {
  _dropVersion10(raw);
  raw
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
    ..execute('ALTER TABLE transactions DROP COLUMN flag');
}

/// Takes out of today's schema what versions 8 and later brought.
void _dropVersion8(Database raw) {
  _dropVersion9(raw);
  raw
    ..execute('ALTER TABLE categories DROP COLUMN goal_repeat')
    ..execute('ALTER TABLE categories DROP COLUMN goal_snoozed')
    ..execute('ALTER TABLE categories DROP COLUMN note')
    ..execute('ALTER TABLE categories DROP COLUMN account_id')
    ..execute('DROP TABLE month_notes');
}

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

  test('a YNAB takeover replaces the budget in one undoable action', () async {
    final today = DateTime(2026, 12, 20);
    await repo.finishSetup(const ['Quotidien']);
    await repo.createAccount(
      'Ancien compte',
      kind: 'cash',
      type: 'Compte courant',
      balance: 1000,
      today: today,
    );
    await repo.setSetting(SettingKey.currency, 'CHF', label: 'Devise');
    final before = await repo.watch().first;

    final plan = ynabPlanFromApi({
      'name': 'Repris',
      'accounts': [
        {'id': 'a', 'name': 'Joint', 'type': 'checking', 'on_budget': true},
      ],
      'payees': [
        {'id': 'p', 'name': 'Starting Balance'},
      ],
      'category_groups': [
        {'id': 'i', 'name': 'Internal Master Category', 'internal': true},
        {'id': 'g', 'name': 'Factures'},
      ],
      'categories': [
        {
          'id': 'r',
          'category_group_id': 'i',
          'name': 'Inflow: Ready to Assign',
        },
        {
          'id': 'c',
          'category_group_id': 'g',
          'name': 'Loyer',
          'goal_type': 'TB',
          'goal_target': 500000,
        },
      ],
      'months': [
        {
          'month': '2026-12-01',
          'categories': [
            {'id': 'c', 'budgeted': 300000},
          ],
        },
      ],
      'transactions': [
        {
          'id': 't',
          'date': '2026-12-01',
          'amount': 1200000,
          'cleared': 'reconciled',
          'account_id': 'a',
          'payee_id': 'p',
          'category_id': 'r',
        },
      ],
    }, current: Month.of(today));
    var n = 0;
    await repo.takeOver(
      ynabBudget(
        plan,
        const YnabChoices(),
        today: today,
        newId: () => 'new${n++}',
      ),
      name: 'Repris de YNAB',
    );

    var data = await repo.watch().first;
    expect(data.accounts.where((a) => !a.deleted).map((a) => a.name), [
      'Joint',
    ]);
    expect(
      data.transactions.where((t) => !t.deleted).single.reconciled,
      isTrue,
    );
    expect(data.groups.where((g) => !g.deleted).map((g) => g.name), [
      'Factures',
    ]);
    final rent = data.categories.singleWhere((c) => !c.deleted);
    expect(
      (rent.name, rent.goalKind, rent.goalAmount),
      ('Loyer', 'balance', 50000),
    );
    expect(
      data.transactions
          .where((t) => !t.deleted)
          .map((t) => (t.payee, t.amount, t.cleared)),
      [(openingPayee, 120000, true)],
    );
    final settings = readSettings(data.settings);
    expect(settings.name, 'Repris de YNAB');
    expect(
      data.settings.singleWhere((s) => s.id == SettingKey.currency).value,
      'CHF',
    );
    expect(computeBudget(data, Month.of(today)).toAssign, 90000);
    expect(await repo.undoable(), 'Reprise depuis YNAB');
    expect(await repo.needsSetup(), isFalse);

    await repo.undo();
    data = await repo.watch().first;
    expect(
      data.accounts.where((a) => !a.deleted).map((a) => a.name),
      before.accounts.where((a) => !a.deleted).map((a) => a.name),
    );
    expect(data.groups.where((g) => !g.deleted).map((g) => g.name), [
      'Quotidien',
    ]);
    expect(data.transactions.where((t) => !t.deleted).map((t) => t.amount), [
      1000,
    ]);
    expect(readSettings(data.settings).name, isNull);
  });

  test('a takeover on the first launch ends the setup', () async {
    expect(await repo.needsSetup(), isTrue);
    await repo.takeOver(
      const BudgetData(
        groups: [],
        categories: [],
        assignments: [],
        accounts: [],
        transactions: [],
      ),
      name: 'Vide',
    );
    expect(await repo.needsSetup(), isFalse);
  });

  test('starter groups keep their order', () async {
    await repo.finishSetup(const ['Charges fixes', 'Quotidien']);
    final groups = await (db.select(
      db.categoryGroups,
    )..orderBy([(g) => OrderingTerm.asc(g.position)])).get();
    expect(groups.map((g) => g.name), ['Charges fixes', 'Quotidien']);
  });

  test(
    'the setup records the settings with the groups, in one action',
    () async {
      await repo.finishSetup(
        const ['Quotidien'],
        settings: {
          SettingKey.name: 'Budget perso',
          SettingKey.currency: 'chf',
          SettingKey.weekStart: 'sunday',
          SettingKey.monthStart: 'payday:25',
        },
      );
      final settings = readSettings((await repo.load()).settings);
      expect(settings.name, 'Budget perso');
      expect(settings.format.currency, Currency.chf);
      expect(settings.weekStart, WeekStart.sunday);
      expect(settings.monthStart, (kind: MonthStartKind.payday, day: 25));
      expect(await repo.undoable(), 'Création du budget');

      await repo.undo();
      final undone = await repo.load();
      expect(readSettings(undone.settings).name, isNull);
      expect(undone.groups.where((g) => !g.deleted), isEmpty);
    },
  );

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
      (opening.amount, opening.date, opening.inflow, opening.cleared),
      (150000, '2026-12-20', true, true),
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
      ..execute(_categoriesBeforeNotes)
      ..execute('PRAGMA user_version = 1');
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final old = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(old.close);

    final account = (await old.select(old.accounts).get()).single;
    expect((account.name, account.type), ('Livret A', null));
  });

  test('a database from before pointing is upgraded in place', () async {
    final raw = sqlite3.openInMemory()
      ..execute(_accountsBeforePins)
      ..execute(_transactionsBeforePointing)
      ..execute(_categoriesBeforeNotes)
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
      ..execute(_accountsBeforePins)
      ..execute(_categoriesBeforeNotes)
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

    await repo.setGoal(
      await food(),
      kind: 'yearly',
      amount: 90000,
      month: '2027-07',
      every: 24,
      refill: true,
    );
    final yearly = await food();
    expect((yearly.goalEvery, yearly.goalRefill), (24, true));
    await repo.undo();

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

    test('a transfer stored without a payee is read with one', () async {
      final transfer = TransactionInput(
        accountId: bank,
        date: '2026-12-20',
        amount: -10000,
        transferAccountId: savings,
      );
      await repo.saveTransaction(transfer);
      await repo.saveScheduled(
        transfer,
        every: Repeat.month,
        today: DateTime(2026, 12, 19),
      );
      expect((await rows()).map((t) => t.payee), ['', '']);

      final data = await repo.load();
      final names = {for (final a in data.accounts) a.id: a.name};
      final payee = transferPayee(names[bank]!, names[savings]!);
      expect(
        [
          for (final t in data.transactions)
            if (t.transferId != null) t.payee,
        ],
        [payee, payee],
      );
      expect(data.scheduled.single.payee, payee);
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
    expect(
      await repo.undoable(),
      'Import dans Compte courant (1 opération ajoutée, 1 fusionnée)',
    );

    final after = await held();
    expect(after, hasLength(2));
    final added = after.singleWhere((t) => t.id != typed);
    expect(
      (added.payee, added.memo, added.pending, added.bankLabel, added.amount),
      ('CB MONOPRIX 18/12', 'Courses', true, 'CB MONOPRIX 18/12', -1845),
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
    expect(
      await repo.undoable(),
      'Import dans Compte courant (1 opération ajoutée, 1 fusionnée)',
      reason: 'an import that brings nothing is no action',
    );

    await repo.undo();
    final undone = await held();
    expect(undone.single.id, typed);
    expect((undone.single.cleared, undone.single.bankLabel), (false, ''));
  });

  test('a database from before scheduled transactions is upgraded', () async {
    // A version 4 database: today's schema without the tables it and the
    // later versions brought.
    final raw = sqlite3.openInMemory();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final before = AppDatabase(
      NativeDatabase.opened(raw, closeUnderlyingOnClose: false),
    );
    final beforeRepo = BudgetRepository(before, await Journal.open(before));
    final bank = await beforeRepo.createAccount('Courant', kind: 'cash');
    await beforeRepo.saveTransaction(
      TransactionInput(
        accountId: bank,
        date: '2026-12-15',
        amount: -500,
        payee: 'Boulangerie',
      ),
    );
    await before.close();
    _dropVersion8(raw);
    raw
      ..execute('DROP TABLE scheduled_transactions')
      ..execute('DROP TABLE budget_settings')
      ..execute('DROP TABLE payees')
      ..execute('DROP TABLE bank_connections')
      ..execute('DROP TABLE bank_links')
      ..execute('PRAGMA user_version = 4');

    final old = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(old.close);
    final oldRepo = BudgetRepository(old, await Journal.open(old));
    final kept = await oldRepo.watch().first;
    expect(kept.transactions.single.payee, 'Boulangerie');
    expect(kept.scheduled, isEmpty);

    await oldRepo.saveScheduled(
      TransactionInput(
        accountId: bank,
        date: '2027-01-05',
        amount: -72000,
        payee: 'Propriétaire',
      ),
      every: Repeat.month,
      today: DateTime(2026, 12, 20),
    );
    expect((await oldRepo.watch().first).scheduled.single.day, 5);
    expect(raw.select('PRAGMA user_version').single.values.single, 15);
  });

  test('a database from before bank sync is upgraded', () async {
    // A version 6 database: today's schema without the tables it brought.
    final raw = sqlite3.openInMemory();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final before = AppDatabase(
      NativeDatabase.opened(raw, closeUnderlyingOnClose: false),
    );
    final beforeRepo = BudgetRepository(before, await Journal.open(before));
    final account = await beforeRepo.createAccount('Courant', kind: 'cash');
    await before.close();
    _dropVersion8(raw);
    raw
      ..execute('DROP TABLE bank_connections')
      ..execute('DROP TABLE bank_links')
      ..execute('PRAGMA user_version = 6');

    final old = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(old.close);
    final oldRepo = BudgetRepository(old, await Journal.open(old));
    expect((await oldRepo.watch().first).bankConnections, isEmpty);
    await oldRepo.connectBank(
      bank: const BankInfo(name: 'Banque test', country: 'FR'),
      session: BankSession(
        id: 's1',
        validUntil: DateTime.utc(2027, 6, 1),
        accounts: const [],
      ),
      plans: [
        BankLinkPlan(
          account: const RemoteAccount(
            uid: 'u1',
            hash: 'h1',
            name: 'Courant',
            type: 'CACC',
          ),
          target: IntoAccount(account),
          since: '2026-12-01',
        ),
      ],
      today: DateTime(2026, 12, 20),
    );
    final data = await oldRepo.watch().first;
    expect(data.bankConnections.single.bank, 'Banque test');
    expect(data.bankLinks.single.accountId, account);
    expect(raw.select('PRAGMA user_version').single.values.single, 15);
  });

  test('a database from before settings and payees is upgraded', () async {
    // A version 5 database: today's schema without the tables it and the
    // later versions brought.
    final raw = sqlite3.openInMemory();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final before = AppDatabase(
      NativeDatabase.opened(raw, closeUnderlyingOnClose: false),
    );
    final beforeRepo = BudgetRepository(before, await Journal.open(before));
    await beforeRepo.createAccount('Courant', kind: 'cash');
    await before.close();
    _dropVersion8(raw);
    raw
      ..execute('DROP TABLE budget_settings')
      ..execute('DROP TABLE payees')
      ..execute('DROP TABLE bank_connections')
      ..execute('DROP TABLE bank_links')
      ..execute('PRAGMA user_version = 5');

    final old = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(old.close);
    final oldRepo = BudgetRepository(old, await Journal.open(old));
    expect((await oldRepo.watch().first).accounts.single.name, 'Courant');
    await oldRepo.setSetting('name', 'Budget perso', label: 'Nom du budget');
    await oldRepo.setPayeeSuggested(const PayeeEntry('EDF'), false);
    final data = await oldRepo.watch().first;
    expect(data.settings.single.value, 'Budget perso');
    expect(
      (data.payees.single.name, data.payees.single.suggest),
      ('EDF', false),
    );
    expect(raw.select('PRAGMA user_version').single.values.single, 15);
  });

  group('scheduled transactions', () {
    late String bank;
    late String savings;
    final today = DateTime(2026, 12, 20);

    Future<List<TransactionRow>> entered() async =>
        (await db.select(db.transactions).get())
            .where((t) => !t.deleted)
            .toList()
          ..sort((a, b) => a.date!.compareTo(b.date!));

    Future<List<ScheduledRow>> planned() async =>
        (await db.select(db.scheduledTransactions).get())
            .where((s) => !s.deleted)
            .toList();

    TransactionInput input(
      String date, {
      int amount = -72000,
      String payee = 'Propriétaire',
      String? to,
    }) => TransactionInput(
      accountId: bank,
      date: date,
      amount: amount,
      payee: payee,
      transferAccountId: to,
    );

    setUp(() async {
      bank = await repo.createAccount('Courant', kind: 'cash');
      savings = await repo.createAccount('Livret', kind: 'cash');
    });

    test('one to come enters nothing until it is due', () async {
      await repo.saveScheduled(
        input('2027-01-05'),
        every: Repeat.month,
        today: today,
      );
      expect(await entered(), isEmpty);
      final rent = (await planned()).single;
      expect((rent.date, rent.every, rent.day), ('2027-01-05', 'month', 5));
      expect(await repo.undoable(), 'Opération planifiée Propriétaire');
      expect((await repo.watch().first).scheduled.single.id, rent.id);

      expect(await repo.enterDue(DateTime(2027, 1, 4)), 0);
      expect(await entered(), isEmpty);
    });

    test(
      'occurrences due are entered on their day, then it moves on',
      () async {
        await repo.saveScheduled(
          input('2026-12-31'),
          every: Repeat.month,
          today: today,
        );
        expect(await repo.enterDue(DateTime(2027, 3, 1)), 3);
        final rows = await entered();
        expect(rows.map((t) => t.date), [
          '2026-12-31',
          '2027-01-31',
          '2027-02-28',
        ]);
        expect(rows.every((t) => !t.cleared && t.amount == -72000), isTrue);
        expect((await planned()).single.date, '2027-03-31');
        expect(await repo.undoable(), 'Saisie de 3 opérations planifiées');

        await repo.undo();
        expect(await entered(), isEmpty);
        expect((await planned()).single.date, '2026-12-31');
      },
    );

    test('one whose category was deleted is entered without it', () async {
      final group = await repo.createGroup('Logement', position: 0);
      final rent = await repo.createCategory(
        'Loyer',
        groupId: group,
        position: 0,
      );
      await repo.saveScheduled(
        TransactionInput(
          accountId: bank,
          date: '2027-01-05',
          amount: -72000,
          payee: 'Propriétaire',
          categoryId: rent,
        ),
        every: Repeat.month,
        today: today,
      );
      final data = await repo.watch().first;
      await repo.deleteCategory(
        data.categories.singleWhere((c) => c.id == rent),
      );

      await repo.enterDue(DateTime(2027, 1, 5));
      expect((await entered()).single.categoryId, isNull);
      await repo.enterScheduled(await planned(), today: today);
      expect((await entered()).map((t) => t.categoryId), [null, null]);
    });

    test(
      'one split with a category deleted since is entered to be filed',
      () async {
        final group = await repo.createGroup('Logement', position: 0);
        final rent = await repo.createCategory(
          'Loyer',
          groupId: group,
          position: 0,
        );
        final charges = await repo.createCategory(
          'Charges',
          groupId: group,
          position: 1,
        );
        await repo.saveScheduled(
          TransactionInput(
            accountId: bank,
            date: '2027-01-05',
            amount: -80000,
            payee: 'Propriétaire',
            split: [
              (categoryId: rent, amount: -72000),
              (categoryId: charges, amount: -8000),
            ],
          ),
          every: Repeat.month,
          today: today,
        );
        final data = await repo.watch().first;
        await repo.deleteCategory(
          data.categories.singleWhere((c) => c.id == charges),
        );

        await repo.enterDue(DateTime(2027, 1, 5));
        final first = (await entered()).single;
        expect(first.split, isNull);
        expect(first.categoryId, isNull);
        expect(first.amount, -80000);
        await repo.enterScheduled(await planned(), today: today);
        expect([for (final t in await entered()) t.split], [null, null]);
        expect(uncategorized(await repo.watch().first), hasLength(2));
      },
    );

    test('an occurrence entered twice is one transaction', () async {
      await repo.saveScheduled(input('2027-01-05'), today: today);
      final stale = (await planned()).single;
      await repo.enterDue(DateTime(2027, 1, 5));
      // As a device that had not seen it entered yet would.
      await repo.enterScheduled([stale], today: today);
      expect((await entered()).length, 1);
    });

    test('one saved with a past date is entered at once', () async {
      await repo.saveScheduled(
        input('2026-12-20', payee: 'Salle de sport', amount: -2990),
        every: Repeat.week,
        today: today,
      );
      expect((await entered()).single.date, '2026-12-20');
      expect((await planned()).single.date, '2026-12-27');

      await repo.undo();
      expect(await entered(), isEmpty);
      expect(await planned(), isEmpty);
    });

    test('entering now dates it today; a one-off then goes away', () async {
      await repo.saveScheduled(
        input('2026-12-28', payee: 'ACME SAS', amount: 295000),
        every: Repeat.month,
        today: today,
      );
      await repo.saveScheduled(input('2027-01-02'), today: today);
      final both = await planned();
      await repo.enterScheduled(both, today: today);
      final rows = await entered();
      expect(rows.map((t) => (t.date, t.amount)), [
        ('2026-12-20', 295000),
        ('2026-12-20', -72000),
      ]);
      final left = (await planned()).single;
      expect((left.payee, left.date), ('ACME SAS', '2027-01-28'));
      expect(await repo.undoable(), 'Saisie de 2 opérations planifiées');

      await repo.undo();
      expect(await entered(), isEmpty);
      expect((await planned()).length, 2);
    });

    test('skipping moves on without entering', () async {
      await repo.saveScheduled(
        input('2027-04-14', payee: 'Assurance moto', amount: -48000),
        every: Repeat.year,
        today: today,
      );
      await repo.skipScheduled(await planned());
      expect(await entered(), isEmpty);
      expect((await planned()).single.date, '2028-04-14');
      expect(await repo.undoable(), 'Échéance passée de Assurance moto');
    });

    test('a transfer is entered as two halves', () async {
      await repo.saveScheduled(
        input('2027-01-06', payee: 'Épargne', amount: -20000, to: savings),
        every: Repeat.month,
        today: today,
      );
      await repo.enterDue(DateTime(2027, 1, 6));
      final halves = await entered();
      expect(halves.map((t) => (t.accountId, t.amount)).toSet(), {
        (bank, -20000),
        (savings, 20000),
      });
      expect(halves.first.transferId, halves.last.id);
    });

    test('a change journals only what changed and keeps the day', () async {
      await repo.saveScheduled(
        input('2027-01-31'),
        every: Repeat.month,
        today: today,
      );
      await repo.skipScheduled(await planned());
      final feb = (await planned()).single;
      expect((feb.date, feb.day), ('2027-02-28', 31));
      final before = (await db.select(db.ops).get()).length;
      await repo.saveScheduled(
        input('2027-02-28', amount: -75000),
        every: Repeat.month,
        existing: feb,
        today: today,
      );
      expect((await db.select(db.ops).get()).length, before + 1);
      final changed = (await planned()).single;
      expect((changed.amount, changed.day), (-75000, 31));
      expect(await repo.undoable(), 'Modification de Propriétaire (planifiée)');
    });

    test('deleting it, or its account, stops it', () async {
      await repo.saveScheduled(input('2027-01-05'), today: today);
      await repo.deleteScheduled((await planned()).single);
      expect(await planned(), isEmpty);
      await repo.undo();

      await repo.saveScheduled(
        input('2027-01-06', amount: -20000, to: savings),
        today: today,
      );
      final accounts = await db.select(db.accounts).get();
      await repo.deleteAccount(accounts.singleWhere((a) => a.id == savings));
      expect((await planned()).single.transferAccountId, isNull);
    });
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
