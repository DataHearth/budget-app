import 'package:drift/drift.dart' show OrderingTerm, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/data/journal.dart';
import 'package:sqlite3/sqlite3.dart';

const _december = Month(2026, 12);

void main() {
  late AppDatabase db;
  late BudgetRepository repo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = BudgetRepository(db, await Journal.open(db));
  });

  tearDown(() => db.close());

  Future<List<CategoryRow>> categories() => (db.select(
    db.categories,
  )..orderBy([(c) => OrderingTerm.asc(c.position)])).get();

  Future<Map<String, int>> assigned(Month month) async => {
    for (final a in await db.select(db.assignments).get())
      if (a.categoryId != null && a.month == month.key) a.categoryId!: a.amount,
  };

  Future<(CategoryRow, CategoryRow, CategoryRow)> three() async {
    final group = await repo.createGroup('Quotidien', position: 0);
    for (final (i, name) in ['Courses', 'Loisirs', 'Cadeaux'].indexed) {
      await repo.createCategory(name, groupId: group, position: i);
    }
    final [a, b, c] = await categories();
    return (a, b, c);
  }

  group('assigning several categories', () {
    test('is one action, which leaves out what does not change', () async {
      final (food, fun, gifts) = await three();
      await repo.assign(food, _december, 30000);

      await repo.assignMany(_december, {
        food.id: 30000,
        fun.id: 5000,
        gifts.id: 2000,
      }, label: 'Attribution automatique');
      expect(await assigned(_december), {
        food.id: 30000,
        fun.id: 5000,
        gifts.id: 2000,
      });
      final batch = await (db.select(
        db.batches,
      )..where((b) => b.label.equals('Attribution automatique'))).getSingle();
      final ops = await (db.select(
        db.ops,
      )..where((o) => o.batch.equals(batch.id))).get();
      expect(ops.map((o) => o.row).toSet(), {
        '${fun.id}|2026-12',
        '${gifts.id}|2026-12',
      });

      expect(await repo.undoable(), 'Attribution automatique');
      await repo.undo();
      expect(await assigned(_december), {food.id: 30000});
    });

    test('changing nothing journals nothing', () async {
      final (food, _, _) = await three();
      await repo.assign(food, _december, 30000);
      await repo.assignMany(_december, {food.id: 30000}, label: 'Rien');
      expect(await repo.undoable(), 'Attribution à Courses');
    });

    test('a month is copied to the next, card payments left out', () async {
      final (food, fun, gifts) = await three();
      await repo.createAccount('Visa', kind: 'credit');
      final card = (await categories()).firstWhere((c) => c.accountId != null);
      await repo.assign(food, _december, 30000);
      await repo.assign(fun, _december, 5000);
      await repo.assign(card, _december, 1000);
      await repo.assign(gifts, _december.next, 9000);

      await repo.copyAssignments(_december, _december.next, label: 'Copie');
      expect(await assigned(_december.next), {
        food.id: 30000,
        fun.id: 5000,
        gifts.id: 0,
      });
      await repo.undo();
      expect(await assigned(_december.next), {gifts.id: 9000});
    });
  });

  group('moves of money', () {
    test('are listed latest first, and each is given back alone', () async {
      final (food, fun, gifts) = await three();
      await repo.assign(food, _december, 30000);
      await repo.moveMoney(_december, from: food, to: fun, amount: 4000);
      await repo.moveMoney(_december, from: fun, amount: 1000);
      await repo.assignMany(_december, {
        food.id: 1,
        gifts.id: 2,
      }, label: 'Plusieurs');
      await repo.assign(gifts, _december.next, 2000);

      final moves = await repo.moves(_december);
      expect(
        [for (final m in moves) (m.from, m.to, m.amount)],
        [(fun.id, null, 1000), (food.id, fun.id, 4000), (null, food.id, 30000)],
      );
      expect(moves[1].label, 'Déplacement vers Loisirs');
      expect(
        moves[1].at.difference(DateTime.now()).inMinutes.abs(),
        lessThan(5),
      );

      // Given back from what the categories hold now, the later actions
      // stay.
      await repo.revertMove(moves[1]);
      expect(await assigned(_december), {
        food.id: 4001,
        fun.id: -1000,
        gifts.id: 2,
      });
      expect(
        [for (final m in await repo.moves(_december)) m.amount],
        [1000, 30000],
      );
      expect(await repo.undoable(), 'Attribution à Cadeaux');
    });

    test('an undone action is no longer listed', () async {
      final (food, fun, _) = await three();
      await repo.moveMoney(_december, from: food, to: fun, amount: 4000);
      await repo.undo();
      expect(await repo.moves(_december), isEmpty);
    });
  });

  test('notes of a category and of a month are kept', () async {
    final (food, _, _) = await three();
    await repo.setCategoryNote(food, 'Marché le samedi');
    await repo.setMonthNote(_december, 'Prime', label: 'Note de décembre');
    var data = await repo.load();
    expect(data.categories.first.note, 'Marché le samedi');
    expect(data.monthNotes.single.note, 'Prime');

    await repo.setCategoryNote(data.categories.first, '  ');
    await repo.setMonthNote(_december, 'Prime', label: 'Rien');
    expect(await repo.undoable(), 'Note de Courses');
    data = await repo.load();
    expect(data.categories.first.note, isNull);
  });

  group('card payment categories', () {
    test('come with a credit account, in a group of their own', () async {
      await repo.createGroup('Quotidien', position: 0);
      await repo.createAccount('Courant', kind: 'cash');
      await repo.createAccount('Visa', kind: 'credit');
      await repo.createAccount('Amex', kind: 'credit');

      final data = await repo.load();
      final cards = data.categories.where((c) => c.accountId != null).toList();
      expect(cards.map((c) => c.name), ['Visa', 'Amex']);
      expect(cards.map((c) => c.position), [0, 1]);
      final group = data.groups.firstWhere((g) => g.id == cards.first.groupId);
      expect(group.name, cardGroupName);
      expect(group.position, 1);
      expect(cards.last.groupId, group.id);
      expect(
        cards.first.id,
        BudgetRepository.cardCategoryId(cards.first.accountId!),
      );

      // One action with the account: undoing it takes both away.
      await repo.undo();
      expect(
        (await repo.load()).categories
            .where((c) => !c.deleted)
            .map((c) => c.name),
        ['Visa'],
      );
    });

    test('go with their account when it is deleted', () async {
      await repo.createAccount('Visa', kind: 'credit');
      final data = await repo.load();
      await repo.deleteAccount(data.accounts.single);
      expect((await repo.load()).categories.single.deleted, isTrue);
    });

    test(
      'follow the name of their account, unless they have their own',
      () async {
        await repo.createAccount('4970XXXX1234', kind: 'credit');
        await repo.renameAccount((await repo.load()).accounts.single, 'Visa');
        var data = await repo.load();
        expect(data.accounts.single.name, 'Visa');
        expect(data.categories.single.name, 'Visa');

        await repo.undo();
        data = await repo.load();
        expect(data.accounts.single.name, '4970XXXX1234');
        expect(data.categories.single.name, '4970XXXX1234');

        await repo.renameCategory(data.categories.single, 'Facture');
        await repo.renameAccount(data.accounts.single, 'Visa');
        data = await repo.load();
        expect(data.accounts.single.name, 'Visa');
        expect(data.categories.single.name, 'Facture');
      },
    );

    test('are given to the credit accounts that lack one', () async {
      await repo.createAccount('Visa', kind: 'credit');
      final card = (await repo.load()).categories.single;
      await repo.deleteCategory(card);
      expect(await repo.ensureCardCategories(), 1);
      expect(await repo.ensureCardCategories(), 0);
      final data = await repo.load();
      expect(data.categories.single.id, card.id);
      expect(data.categories.single.deleted, isFalse);
    });
  });

  test('a database from before notes and card payments is upgraded', () async {
    final raw = sqlite3.openInMemory();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final before = AppDatabase(
      NativeDatabase.opened(raw, closeUnderlyingOnClose: false),
    );
    final beforeRepo = BudgetRepository(before, await Journal.open(before));
    final group = await beforeRepo.createGroup('Quotidien', position: 0);
    await beforeRepo.createCategory('Courses', groupId: group, position: 0);
    await before.close();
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
      ..execute('ALTER TABLE transactions DROP COLUMN flag')
      ..execute('DROP TABLE payee_rules')
      ..execute('ALTER TABLE payees DROP COLUMN from_label')
      ..execute('ALTER TABLE transactions DROP COLUMN split')
      ..execute('ALTER TABLE transactions DROP COLUMN bank_reference')
      ..execute('ALTER TABLE scheduled_transactions DROP COLUMN split')
      ..execute('ALTER TABLE scheduled_transactions DROP COLUMN flag')
      ..execute('ALTER TABLE categories DROP COLUMN goal_repeat')
      ..execute('ALTER TABLE categories DROP COLUMN goal_snoozed')
      ..execute('ALTER TABLE categories DROP COLUMN note')
      ..execute('ALTER TABLE categories DROP COLUMN account_id')
      ..execute('DROP TABLE month_notes')
      ..execute('PRAGMA user_version = 7');

    final old = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(old.close);
    final oldRepo = BudgetRepository(old, await Journal.open(old));
    final category = (await oldRepo.load()).categories.single;
    expect(category.goalRepeat, isFalse);
    expect(category.note, isNull);
    await oldRepo.setCategoryNote(category, 'Marché');
    await oldRepo.setMonthNote(_december, 'Prime', label: 'Note');
    await oldRepo.createAccount('Visa', kind: 'credit');
    final data = await oldRepo.load();
    expect(data.categories.first.note, 'Marché');
    expect(data.monthNotes.single.note, 'Prime');
    expect(data.categories.where((c) => c.accountId != null), hasLength(1));
    expect(raw.select('PRAGMA user_version').single.values.single, 15);
  });
}
