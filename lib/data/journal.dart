import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../l10n/l10n.dart';
import '../sync/sync_store.dart';
import 'database.dart';
import 'hlc.dart';

/// Sets one field of one row. [value] is a string, an int, a bool or null.
class Change {
  const Change(
    this.entity,
    this.row,
    this.field,
    this.value, {
    this.initial = false,
  });

  final String entity;
  final String row;
  final String field;
  final Object? value;

  /// Part of what a row starts with, which every device works out alike. When
  /// it creates the row here, any other write of the field wins over it, on
  /// any device and however old: made before the devices sync, this one knew
  /// nothing of what was done elsewhere of the same row.
  final bool initial;

  Change asInitial() => Change(entity, row, field, value, initial: true);
}

/// The only way to write synced data: every change is appended to the journal
/// and applied to its projection table in the same transaction.
class Journal {
  Journal._(this._db, this._now);

  static const _uuid = Uuid();
  static const _local = {'ops', 'batches', 'meta'};

  /// Starts the batch of an operation that is [Change.initial]: it has to
  /// travel with it, for every device to sort the operations alike.
  static const _initial = 'initial:';

  final AppDatabase _db;
  final int Function() _now;

  late final _tables = {for (final t in _db.allTables) t.actualTableName: t};

  static Future<Journal> open(AppDatabase db, {int Function()? now}) async {
    final journal = Journal._(
      db,
      now ?? () => DateTime.now().millisecondsSinceEpoch,
    );
    if (await journal._storedNode() == null) await journal.renewNode();
    return journal;
  }

  Future<String?> _storedNode() async => (await (_db.select(
    _db.meta,
  )..where((m) => m.key.equals('node'))).getSingleOrNull())?.value;

  /// The id this device writes its operations under.
  Future<String> node() async => (await _storedNode())!;

  /// Writes under a new id from now on. For a journal just emptied: under
  /// the old one, a device that still holds what was erased would take the
  /// next operations for ones it already has.
  Future<void> renewNode() => _db
      .into(_db.meta)
      .insertOnConflictUpdate(
        MetaCompanion.insert(key: 'node', value: _uuid.v4()),
      );

  /// The clock of the latest operation held, under this device's id. Read
  /// again by every write and never kept: another [Journal] may have written
  /// since, or the id changed.
  Future<Hlc> _clock() async {
    final found = await _db
        .customSelect(
          "SELECT (SELECT value FROM meta WHERE key = 'node') AS node, "
          '(SELECT max(id) FROM ops) AS last',
        )
        .getSingle();
    final node = found.read<String>('node');
    final last = found.readNullable<String>('last');
    if (last == null) return Hlc(0, 0, node);
    final seen = Hlc.parse(last);
    return Hlc(seen.millis, seen.counter, node);
  }

  /// Records one user action and returns its batch id.
  Future<String> commit(String label, List<Change> changes) {
    return _commit(label, changes, undoes: null);
  }

  /// Records [changes] the app makes on its own, which are no action of the
  /// user's. Like the operations merged from a paired device, they get no
  /// batch on this device: undo never offers to take them back. Their
  /// operations carry [batch], the same on every device, so that the journal
  /// tells which rows any device already changed that way once merged.
  Future<void> commitSilently(String batch, List<Change> changes) {
    return _commit(null, changes, undoes: null, batch: batch);
  }

  Future<String> _commit(
    String? label,
    List<Change> changes, {
    required String? undoes,
    String? batch,
  }) {
    return _db.transaction(() async {
      final batchId = batch ?? _uuid.v4();
      if (label != null) {
        await _db
            .into(_db.batches)
            .insert(
              BatchesCompanion.insert(
                id: batchId,
                label: label,
                undoes: Value(undoes),
              ),
            );
      }
      var clock = await _clock();
      final born = <(String, String)>{};
      for (final change in changes) {
        final table = _table(change.entity);
        final column = _column(table, change.field);
        if (await _ensureRow(table, change.row)) {
          born.add((change.entity, change.row));
        }
        // A row comes to life by setting `deleted` to false, so undoing its
        // creation has to set it back to true, not to the column default.
        final prev =
            change.field == 'deleted' &&
                born.contains((change.entity, change.row))
            ? true
            : await _read(table, column, change.row);
        clock = clock.send(_now());
        final initial =
            change.initial && born.contains((change.entity, change.row));
        await _db
            .into(_db.ops)
            .insert(
              OpsCompanion.insert(
                id: clock.pack(),
                batch: initial ? '$_initial$batchId' : batchId,
                entity: change.entity,
                row: change.row,
                field: change.field,
                value: jsonEncode(change.value),
                prev: Value(jsonEncode(prev)),
              ),
            );
        await _set(table, column, change.row, change.value);
      }
      return batchId;
    });
  }

