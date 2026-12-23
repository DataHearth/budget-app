import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'database.dart';
import 'hlc.dart';

/// Sets one field of one row. [value] is a string, an int, a bool or null.
class Change {
  const Change(this.entity, this.row, this.field, this.value);

  final String entity;
  final String row;
  final String field;
  final Object? value;
}

/// The only way to write synced data: every change is appended to the journal
/// and applied to its projection table in the same transaction.
class Journal {
  Journal._(this._db, this._clock, this._now);

  static const _uuid = Uuid();
  static const _local = {'ops', 'batches', 'meta'};

  final AppDatabase _db;
  final int Function() _now;
  Hlc _clock;

  static Future<Journal> open(AppDatabase db, {int Function()? now}) async {
    final clock = now ?? () => DateTime.now().millisecondsSinceEpoch;
    final node = await _nodeId(db);
    final last =
        await (db.select(db.ops)
              ..orderBy([(o) => OrderingTerm.desc(o.id)])
              ..limit(1))
            .getSingleOrNull();
    final seen = last == null ? Hlc(0, 0, node) : Hlc.parse(last.id);
    return Journal._(db, Hlc(seen.millis, seen.counter, node), clock);
  }

  static Future<String> _nodeId(AppDatabase db) async {
    final stored = await (db.select(
      db.meta,
    )..where((m) => m.key.equals('node'))).getSingleOrNull();
    if (stored != null) return stored.value;
    final node = _uuid.v4();
    await db
        .into(db.meta)
        .insert(MetaCompanion.insert(key: 'node', value: node));
    return node;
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
        _clock = _clock.send(_now());
        await _db
            .into(_db.ops)
            .insert(
              OpsCompanion.insert(
                id: _clock.pack(),
                batch: batchId,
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
  /// operation with the highest clock wins, whatever order they arrive in.
  Future<void> merge(List<Op> remote) {
    return _db.transaction(() async {
      for (final op in remote) {
        _clock = _clock.receive(Hlc.parse(op.id), _now());
        final known = await (_db.select(
          _db.ops,
        )..where((o) => o.id.equals(op.id))).getSingleOrNull();
        if (known != null) continue;
        await _db.into(_db.ops).insert(op.copyWith(prev: const Value(null)));
        final table = _table(op.entity);
        final column = _column(table, op.field);
        await _ensureRow(table, op.row);
        final newer =
            await (_db.select(_db.ops)
                  ..where(
                    (o) =>
                        o.entity.equals(op.entity) &
                        o.row.equals(op.row) &
                        o.field.equals(op.field) &
                        o.id.isBiggerThanValue(op.id),
                  )
                  ..limit(1))
                .getSingleOrNull();
        if (newer == null) {
          await _set(table, column, op.row, jsonDecode(op.value));
        }
      }
    });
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
                  o.batch.equals(batch.id) &
                  o.entity.equals(entity) &
                  o.field.equals(field),
            ))
            .get();
    return {for (final o in ops) o.row};
  }

  /// Reverts the latest action of this device that is still standing, by
  /// journaling the opposite changes. Returns false when there is none.
  Future<bool> undo() async {
    final batch = await _lastBatch();
    if (batch == null) return false;
    final ops =
        await (_db.select(_db.ops)
              ..where((o) => o.batch.equals(batch.id))
              ..orderBy([(o) => OrderingTerm.desc(o.id)]))
            .get();
    await _db.transaction(() async {
      await _commit('Annulation : ${batch.label}', [
        for (final op in ops)
          Change(op.entity, op.row, op.field, jsonDecode(op.prev ?? 'null')),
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
    return _db.allTables.firstWhere(
      (t) => t.actualTableName == entity,
      orElse: () =>
          throw ArgumentError.value(entity, 'entity', 'unknown table'),
    );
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
