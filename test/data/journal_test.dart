import 'package:budget_app/data/database.dart';
import 'package:budget_app/data/hlc.dart';
import 'package:budget_app/data/journal.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late Journal journal;
  var now = 1000;

  setUp(() async {
    now = 1000;
    db = AppDatabase(NativeDatabase.memory());
    journal = await Journal.open(db, now: () => now);
  });

  tearDown(() => db.close());

  Future<CategoryRow?> category(String id) {
    return (db.select(
      db.categories,
    )..where((c) => c.id.equals(id))).getSingleOrNull();
  }

  test('a commit journals each field and projects the row', () async {
    await journal.commit('Nouvelle catégorie', const [
      Change('categories', 'c1', 'name', 'Courses'),
      Change('categories', 'c1', 'hidden', true),
      Change('categories', 'c1', 'goal_amount', 38000),
    ]);

    final row = (await category('c1'))!;
    expect((row.name, row.hidden, row.goalAmount), ('Courses', true, 38000));
    expect(await db.select(db.ops).get(), hasLength(3));
  });

  test('undo restores the previous values and can only run once', () async {
    await journal.commit('Créer', const [
      Change('categories', 'c1', 'deleted', false),
      Change('categories', 'c1', 'name', 'Courses'),
    ]);
    await journal.commit('Renommer', const [
      Change('categories', 'c1', 'name', 'Alimentation'),
    ]);

    expect(await journal.undoable(), 'Renommer');
    expect(await journal.undo(), isTrue);
    expect((await category('c1'))!.name, 'Courses');

    expect(await journal.undoable(), 'Créer');
    expect(await journal.undo(), isTrue);
    expect((await category('c1'))!.deleted, isTrue);
    expect(await journal.undo(), isFalse);
    expect(await db.select(db.ops).get(), hasLength(6));
  });

  test('undo survives reopening the journal', () async {
    await journal.commit('Créer', const [
      Change('categories', 'c1', 'name', 'Courses'),
    ]);
    await journal.commit('Renommer', const [
      Change('categories', 'c1', 'name', 'Alimentation'),
    ]);

    final reopened = await Journal.open(db, now: () => now);
    expect(await reopened.undo(), isTrue);
    expect((await category('c1'))!.name, 'Courses');
  });

  test('merge keeps the newest operation per field in any order', () async {
    Op remote(int millis, String field, String value) => Op(
      id: Hlc(millis, field.length, 'other').pack(),
      batch: 'b',
      entity: 'categories',
      row: 'c1',
      field: field,
      value: value,
    );

    await journal.merge([remote(5000, 'name', '"Récent"')]);
    await journal.merge([
      remote(4000, 'name', '"Ancien"'),
      remote(4000, 'position', '3'),
    ]);
    await journal.merge([remote(5000, 'name', '"Récent"')]);

    final row = (await category('c1'))!;
    expect((row.name, row.position), ('Récent', 3));
    expect(await db.select(db.ops).get(), hasLength(3));
  });

  test('a local change made after a merge wins over it', () async {
    await journal.merge([
      Op(
        id: Hlc(9000, 0, 'other').pack(),
        batch: 'b',
        entity: 'categories',
        row: 'c1',
        field: 'name',
        value: '"Distant"',
      ),
    ]);
    await journal.commit('Renommer', const [
      Change('categories', 'c1', 'name', 'Local'),
    ]);

    final ops = await db.select(db.ops).get();
    final local = ops.firstWhere((o) => o.value == '"Local"');
    expect(local.id.compareTo(Hlc(9000, 0, 'other').pack()), greaterThan(0));
    expect((await category('c1'))!.name, 'Local');
  });

  test('refuses tables and columns outside the synced schema', () async {
    expect(
      () => journal.commit('x', const [Change('meta', 'node', 'value', 'x')]),
      throwsArgumentError,
    );
    expect(
      () => journal.commit('x', const [Change('categories', 'c1', 'nope', 1)]),
      throwsArgumentError,
    );
    expect(
      () => journal.commit('x', const [Change('categories', 'c1', 'id', 'c2')]),
      throwsArgumentError,
    );
  });
}