  /// Applies operations received from a paired device. For each field the
  /// operation with the highest clock wins, whatever order they arrive in,
  /// those that are [Change.initial] coming after all the others.
  Future<void> merge(List<Op> remote) async {
    if (remote.isEmpty) return;
    await _db.transaction(() async {
      final held = await _heldAmong([for (final op in remote) op.id]);
      final fresh = <String, Op>{};
      // By row, in the order the rows are first written, then by field.
      final latest = <(String, String), Map<String, Op>>{};
      for (final op in remote) {
        Hlc.parse(op.id);
        if (held.contains(op.id) || fresh.containsKey(op.id)) continue;
        fresh[op.id] = op.copyWith(prev: const Value(null));
        final fields = latest.putIfAbsent((op.entity, op.row), () => {});
        final other = fields[op.field];
        if (other == null || _beats(op, other)) {
          fields[op.field] = op;
        }
      }
      if (fresh.isEmpty) return;
      await _db.batch((b) => b.insertAll(_db.ops, fresh.values));
      final beaten = await _beatenAmong([
        for (final fields in latest.values)
          for (final op in fields.values) op.id,
      ]);
      await _db.batch((b) {
        for (final MapEntry(key: (entity, row), value: fields)
            in latest.entries) {
          final table = _table(entity);
          final cells = <String, Object?>{};
          for (final op in fields.values) {
            final column = _column(table, op.field);
            if (!beaten.contains(op.id)) cells[column.name] = _cell(column, op);
          }
          _upsert(b, table, row, cells);
        }
      });
    });
  }

  static bool _beats(Op a, Op b) {
    final initial = a.batch.startsWith(_initial);
    return initial == b.batch.startsWith(_initial)
        ? a.id.compareTo(b.id) > 0
        : !initial;
  }

  /// [_beats] in SQL.
  static String _rank(String op) => '(${_isChange(op)}, $op.id)';
  static String _isChange(String op) =>
      "substr($op.batch, 1, ${_initial.length}) <> '$_initial'";

  /// Which of [ids] the journal holds.
  Future<Set<String>> _heldAmong(List<String> ids) async {
    final found = await _db
        .customSelect(
          'SELECT id FROM ops WHERE id IN (SELECT value FROM json_each(?))',
          variables: [Variable.withString(jsonEncode(ids))],
        )
        .get();
    return {for (final r in found) r.read<String>('id')};
  }

  /// Which of the operations [ids] another one on the same field beats.
  Future<Set<String>> _beatenAmong(List<String> ids) async {
    final found = await _db
        .customSelect(
          'SELECT o.id AS id FROM ops o '
          'WHERE o.id IN (SELECT value FROM json_each(?)) AND EXISTS ('
          'SELECT 1 FROM ops n WHERE n.entity = o.entity '
          'AND n."row" = o."row" AND n.field = o.field '
          'AND ${_rank('n')} > ${_rank('o')})',
          variables: [Variable.withString(jsonEncode(ids))],
        )
        .get();
    return {for (final r in found) r.read<String>('id')};
  }

  /// Gives [row] of [table] the values of [cells], by column, creating it
  /// first when it is new.
  static void _upsert(
    Batch batch,
    TableInfo table,
    String row,
    Map<String, Object?> cells,
  ) {
    final columns = ['id', for (final name in cells.keys) '"$name"'].join(', ');
    final marks = List.filled(cells.length + 1, '?').join(', ');
    final update = [for (final name in cells.keys) '"$name" = excluded."$name"']
        .join(', ');
    batch.customStatement(
      'INSERT INTO "${table.actualTableName}" ($columns) VALUES ($marks) '
      'ON CONFLICT (id) DO ${cells.isEmpty ? 'NOTHING' : 'UPDATE SET $update'}',
      [row, ...cells.values],
      [TableUpdate.onTable(table)],
    );
  }

  /// What [op] writes in [column]. SQLite would store a value of another type
  /// as it is, and every later read of the row would fail.
  static Object? _cell(GeneratedColumn column, Op op) {
    final value = jsonDecode(op.value);
    return switch ((column.type, value)) {
      (_, null) => null,
      (DriftSqlType.bool, final bool b) => b ? 1 : 0,
      (DriftSqlType.bool, 0 || 1) => value,
      (DriftSqlType.int, final int i) => i,
      (DriftSqlType.string, final String s) => s,
      _ => throw FormatException('not a value of ${column.name}', op.value),
    };
  }

