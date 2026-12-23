import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/app/backup.dart';
import 'package:pecule/app/preferences.dart';
import 'package:pecule/app/providers.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/budget/payees.dart';
import 'package:pecule/budget/schedule.dart';
import 'package:pecule/budget/settings.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/core/month.dart';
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
  late String groceries;
  late String eating;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = BudgetRepository(db, await Journal.open(db));
    bank = await repo.createAccount('Compte courant', kind: 'cash');
    final daily = await repo.createGroup('Quotidien', position: 0);
    groceries = await repo.createCategory(
      'Courses',
      groupId: daily,
      position: 0,
    );
    eating = await repo.createCategory(
      'Restaurants',
      groupId: daily,
      position: 1,
    );
  });

  tearDown(() => db.close());

  Future<BudgetData> data() => repo.watch().first;

  Future<PayeeEntry> payee(String name) async =>
      payeeList(await data()).singleWhere((p) => p.name == name);

  Future<String> spend(
    String payee, {
    int amount = -1000,
    String label = '',
    String? category,
    bool pending = false,
  }) => repo.saveTransaction(
    TransactionInput(
      accountId: bank,
      date: '2026-12-15',
      amount: amount,
      payee: payee,
      categoryId: category,
      pending: pending,
      bankLabel: label,
    ),
  );

  Future<TransactionRow> transaction(String id) async =>
      (await data()).transactions.singleWhere((t) => t.id == id);

  RuleDraft draft(
    String pattern, {
    RuleKind kind = RuleKind.contains,
    String? accountId,
    int? min,
    int? max,
  }) => (
    kind: kind,
    pattern: pattern,
    accountId: accountId,
    amountMin: min,
    amountMax: max,
  );

  /// Gives the payee [name] the [category] and a rule on [text].
  Future<void> rule(String name, String? category, String text) async {
    await repo.savePayeeRule(
      payeeList(await data()).where((p) => p.name == name).firstOrNull ??
          PayeeEntry(name),
      draft(text),
    );
    await repo.setPayeeCategory(await payee(name), category);
  }

  List<String> patterns(PayeeEntry p) => [for (final r in p.rules) r.pattern];

  group('payees', () {
    test(
      'are the names on transactions, transfers and openings aside',
      () async {
        final savings = await repo.createAccount(
          'Livret',
          kind: 'cash',
          balance: 1000,
          today: DateTime(2026, 12, 1),
        );
        await spend('Lidl');
        await spend('Lidl');
        await spend('EDF');
        await repo.saveTransaction(
          TransactionInput(
            accountId: bank,
            date: '2026-12-15',
            amount: -500,
            payee: 'Virement',
            transferAccountId: savings,
          ),
        );
        await repo.setPayeeSuggested(const PayeeEntry('Boulangerie'), false);

        final list = payeeList(await data());
        expect(
          [for (final p in list) (p.name, p.count)],
          [('Boulangerie', 0), ('EDF', 1), ('Lidl', 2)],
        );
        expect(list.first.suggest, isFalse);
      },
    );

    test('count the bank lines held as likely repeats', () async {
      await spend('Boulangerie', amount: -480);
      await spend(
        'Boulangerie',
        amount: -480,
        label: 'CB BOULANGERIE',
        pending: true,
      );
      expect((await data()).duplicates, hasLength(1));

      // A rename or a deletion reaches both lines: so does the count.
      expect((await payee('Boulangerie')).count, 2);
    });

    test('a rule files the waiting lines it catches, in one action', () async {
      // Distinct amounts: a bank line next to an equal entry would be
      // taken for its duplicate.
      final waiting = await spend(
        'CB CARREFOUR CITY TOULOUSE',
        amount: -1100,
        label: 'CB CARREFOUR CITY TOULOUSE',
        pending: true,
      );
      final filed = await spend(
        'Carrefour',
        amount: -1200,
        label: 'CB CARREFOUR CITY',
        category: eating,
        pending: true,
      );
      final approved = await spend(
        'Carrefour',
        amount: -1300,
        label: 'CB CARREFOUR CITY',
      );
      await spend('Carrefour City');

      await repo.setPayeeCategory(await payee('Carrefour City'), groceries);
      await repo.savePayeeRule(
        await payee('Carrefour City'),
        draft(' carrefour city '),
      );

      final entry = await payee('Carrefour City');
      expect(entry.categoryId, groceries);
      expect(patterns(entry), ['carrefour city']);
      final caught = await transaction(waiting);
      expect((caught.payee, caught.categoryId), ('Carrefour City', groceries));
      // A line already filed, or approved, is left as it is.
      expect((await transaction(filed)).categoryId, eating);
      expect((await transaction(approved)).categoryId, isNull);
      expect(await repo.undoable(), 'Règle de Carrefour City');

      await repo.undo();
      expect((await payee('Carrefour City')).rules, isEmpty);
      final back = await transaction(waiting);
      expect(
        (back.payee, back.categoryId),
        ('CB CARREFOUR CITY TOULOUSE', null),
      );
    });

    PayeeRuleRow row(
      String payee,
      String pattern, {
      RuleKind kind = RuleKind.contains,
      String? accountId,
      int? min,
      int? max,
      bool deleted = false,
    }) => PayeeRuleRow(
      id: '$payee:$pattern',
      payeeId: payee,
      kind: kind.name,
      pattern: pattern,
      accountId: accountId,
      amountMin: min,
      amountMax: max,
      deleted: deleted,
    );

    test('each kind of rule reads the label its way, whatever its case', () {
      bool catches(RuleKind kind, String pattern, String label) =>
          ruleMatches(row('p', pattern, kind: kind), label);
      expect(
        catches(RuleKind.contains, 'carrefour', 'CB CARREFOUR 14/12'),
        isTrue,
      );
      expect(
        catches(RuleKind.startsWith, 'cb carrefour', 'CB CARREFOUR 14/12'),
        isTrue,
      );
      expect(
        catches(RuleKind.startsWith, 'carrefour', 'CB CARREFOUR 14/12'),
        isFalse,
      );
      expect(
        catches(RuleKind.endsWith, '14/12', 'CB CARREFOUR 14/12 '),
        isTrue,
      );
      expect(catches(RuleKind.endsWith, 'CB', 'CB CARREFOUR 14/12'), isFalse);
      expect(catches(RuleKind.equals, 'vir sepa cec', ' VIR SEPA CEC'), isTrue);
      expect(catches(RuleKind.equals, 'VIR SEPA', 'VIR SEPA CEC'), isFalse);
      expect(
        catches(RuleKind.regex, r'^cb carre\w+ \d+/12$', 'CB CARREFOUR 14/12'),
        isTrue,
      );
      expect(
        catches(RuleKind.regex, r'^carrefour', 'CB CARREFOUR 14/12'),
        isFalse,
      );
      // An expression that does not read catches nothing, and is refused.
      expect(catches(RuleKind.regex, '(', 'CB ('), isFalse);
      expect(validPattern(RuleKind.regex, '('), isFalse);
      expect(validPattern(RuleKind.contains, '('), isTrue);
      expect(validPattern(RuleKind.contains, '  '), isFalse);
    });

    test('a rule asks for its account and the size of the amount', () {
      final joint = row('p', 'CEC', accountId: 'joint', min: 10000, max: 20000);
      bool catches(int? amount, String account) => ruleMatches(
        joint,
        'VIR SEPA CEC',
        amount: amount,
        accountId: account,
      );
      expect(catches(15000, 'joint'), isTrue);
      expect(catches(-15000, 'joint'), isTrue);
      expect(catches(10000, 'joint'), isTrue);
      expect(catches(20000, 'joint'), isTrue);
      expect(catches(9999, 'joint'), isFalse);
      expect(catches(20001, 'joint'), isFalse);
      expect(catches(15000, 'current'), isFalse);
      expect(catches(null, 'joint'), isFalse);
      final atLeast = row('p', 'CEC', min: 5000);
      expect(ruleMatches(atLeast, 'VIR SEPA CEC', amount: -900000), isTrue);
      expect(ruleMatches(atLeast, 'VIR SEPA CEC', amount: 4999), isFalse);
    });

    test('the most precise rule wins', () {
      // Each list puts the winner last, so that the order alone cannot win.
      String? winner(List<PayeeRuleRow> rules) => ruleFor(
        'CB CARREFOUR CITY 14/12',
        rules,
        amount: -15000,
        accountId: 'joint',
      )?.payeeId;
      // More conditions first,
      expect(
        winner([
          row('Equals', 'CB CARREFOUR CITY 14/12', kind: RuleKind.equals),
          row('Big', 'CARREFOUR', min: 10000),
        ]),
        'Big',
      );
      expect(
        winner([
          row('Big', 'CARREFOUR', min: 10000),
          row('Joint big', 'CARREFOUR', accountId: 'joint', min: 10000),
        ]),
        'Joint big',
      );
      // then the kind that pins down more of the label,
      expect(
        winner([
          row('Regex', r'^CB CARREFOUR CITY \d+/\d+$', kind: RuleKind.regex),
          row('Contains', 'CARREFOUR'),
          row('Starts', 'CB', kind: RuleKind.startsWith),
          row('Equals', 'CB CARREFOUR CITY 14/12', kind: RuleKind.equals),
        ]),
        'Equals',
      );
      // then the longer text, whatever its case.
      expect(
        winner([
          row('Carrefour', 'carrefour'),
          row('Gone', 'CB CARREFOUR CITY', deleted: true),
          row('Empty', '  '),
          row('Carrefour City', 'carrefour city'),
        ]),
        'Carrefour City',
      );
      expect(ruleFor('CB LIDL', [row('Carrefour', 'carrefour')]), isNull);
    });

    test('a payee has as many rules as it needs', () async {
      await rule('Cécile', null, 'VIR SEPA CEC');
      await repo.savePayeeRule(
        await payee('Cécile'),
        draft('LANGLOIS C', kind: RuleKind.endsWith),
      );
      final first = (await payee('Cécile')).rules.first;
      await repo.savePayeeRule(
        await payee('Cécile'),
        draft('CEC', accountId: bank, min: 1000),
        held: first,
      );
      final before = await data();
      final rows = classifyLines(
        const [
          StatementLine(
            date: '2026-12-18',
            amount: 2500,
            label: 'VIR SEPA CEC',
          ),
          StatementLine(date: '2026-12-18', amount: 500, label: 'VIR SEPA CEC'),
          StatementLine(
            date: '2026-12-18',
            amount: 700,
            label: 'VIR M LANGLOIS C',
          ),
        ],
        bank,
        before.transactions,
        payees: before.payees,
        rules: before.payeeRules,
      );
      expect(
        [for (final r in rows) r.payee],
        ['Cécile', 'VIR SEPA CEC', 'Cécile'],
      );

      await repo.deletePayeeRule(
        await payee('Cécile'),
        (await payee('Cécile')).rules.last,
      );
      expect(patterns(await payee('Cécile')), ['CEC']);
      await repo.undo();
      expect(patterns(await payee('Cécile')), hasLength(2));
    });

    test('the single rule of a payee from schema 12 moves to a rule row, '
        'once and silently', () async {
      await db
          .into(db.payees)
          .insert(
            PayeesCompanion.insert(
              id: 'lidl',
              name: const Value('Lidl'),
              labelContains: const Value('LIDL'),
            ),
          );
      await db
          .into(db.payees)
          .insert(
            PayeesCompanion.insert(
              id: 'gone',
              name: const Value('Gone'),
              labelContains: const Value('GONE'),
              deleted: const Value(true),
            ),
          );
      final undoable = await repo.undoable();
      await repo.moveRules();
      await repo.moveRules();
      final after = await data();
      expect(
        [for (final r in after.payeeRules) (r.id, r.payeeId, r.pattern)],
        [('lidl-rule', 'lidl', 'LIDL')],
      );
      expect(
        after.payees.singleWhere((p) => p.id == 'lidl').labelContains,
        isNull,
      );
      expect(await repo.undoable(), undoable);
    });

    test('the app moves the rules of schema 12 when it opens', () async {
      await db
          .into(db.payees)
          .insert(
            PayeesCompanion.insert(
              id: 'lidl',
              name: const Value('Lidl'),
              labelContains: const Value('LIDL'),
            ),
          );
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);
      final opened = await container.read(repositoryProvider.future);
      final rules = (await opened.watch().first).payeeRules;
      expect(
        [for (final r in rules) (r.id, r.pattern)],
        [('lidl-rule', 'LIDL')],
      );
    });

    test(
      'undoing an action of schema 12 on a rule moves the rule along',
      () async {
        // The journal the action of schema 12 was recorded with.
        final old = await Journal.open(db);
        repo = BudgetRepository(db, old);
        await old.commit('Règle de Lidl', [
          const Change('payees', 'lidl', 'name', 'Lidl'),
          const Change('payees', 'lidl', 'deleted', false),
          const Change('payees', 'lidl', 'label_contains', 'LIDL'),
        ]);
        await repo.moveRules();
        expect(patterns(await payee('Lidl')), ['LIDL']);
        await repo.undo();
        expect((await data()).payeeRules.where((r) => !r.deleted), isEmpty);

        await old.commit('Règle de EDF', [
          const Change('payees', 'edf', 'name', 'EDF'),
          const Change('payees', 'edf', 'deleted', false),
          const Change('payees', 'edf', 'label_contains', 'EDF'),
        ]);
        await old.commit('Règle de EDF', [
          const Change('payees', 'edf', 'label_contains', null),
        ]);
        await repo.moveRules();
        expect(patterns(await payee('EDF')), isEmpty);
        await repo.undo();
        expect(patterns(await payee('EDF')), ['EDF']);
        expect(
          (await data()).payees.singleWhere((p) => p.id == 'edf').labelContains,
          isNull,
        );
      },
    );

    test('a rule files nothing into a deleted category', () async {
      await spend('Lidl', category: groceries);
      await repo.setPayeeCategory(await payee('Lidl'), groceries);
      await repo.deleteCategory(
        (await data()).categories.singleWhere((c) => c.id == groceries),
      );
      final line = await spend(
        'CB LIDL 14/12',
        amount: -1100,
        label: 'CB LIDL 14/12',
        pending: true,
      );
      await repo.savePayeeRule(await payee('Lidl'), draft('LIDL'));
      expect((await transaction(line)).categoryId, isNull);
    });

    test('a rule keeps the payee typed on a waiting line', () async {
      await rule('Carrefour', null, 'CARREFOUR');
      final typed = await spend(
        'Cécile',
        label: 'CB CARREFOUR 14/12',
        category: eating,
        pending: true,
      );
      final bare = await spend(
        'CB CARREFOUR 15/12',
        label: 'CB CARREFOUR 15/12',
        pending: true,
      );
      await repo.setPayeeCategory(await payee('Carrefour'), groceries);
      expect((await transaction(typed)).payee, 'Cécile');
      expect((await transaction(typed)).categoryId, eating);
      expect((await transaction(bare)).payee, 'Carrefour');
      expect((await transaction(bare)).categoryId, groceries);
    });

    test('deleting an account deletes the rules bound to it', () async {
      final savings = await repo.createAccount('Livret', kind: 'cash');
      await repo.savePayeeRule(
        const PayeeEntry('Lidl'),
        draft('LIDL', accountId: savings),
      );
      await repo.savePayeeRule(await payee('Lidl'), draft('LIDL MARKET'));
      await repo.deleteAccount(
        (await data()).accounts.singleWhere((a) => a.id == savings),
      );
      expect(patterns(await payee('Lidl')), ['LIDL MARKET']);
      await repo.undo();
      expect(
        patterns(await payee('Lidl')),
        unorderedEquals(['LIDL', 'LIDL MARKET']),
      );
    });

    test('a rename reaches transactions and scheduled ones', () async {
      final one = await spend('EDF');
      await repo.saveScheduled(
        TransactionInput(
          accountId: bank,
          date: '2027-01-05',
          amount: -6130,
          payee: 'EDF',
        ),
        every: Repeat.month,
        today: DateTime(2026, 12, 20),
      );
      await repo.setPayeeSuggested(await payee('EDF'), false);

      await repo.renamePayee(await payee('EDF'), 'Électricité de France');
      final after = await data();
      expect((await transaction(one)).payee, 'Électricité de France');
      expect(after.scheduled.single.payee, 'Électricité de France');
      expect(after.payees.single.name, 'Électricité de France');

      await repo.undo();
      expect((await transaction(one)).payee, 'EDF');
      expect((await data()).scheduled.single.payee, 'EDF');
    });

    test('a merge hands over transactions and the rule', () async {
      final a = await spend('Carrefour Market');
      final b = await spend('Carrefour');
      await rule('Carrefour Market', groceries, 'CARREFOUR MARKET');

      await repo.mergePayees([
        await payee('Carrefour Market'),
      ], await payee('Carrefour'));
      expect((await transaction(a)).payee, 'Carrefour');
      expect((await transaction(b)).payee, 'Carrefour');
      final kept = payeeList(await data());
      expect(kept.single.name, 'Carrefour');
      expect(patterns(kept.single), ['CARREFOUR MARKET']);
      expect(kept.single.categoryId, groceries);
      expect(
        await repo.undoable(),
        'Fusion de Carrefour Market avec Carrefour',
      );
    });

    test('a merge gathers the rules, the kept payee its category', () async {
      await spend('A');
      await spend('B');
      await rule('A', groceries, 'AAA');
      await rule('B', eating, 'BBB');
      await repo.mergePayees([await payee('A')], await payee('B'));
      final kept = payeeList(await data()).single;
      expect((kept.name, kept.categoryId), ('B', eating));
      expect(patterns(kept), unorderedEquals(['AAA', 'BBB']));
    });

    test('a deleted payee leaves its transactions without one', () async {
      final one = await spend('Steam', category: eating);
      await rule('Steam', eating, 'STEAM');
      await repo.deletePayee(await payee('Steam'));
      final t = await transaction(one);
      expect((t.payee, t.categoryId, t.amount), ('', eating, -1000));
      expect(payeeList(await data()), isEmpty);
      expect((await data()).payeeRules.every((r) => r.deleted), isTrue);
    });

    test('a rename to the name of another payee merges them', () async {
      final a = await spend('Lidl Toulouse');
      await spend('Lidl');
      await rule('Lidl Toulouse', eating, 'LIDL TOULOUSE');
      await rule('Lidl', groceries, 'LIDL');

      await repo.renamePayee(await payee('Lidl Toulouse'), 'Lidl');
      final kept = payeeList(await data()).single;
      expect((kept.name, kept.count, kept.categoryId), ('Lidl', 2, groceries));
      expect(patterns(kept), unorderedEquals(['LIDL', 'LIDL TOULOUSE']));
      expect((await transaction(a)).payee, 'Lidl');
      expect(await repo.undoable(), 'Fusion de Lidl Toulouse avec Lidl');

      await repo.undo();
      expect(payeeList(await data()), hasLength(2));
    });

    test('a deleted category is no longer a payee\'s default', () async {
      await spend('Lidl');
      await rule('Lidl', groceries, 'LIDL');
      final courses = (await data()).categories.singleWhere(
        (c) => c.id == groceries,
      );
      await repo.deleteCategory(courses);
      final after = await data();
      expect((await payee('Lidl')).categoryId, isNull);
      expect(payeeCategory(after, 'Lidl'), isNull);
      await repo.undo();
      expect((await payee('Lidl')).categoryId, groceries);
      expect(payeeCategory(await data(), 'Lidl'), groceries);
    });

    test('an import names and files the lines a rule catches', () async {
      await rule('Lidl', groceries, 'LIDL');
      final before = await data();
      final rows = classifyLines(
        const [
          StatementLine(
            date: '2026-12-18',
            amount: -2345,
            label: 'CB LIDL 18/12',
          ),
          StatementLine(date: '2026-12-18', amount: -500, label: 'CB MONOPRIX'),
        ],
        bank,
        before.transactions,
        payees: before.payees,
        rules: before.payeeRules,
      );
      expect([for (final r in rows) r.payee], ['Lidl', 'CB MONOPRIX']);
      await repo.importStatement(before.accounts.single, rows, pending: true);
      final lines = {for (final t in (await data()).transactions) t.payee: t};
      expect(lines['Lidl']!.categoryId, groceries);
      expect(lines['Lidl']!.pending, isTrue);
      expect(lines['CB MONOPRIX']!.categoryId, isNull);
    });
  });

  group('categories', () {
    test('are hidden, shown, moved and reordered', () async {
      final rows = (await data()).categories;
      final courses = rows.singleWhere((c) => c.id == groceries);
      await repo.setCategoryHidden(courses, true);
      expect(
        computeBudget(
          await data(),
          const Month(2026, 12),
        ).categories.map((l) => l.category.name),
        ['Restaurants'],
      );
      await repo.undo();

      final fun = await repo.createGroup('Loisirs', position: 1);
      final group = (await data()).groups.singleWhere((g) => g.id == fun);
      await repo.moveCategory(
        (await data()).categories.singleWhere((c) => c.id == eating),
        group,
      );
      final moved = (await data()).categories.singleWhere(
        (c) => c.id == eating,
      );
      expect((moved.groupId, moved.position), (fun, 0));

      final hobby = await repo.createCategory(
        'Passe-temps',
        groupId: fun,
        position: 1,
      );
      final inFun = (await data()).categories
          .where((c) => c.groupId == fun)
          .toList();
      await repo.reorderCategories([
        inFun.singleWhere((c) => c.id == hobby),
        inFun.singleWhere((c) => c.id == eating),
      ]);
      final positions = {
        for (final c in (await data()).categories) c.id: c.position,
      };
      expect((positions[hobby], positions[eating]), (0, 1));

      final groups = (await data()).groups;
      await repo.reorderGroups(groups.reversed.toList());
      expect(
        [
          for (final g
              in (await data()).groups
                ..sort((a, b) => a.position.compareTo(b.position)))
            g.name,
        ],
        ['Loisirs', 'Quotidien'],
      );
    });
  });

  group('settings', () {
    test('are read with their defaults and undone', () async {
      expect(readSettings((await data()).settings), (
        name: null,
        format: defaultMoneyFormat,
        weekStart: WeekStart.monday,
        monthStart: firstOfMonth,
      ));
      await repo.setSetting(SettingKey.name, 'Budget perso', label: 'Nom');
      await repo.setSetting(SettingKey.currency, 'chf', label: 'Devise');
      await repo.setSetting(SettingKey.numbers, 'english', label: 'Format');
      await repo.setSetting(SettingKey.weekStart, 'sunday', label: 'Semaine');
      await repo.setSetting(
        SettingKey.monthStart,
        monthStartValue((kind: MonthStartKind.payday, day: 25)),
        label: 'Mois',
      );
      expect(readSettings((await data()).settings), (
        name: 'Budget perso',
        format: (currency: Currency.chf, style: NumberStyle.english),
        weekStart: WeekStart.sunday,
        monthStart: (kind: MonthStartKind.payday, day: 25),
      ));
      await repo.undo();
      expect(readSettings((await data()).settings).monthStart, firstOfMonth);
    });

    test('a month start out of range falls back to the 1st', () async {
      for (final value in ['payday:29', 'other:1', 'first:12', 'x:5', '25']) {
        await repo.setSetting(SettingKey.monthStart, value, label: 'Mois');
        expect(
          readSettings((await data()).settings).monthStart,
          firstOfMonth,
          reason: value,
        );
      }
      expect(monthStartValue(firstOfMonth), isNull);
      expect(
        monthStartValue((kind: MonthStartKind.other, day: 10)),
        'other:10',
      );
    });

    test('device preferences stay in place and out of the journal', () async {
      await repo.setPreference('theme', 'dark');
      await repo.setPreference('lock_after', 'five');
      final prefs = Preferences(await repo.preferences());
      expect(
        (prefs.theme, prefs.lockAfter),
        (ThemeChoice.dark, LockAfter.five),
      );
      await repo.setPreference('theme', null);
      expect(Preferences(await repo.preferences()).theme, ThemeChoice.system);
      expect(await repo.undoable(), 'Nouvelle catégorie Restaurants');
    });
  });

  group('backups', () {
    test('a restore brings the budget back as it was, and is undone', () async {
      await spend('Lidl', category: groceries);
      await repo.setSetting(SettingKey.name, 'Avant', label: 'Nom');
      final copy = await repo.snapshot();

      final later = await spend('Fnac');
      await repo.setSetting(SettingKey.name, 'Après', label: 'Nom');
      await repo.deleteCategory(
        (await data()).categories.singleWhere((c) => c.id == eating),
      );
      await repo.assign(
        (await data()).categories.singleWhere((c) => c.id == groceries),
        const Month(2026, 12),
        5000,
      );

      await repo.restore(copy);
      final restored = await data();
      expect(readSettings(restored.settings).name, 'Avant');
      expect(
        restored.transactions.where((t) => !t.deleted).map((t) => t.payee),
        ['Lidl'],
      );
      expect(
        restored.categories.singleWhere((c) => c.id == eating).deleted,
        isFalse,
      );
      expect(restored.assignments.single.amount, 0);
      // Rows cannot go away: those born since are deleted, or brought back
      // to nothing when they cannot be.
      final now = (await repo.snapshot())['tables']! as Map;
      final then = copy['tables']! as Map;
      for (final name in then.keys) {
        final kept = {for (final r in then[name] as List) (r as Map)['id']};
        final rows = (now[name] as List).cast<Map>();
        expect(
          [
            for (final r in rows)
              if (kept.contains(r['id'])) r,
          ],
          then[name],
          reason: name,
        );
        for (final r in rows.where((r) => !kept.contains(r['id']))) {
          expect(r['deleted'] ?? r['amount'] == 0, isTrue, reason: name);
        }
      }

      await repo.undo();
      final undone = await data();
      expect(readSettings(undone.settings).name, 'Après');
      expect(
        undone.transactions.singleWhere((t) => t.id == later).deleted,
        isFalse,
      );
    });

    // What each schema version brought, down to 6, the first that wrote
    // backups: a backup from before it holds none of it.
    const since = <int, Map<String, List<String>?>>{
      13: {'payee_rules': null},
      12: {
        'payees': ['from_label'],
      },
      11: {
        'transactions': ['bank_reference'],
      },
      10: {
        'transactions': ['split'],
        'scheduled_transactions': ['split', 'flag'],
      },
      9: {
        'accounts': ['pinned', 'closed_on', 'reconciled_on'],
        'transactions': ['reconciled', 'flag'],
      },
      8: {
        'categories': ['goal_repeat', 'goal_snoozed', 'note', 'account_id'],
        'month_notes': null,
      },
      7: {'bank_connections': null, 'bank_links': null},
    };

    /// [backup] as the app at schema [version] would have written it.
    Map<String, Object?> asWrittenBy(int version, Map<String, Object?> backup) {
      final tables = {...(backup['tables']! as Map).cast<String, List>()};
      for (final MapEntry(key: added, value: what) in since.entries) {
        if (added <= version) continue;
        for (final MapEntry(key: table, value: columns) in what.entries) {
          if (columns == null) {
            tables.remove(table);
            continue;
          }
          tables[table] = [
            for (final row in tables[table]!.cast<Map>())
              {...row}..removeWhere((k, _) => columns.contains(k)),
          ];
        }
      }
      return {...backup, 'version': 1, 'tables': tables};
    }

    test('the single rule of a payee in an older backup becomes a rule '
        'row', () async {
      await spend('Lidl');
      await repo.setPayeeCategory(await payee('Lidl'), groceries);
      final id = (await payee('Lidl')).row!.id;
      final copy = asWrittenBy(12, await repo.snapshot());
      final tables = copy['tables']! as Map;
      tables['payees'] = [
        for (final r in (tables['payees']! as List).cast<Map>())
          {...r, 'label_contains': ' LIDL '},
      ];

      await repo.restore(copy);
      final restored = await data();
      expect(restored.payees.single.labelContains, isNull);
      final rule = restored.payeeRules.single;
      expect(
        (rule.id, rule.payeeId, rule.kind, rule.pattern, rule.deleted),
        ('$id-rule', id, 'contains', 'LIDL', false),
      );
      expect(await repo.undoable(), 'Restauration d’une sauvegarde');
    });

    for (var version = 6; version <= 10; version++) {
      test('a backup written at schema $version is restored', () async {
        final today = DateTime(2026, 12, 20);
        final lidl = await spend('Lidl', category: groceries);
        await repo.setSetting(SettingKey.name, 'Avant', label: 'Nom');
        final copy = asWrittenBy(version, await repo.snapshot());

        // What came since, in the columns the old backup does not name.
        await repo.setFlag([await transaction(lidl)], 'red');
        final account = (await data()).accounts.single;
        await repo.setPinned(account, true);
        final category = (await data()).categories.firstWhere(
          (c) => c.id == groceries,
        );
        await repo.setCategoryNote(category, 'Note');
        await repo.setMonthNote(const Month(2026, 12), 'Mois', label: 'Note');
        await spend('Fnac', category: eating);
        await repo.createAccount(
          'Livret',
          kind: 'cash',
          balance: 1000,
          today: today,
        );

        await repo.restore(copy);
        final restored = await data();
        expect(readSettings(restored.settings).name, 'Avant');
        expect(
          restored.transactions.where((t) => !t.deleted).map((t) => t.payee),
          ['Lidl'],
        );
        final kept = restored.transactions.singleWhere((t) => t.id == lidl);
        expect(kept.categoryId, groceries);
        expect(restored.accounts.where((a) => !a.deleted).map((a) => a.name), [
          'Compte courant',
        ]);
        if (version < 9) {
          expect(kept.flag, isNull);
          expect(
            restored.accounts.singleWhere((a) => a.id == account.id).pinned,
            isFalse,
          );
        }
        if (version < 8) {
          expect(
            restored.categories.singleWhere((c) => c.id == groceries).note,
            isNull,
          );
          expect(restored.monthNotes.where((n) => n.note != null), isEmpty);
        }

        // The same file, on a device that never held this budget.
        driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
        final other = AppDatabase(NativeDatabase.memory());
        addTearDown(other.close);
        final fresh = BudgetRepository(other, await Journal.open(other));
        await fresh.restore(copy);
        final there = await fresh.watch().first;
        expect(there.transactions.single.payee, 'Lidl');
        expect(there.accounts.single.pinned, isFalse);
      });
    }

    test('a file that is not a backup is refused', () async {
      expect(
        () => repo.restore({'format': 'autre chose'}),
        throwsFormatException,
      );
    });

    test('erasing the budget keeps the device and its preferences', () async {
      await repo.finishSetup(const []);
      await repo.setPreference('theme', 'dark');
      await repo.eraseBudget();
      final empty = await data();
      expect(empty.accounts, isEmpty);
      expect(empty.categories, isEmpty);
      expect(await repo.undoable(), isNull);
      expect(await repo.needsSetup(), isTrue);
      expect(Preferences(await repo.preferences()).theme, ThemeChoice.dark);
      expect(await db.select(db.ops).get(), isEmpty);
      expect(
        (await db.select(db.meta).get()).map((m) => m.key),
        containsAll(['node', 'pref.theme']),
      );
    });

    test('only the newest copies are kept', () async {
      final dir = await Directory.systemTemp.createTemp('pecule-backups');
      addTearDown(() => dir.delete(recursive: true));
      for (var day = 1; day <= keptBackups + 2; day++) {
        await writeBackup(repo, dir, DateTime(2026, 12, day, 4));
      }
      final kept = await listBackups(dir);
      expect(kept, hasLength(keptBackups));
      expect(kept.first.path, endsWith('pecule-2026-12-16-040000.json'));
      expect(kept.last.path, endsWith('pecule-2026-12-03-040000.json'));
    });

    test('a copy falls due after a day, a week or a month', () {
      final last = DateTime(2026, 1, 31, 4);
      expect(backupDue(null, BackupEvery.day, last), isTrue);
      expect(
        backupDue(last, BackupEvery.day, DateTime(2026, 1, 31, 23)),
        isFalse,
      );
      expect(backupDue(last, BackupEvery.day, DateTime(2026, 2, 1)), isTrue);
      expect(backupDue(last, BackupEvery.week, DateTime(2026, 2, 6)), isFalse);
      expect(backupDue(last, BackupEvery.week, DateTime(2026, 2, 7)), isTrue);
      expect(backupDue(last, BackupEvery.month, DateTime(2026, 3, 2)), isFalse);
      expect(backupDue(last, BackupEvery.month, DateTime(2026, 3, 3)), isTrue);
    });

    test('a lock code is stored salted, never as is', () {
      final digest = lockDigest('1234', 'sel');
      expect(digest, isNot(contains('1234')));
      expect(digest, lockDigest('1234', 'sel'));
      expect(digest, isNot(lockDigest('1234', 'poivre')));
      expect(digest, isNot(lockDigest('4321', 'sel')));
    });
  });
}