  /// Which of the transactions [a] and [b] was deleted, or brought to life,
  /// last.
  Future<String> lastSet(String a, String b) => _pick([
    a,
    b,
  ], "field = 'deleted' ORDER BY ${_isChange('ops')} DESC, id DESC");

  /// Which of the transactions [a] and [b] was created first.
  Future<String> older(String a, String b) => _pick([a, b], '1 ORDER BY id');

  Future<String> _pick(List<String> rows, String how) async {
    final found = await _db
        .customSelect(
          "SELECT \"row\" AS r FROM ops WHERE entity = 'transactions' "
          'AND "row" IN (?, ?) AND $how LIMIT 1',
          variables: [for (final r in rows) Variable.withString(r)],
        )
        .getSingleOrNull();
    return found?.read<String>('r') ?? rows.first;
  }

  /// Whether transaction [row] ever was a transfer to [other].
  Future<bool> held(String row, String other) async =>
      await (_db.select(_db.ops)
            ..where(
              (o) =>
                  o.entity.equals('transactions') &
                  o.row.equals(row) &
                  o.field.equals('transfer_id') &
                  o.value.equals(jsonEncode(other)),
            )
            ..limit(1))
          .getSingleOrNull() !=
      null;

  static const _nodeFrom = Hlc.nodeOffset + 1;
  static const _nodeOf = 'substr(id, $_nodeFrom)';

  Future<VersionVector> vector() async {
    final found = await _db
        .customSelect(
          'SELECT $_nodeOf AS node, max(id) AS last FROM ops GROUP BY 1',
        )
        .get();
    return {
      for (final r in found) r.read<String>('node'): r.read<String>('last'),
    };
  }

  /// The first [limit] operations [known] does not cover, in the order of
  /// their clocks.
  Future<List<Op>> opsAfter(VersionVector known, {required int limit}) async {
    final (where, variables) = await _beyond(known);
    final found = await _db
        .customSelect(
          'SELECT * FROM ops WHERE $where ORDER BY id LIMIT ?',
          variables: [...variables, Variable.withInt(limit)],
        )
        .get();
    return [
      for (final r in found)
        _db.ops.map(r.data).copyWith(prev: const Value(null)),
    ];
  }

  Future<int> countAfter(VersionVector known) => _count('*', known);

  /// How many actions of a user the operations of [countAfter] make up.
  Future<int> batchesAfter(VersionVector known) =>
      _count("DISTINCT replace(batch, '$_initial', '')", known);

  Future<int> _count(String what, VersionVector known) async {
    final (where, variables) = await _beyond(known);
    final found = await _db
        .customSelect(
          'SELECT count($what) AS n FROM ops WHERE $where',
          variables: variables,
        )
        .getSingle();
    return found.read<int>('n');
  }

  /// The condition on the operations [known] does not cover.
  Future<(String, List<Variable>)> _beyond(VersionVector known) async {
    final missing = {
      for (final MapEntry(key: node, value: last) in (await vector()).entries)
        if (last.compareTo(known[node] ?? '') > 0) node: known[node] ?? '',
    };
    if (missing.isEmpty) return ('0', const <Variable>[]);
    // Implied by the rest, but this one lets the index skip what every
    // device already has.
    final from = missing.values.reduce((a, b) => a.compareTo(b) < 0 ? a : b);
    final cases = 'WHEN ? THEN id > ? ' * missing.length;
    return (
      'id > ? AND CASE $_nodeOf ${cases}ELSE 0 END',
      [
        Variable.withString(from),
        for (final MapEntry(:key, :value) in missing.entries) ...[
          Variable.withString(key),
          Variable.withString(value),
        ],
      ],
    );
  }

  /// The label of the action [undo] would revert, or null.
  Future<String?> undoable() async => (await _lastBatch())?.label;

  /// The rows of [entity] whose [field] the next [undo] would set back.
  Future<Set<String>> nextUndoRows(String entity, String field) async {
    final batch = await _lastBatch();
    if (batch == null) return const {};
    final ops =
        await (_db.select(_db.ops)..where(
              (o) =>
                  o.batch.isIn([batch.id, '$_initial${batch.id}']) &
                  o.entity.equals(entity) &
                  o.field.equals(field),
            ))
            .get();
    return {for (final o in ops) o.row};
  }

  /// Reverts the latest action of this device that is still standing, by
  /// journaling the opposite changes. A field another device changed since
  /// keeps what that device wrote, and one it had changed before, unknown to
  /// this device then, goes back to that. Returns false when there is none.
  Future<bool> undo() async {
    final batch = await _lastBatch();
    if (batch == null) return false;
    // Two devices often write the same value on their own, such as the
    // occurrence of a scheduled transaction: undoing it here must still do
    // something, so only a different value counts as another's change.
    final ops = await _db
        .customSelect(
          'SELECT o.*, EXISTS ('
          'SELECT 1 FROM ops n WHERE n.entity = o.entity '
          'AND n."row" = o."row" AND n.field = o.field '
          'AND ${_rank('n')} > ${_rank('o')} '
          'AND substr(n.id, $_nodeFrom) <> substr(o.id, $_nodeFrom) '
          'AND n.value <> o.value) AS overtaken, ('
          'SELECT CASE WHEN substr(p.id, $_nodeFrom) <> '
          'substr(o.id, $_nodeFrom) AND p.value <> o.value THEN p.value END '
          'FROM ops p WHERE p.entity = o.entity '
          'AND p."row" = o."row" AND p.field = o.field AND p.id < o.id '
          'ORDER BY ${_isChange('p')} DESC, p.id DESC LIMIT 1) AS elsewhere '
          'FROM ops o WHERE o.batch IN (?, ?) ORDER BY o.id DESC',
          variables: [
            Variable.withString(batch.id),
            Variable.withString('$_initial${batch.id}'),
          ],
        )
        .get();
    await _db.transaction(() async {
      await _commit(l10n.journalUndone(batch.label), [
        for (final r in ops)
          if (!r.read<bool>('overtaken'))
            Change(
              r.read('entity'),
              r.read('row'),
              r.read('field'),
              jsonDecode(
                r.readNullable('elsewhere') ?? r.readNullable('prev') ?? 'null',
              ),
            ),
      ], undoes: batch.id);
      await (_db.update(_db.batches)..where((b) => b.id.equals(batch.id)))
          .write(const BatchesCompanion(undone: Value(true)));
    });
    return true;
  }

  /// Reverts batch [id], which need not be the latest, with [changes]: the
  /// caller works them out from what the fields hold now, since restoring
  /// what they held before [id] would also wipe the actions taken since.
  /// The batch then counts as undone. A single action.
  Future<void> revert(String id, String label, List<Change> changes) {
    return _db.transaction(() async {
      await _commit(label, changes, undoes: id);
      await (_db.update(_db.batches)..where((b) => b.id.equals(id))).write(
        const BatchesCompanion(undone: Value(true)),
      );
    });
  }

  Future<BatchRow?> _lastBatch() {
    return (_db.select(_db.batches)
          ..where((b) => b.undoes.isNull() & b.undone.equals(false))
          ..orderBy([(b) => OrderingTerm.desc(b.rowId)])
          ..limit(1))
        .getSingleOrNull();
  }

  TableInfo _table(String entity) {
    if (_local.contains(entity)) {
      throw ArgumentError.value(entity, 'entity', 'not a synced table');
    }
    return _tables[entity] ??
        (throw ArgumentError.value(entity, 'entity', 'unknown table'));
  }

  GeneratedColumn _column(TableInfo table, String field) {
    final column = table.columnsByName[field];
    if (column == null || field == 'id') {
      throw ArgumentError.value(field, 'field', 'unknown column');
    }
    return column;
  }

  Future<Object?> _read(
    TableInfo table,
    GeneratedColumn column,
    String row,
  ) async {
    final found = await _db
        .customSelect(
          'SELECT "${column.name}" AS v FROM "${table.actualTableName}" WHERE id = ?',
          variables: [Variable.withString(row)],
        )
        .getSingleOrNull();
    final raw = found?.data['v'];
    if (raw != null && column.type == DriftSqlType.bool) return raw == 1;
    return raw;
  }

  /// Returns true when the row did not exist yet.
  Future<bool> _ensureRow(TableInfo table, String row) async {
    final name = table.actualTableName;
    final found = await _db
        .customSelect(
          'SELECT 1 FROM "$name" WHERE id = ?',
          variables: [Variable.withString(row)],
        )
        .getSingleOrNull();
    if (found != null) return false;
    await _db.customInsert(
      'INSERT INTO "$name" (id) VALUES (?)',
      variables: [Variable.withString(row)],
      updates: {table},
    );
    return true;
  }

  Future<void> _set(
    TableInfo table,
    GeneratedColumn column,
    String row,
    Object? value,
  ) async {
    await _db.customUpdate(
      'UPDATE "${table.actualTableName}" SET "${column.name}" = ? WHERE id = ?',
      variables: [Variable(value), Variable.withString(row)],
      updates: {table},
      updateKind: UpdateKind.update,
    );
  }
}
