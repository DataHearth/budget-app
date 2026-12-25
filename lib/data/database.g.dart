// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $OpsTable extends Ops with TableInfo<$OpsTable, Op> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OpsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _batchMeta = const VerificationMeta('batch');
  @override
  late final GeneratedColumn<String> batch = GeneratedColumn<String>(
    'batch',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityMeta = const VerificationMeta('entity');
  @override
  late final GeneratedColumn<String> entity = GeneratedColumn<String>(
    'entity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rowMeta = const VerificationMeta('row');
  @override
  late final GeneratedColumn<String> row = GeneratedColumn<String>(
    'row',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fieldMeta = const VerificationMeta('field');
  @override
  late final GeneratedColumn<String> field = GeneratedColumn<String>(
    'field',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prevMeta = const VerificationMeta('prev');
  @override
  late final GeneratedColumn<String> prev = GeneratedColumn<String>(
    'prev',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    batch,
    entity,
    row,
    field,
    value,
    prev,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ops';
  @override
  VerificationContext validateIntegrity(
    Insertable<Op> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('batch')) {
      context.handle(
        _batchMeta,
        batch.isAcceptableOrUnknown(data['batch']!, _batchMeta),
      );
    } else if (isInserting) {
      context.missing(_batchMeta);
    }
    if (data.containsKey('entity')) {
      context.handle(
        _entityMeta,
        entity.isAcceptableOrUnknown(data['entity']!, _entityMeta),
      );
    } else if (isInserting) {
      context.missing(_entityMeta);
    }
    if (data.containsKey('row')) {
      context.handle(
        _rowMeta,
        row.isAcceptableOrUnknown(data['row']!, _rowMeta),
      );
    } else if (isInserting) {
      context.missing(_rowMeta);
    }
    if (data.containsKey('field')) {
      context.handle(
        _fieldMeta,
        field.isAcceptableOrUnknown(data['field']!, _fieldMeta),
      );
    } else if (isInserting) {
      context.missing(_fieldMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('prev')) {
      context.handle(
        _prevMeta,
        prev.isAcceptableOrUnknown(data['prev']!, _prevMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Op map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Op(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      batch: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}batch'],
      )!,
      entity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity'],
      )!,
      row: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}row'],
      )!,
      field: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}field'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      prev: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prev'],
      ),
    );
  }

  @override
  $OpsTable createAlias(String alias) {
    return $OpsTable(attachedDatabase, alias);
  }
}

class Op extends DataClass implements Insertable<Op> {
  /// Packed [Hlc] of the operation.
  final String id;
  final String batch;
  final String entity;
  final String row;
  final String field;

  /// JSON-encoded new value.
  final String value;

  /// JSON-encoded value the field held on this device before the operation,
  /// which is what undoing it restores.
  final String? prev;
  const Op({
    required this.id,
    required this.batch,
    required this.entity,
    required this.row,
    required this.field,
    required this.value,
    this.prev,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['batch'] = Variable<String>(batch);
    map['entity'] = Variable<String>(entity);
    map['row'] = Variable<String>(row);
    map['field'] = Variable<String>(field);
    map['value'] = Variable<String>(value);
    if (!nullToAbsent || prev != null) {
      map['prev'] = Variable<String>(prev);
    }
    return map;
  }

  OpsCompanion toCompanion(bool nullToAbsent) {
    return OpsCompanion(
      id: Value(id),
      batch: Value(batch),
      entity: Value(entity),
      row: Value(row),
      field: Value(field),
      value: Value(value),
      prev: prev == null && nullToAbsent ? const Value.absent() : Value(prev),
    );
  }

  factory Op.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Op(
      id: serializer.fromJson<String>(json['id']),
      batch: serializer.fromJson<String>(json['batch']),
      entity: serializer.fromJson<String>(json['entity']),
      row: serializer.fromJson<String>(json['row']),
      field: serializer.fromJson<String>(json['field']),
      value: serializer.fromJson<String>(json['value']),
      prev: serializer.fromJson<String?>(json['prev']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'batch': serializer.toJson<String>(batch),
      'entity': serializer.toJson<String>(entity),
      'row': serializer.toJson<String>(row),
      'field': serializer.toJson<String>(field),
      'value': serializer.toJson<String>(value),
      'prev': serializer.toJson<String?>(prev),
    };
  }

  Op copyWith({
    String? id,
    String? batch,
    String? entity,
    String? row,
    String? field,
    String? value,
    Value<String?> prev = const Value.absent(),
  }) => Op(
    id: id ?? this.id,
    batch: batch ?? this.batch,
    entity: entity ?? this.entity,
    row: row ?? this.row,
    field: field ?? this.field,
    value: value ?? this.value,
    prev: prev.present ? prev.value : this.prev,
  );
  Op copyWithCompanion(OpsCompanion data) {
    return Op(
      id: data.id.present ? data.id.value : this.id,
      batch: data.batch.present ? data.batch.value : this.batch,
      entity: data.entity.present ? data.entity.value : this.entity,
      row: data.row.present ? data.row.value : this.row,
      field: data.field.present ? data.field.value : this.field,
      value: data.value.present ? data.value.value : this.value,
      prev: data.prev.present ? data.prev.value : this.prev,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Op(')
          ..write('id: $id, ')
          ..write('batch: $batch, ')
          ..write('entity: $entity, ')
          ..write('row: $row, ')
          ..write('field: $field, ')
          ..write('value: $value, ')
          ..write('prev: $prev')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, batch, entity, row, field, value, prev);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Op &&
          other.id == this.id &&
          other.batch == this.batch &&
          other.entity == this.entity &&
          other.row == this.row &&
          other.field == this.field &&
          other.value == this.value &&
          other.prev == this.prev);
}

class OpsCompanion extends UpdateCompanion<Op> {
  final Value<String> id;
  final Value<String> batch;
  final Value<String> entity;
  final Value<String> row;
  final Value<String> field;
  final Value<String> value;
  final Value<String?> prev;
  final Value<int> rowid;
  const OpsCompanion({
    this.id = const Value.absent(),
    this.batch = const Value.absent(),
    this.entity = const Value.absent(),
    this.row = const Value.absent(),
    this.field = const Value.absent(),
    this.value = const Value.absent(),
    this.prev = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OpsCompanion.insert({
    required String id,
    required String batch,
    required String entity,
    required String row,
    required String field,
    required String value,
    this.prev = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       batch = Value(batch),
       entity = Value(entity),
       row = Value(row),
       field = Value(field),
       value = Value(value);
  static Insertable<Op> custom({
    Expression<String>? id,
    Expression<String>? batch,
    Expression<String>? entity,
    Expression<String>? row,
    Expression<String>? field,
    Expression<String>? value,
    Expression<String>? prev,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (batch != null) 'batch': batch,
      if (entity != null) 'entity': entity,
      if (row != null) 'row': row,
      if (field != null) 'field': field,
      if (value != null) 'value': value,
      if (prev != null) 'prev': prev,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OpsCompanion copyWith({
    Value<String>? id,
    Value<String>? batch,
    Value<String>? entity,
    Value<String>? row,
    Value<String>? field,
    Value<String>? value,
    Value<String?>? prev,
    Value<int>? rowid,
  }) {
    return OpsCompanion(
      id: id ?? this.id,
      batch: batch ?? this.batch,
      entity: entity ?? this.entity,
      row: row ?? this.row,
      field: field ?? this.field,
      value: value ?? this.value,
      prev: prev ?? this.prev,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (batch.present) {
      map['batch'] = Variable<String>(batch.value);
    }
    if (entity.present) {
      map['entity'] = Variable<String>(entity.value);
    }
    if (row.present) {
      map['row'] = Variable<String>(row.value);
    }
    if (field.present) {
      map['field'] = Variable<String>(field.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (prev.present) {
      map['prev'] = Variable<String>(prev.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OpsCompanion(')
          ..write('id: $id, ')
          ..write('batch: $batch, ')
          ..write('entity: $entity, ')
          ..write('row: $row, ')
          ..write('field: $field, ')
          ..write('value: $value, ')
          ..write('prev: $prev, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BatchesTable extends Batches with TableInfo<$BatchesTable, BatchRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BatchesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _undoesMeta = const VerificationMeta('undoes');
  @override
  late final GeneratedColumn<String> undoes = GeneratedColumn<String>(
    'undoes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _undoneMeta = const VerificationMeta('undone');
  @override
  late final GeneratedColumn<bool> undone = GeneratedColumn<bool>(
    'undone',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("undone" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, label, undoes, undone];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'batches';
  @override
  VerificationContext validateIntegrity(
    Insertable<BatchRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('undoes')) {
      context.handle(
        _undoesMeta,
        undoes.isAcceptableOrUnknown(data['undoes']!, _undoesMeta),
      );
    }
    if (data.containsKey('undone')) {
      context.handle(
        _undoneMeta,
        undone.isAcceptableOrUnknown(data['undone']!, _undoneMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BatchRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BatchRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      undoes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}undoes'],
      ),
      undone: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}undone'],
      )!,
    );
  }

  @override
  $BatchesTable createAlias(String alias) {
    return $BatchesTable(attachedDatabase, alias);
  }
}

class BatchRow extends DataClass implements Insertable<BatchRow> {
  final String id;
  final String label;

  /// Set on a batch that reverts another one.
  final String? undoes;
  final bool undone;
  const BatchRow({
    required this.id,
    required this.label,
    this.undoes,
    required this.undone,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['label'] = Variable<String>(label);
    if (!nullToAbsent || undoes != null) {
      map['undoes'] = Variable<String>(undoes);
    }
    map['undone'] = Variable<bool>(undone);
    return map;
  }

  BatchesCompanion toCompanion(bool nullToAbsent) {
    return BatchesCompanion(
      id: Value(id),
      label: Value(label),
      undoes: undoes == null && nullToAbsent
          ? const Value.absent()
          : Value(undoes),
      undone: Value(undone),
    );
  }

  factory BatchRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BatchRow(
      id: serializer.fromJson<String>(json['id']),
      label: serializer.fromJson<String>(json['label']),
      undoes: serializer.fromJson<String?>(json['undoes']),
      undone: serializer.fromJson<bool>(json['undone']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'label': serializer.toJson<String>(label),
      'undoes': serializer.toJson<String?>(undoes),
      'undone': serializer.toJson<bool>(undone),
    };
  }

  BatchRow copyWith({
    String? id,
    String? label,
    Value<String?> undoes = const Value.absent(),
    bool? undone,
  }) => BatchRow(
    id: id ?? this.id,
    label: label ?? this.label,
    undoes: undoes.present ? undoes.value : this.undoes,
    undone: undone ?? this.undone,
  );
  BatchRow copyWithCompanion(BatchesCompanion data) {
    return BatchRow(
      id: data.id.present ? data.id.value : this.id,
      label: data.label.present ? data.label.value : this.label,
      undoes: data.undoes.present ? data.undoes.value : this.undoes,
      undone: data.undone.present ? data.undone.value : this.undone,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BatchRow(')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('undoes: $undoes, ')
          ..write('undone: $undone')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, label, undoes, undone);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BatchRow &&
          other.id == this.id &&
          other.label == this.label &&
          other.undoes == this.undoes &&
          other.undone == this.undone);
}

class BatchesCompanion extends UpdateCompanion<BatchRow> {
  final Value<String> id;
  final Value<String> label;
  final Value<String?> undoes;
  final Value<bool> undone;
  final Value<int> rowid;
  const BatchesCompanion({
    this.id = const Value.absent(),
    this.label = const Value.absent(),
    this.undoes = const Value.absent(),
    this.undone = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BatchesCompanion.insert({
    required String id,
    required String label,
    this.undoes = const Value.absent(),
    this.undone = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       label = Value(label);
  static Insertable<BatchRow> custom({
    Expression<String>? id,
    Expression<String>? label,
    Expression<String>? undoes,
    Expression<bool>? undone,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (label != null) 'label': label,
      if (undoes != null) 'undoes': undoes,
      if (undone != null) 'undone': undone,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BatchesCompanion copyWith({
    Value<String>? id,
    Value<String>? label,
    Value<String?>? undoes,
    Value<bool>? undone,
    Value<int>? rowid,
  }) {
    return BatchesCompanion(
      id: id ?? this.id,
      label: label ?? this.label,
      undoes: undoes ?? this.undoes,
      undone: undone ?? this.undone,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (undoes.present) {
      map['undoes'] = Variable<String>(undoes.value);
    }
    if (undone.present) {
      map['undone'] = Variable<bool>(undone.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BatchesCompanion(')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('undoes: $undoes, ')
          ..write('undone: $undone, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MetaTable extends Meta with TableInfo<$MetaTable, MetaData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MetaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'meta';
  @override
  VerificationContext validateIntegrity(
    Insertable<MetaData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  MetaData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MetaData(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $MetaTable createAlias(String alias) {
    return $MetaTable(attachedDatabase, alias);
  }
}

class MetaData extends DataClass implements Insertable<MetaData> {
  final String key;
  final String value;
  const MetaData({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  MetaCompanion toCompanion(bool nullToAbsent) {
    return MetaCompanion(key: Value(key), value: Value(value));
  }

  factory MetaData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MetaData(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  MetaData copyWith({String? key, String? value}) =>
      MetaData(key: key ?? this.key, value: value ?? this.value);
  MetaData copyWithCompanion(MetaCompanion data) {
    return MetaData(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MetaData(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MetaData && other.key == this.key && other.value == this.value);
}

class MetaCompanion extends UpdateCompanion<MetaData> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const MetaCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MetaCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<MetaData> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MetaCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return MetaCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MetaCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoryGroupsTable extends CategoryGroups
    with TableInfo<$CategoryGroupsTable, GroupRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoryGroupsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, position, deleted];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'category_groups';
  @override
  VerificationContext validateIntegrity(
    Insertable<GroupRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GroupRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GroupRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
    );
  }

  @override
  $CategoryGroupsTable createAlias(String alias) {
    return $CategoryGroupsTable(attachedDatabase, alias);
  }
}

class GroupRow extends DataClass implements Insertable<GroupRow> {
  final String id;
  final String name;
  final int position;
  final bool deleted;
  const GroupRow({
    required this.id,
    required this.name,
    required this.position,
    required this.deleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['position'] = Variable<int>(position);
    map['deleted'] = Variable<bool>(deleted);
    return map;
  }

  CategoryGroupsCompanion toCompanion(bool nullToAbsent) {
    return CategoryGroupsCompanion(
      id: Value(id),
      name: Value(name),
      position: Value(position),
      deleted: Value(deleted),
    );
  }

  factory GroupRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GroupRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      position: serializer.fromJson<int>(json['position']),
      deleted: serializer.fromJson<bool>(json['deleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'position': serializer.toJson<int>(position),
      'deleted': serializer.toJson<bool>(deleted),
    };
  }

  GroupRow copyWith({String? id, String? name, int? position, bool? deleted}) =>
      GroupRow(
        id: id ?? this.id,
        name: name ?? this.name,
        position: position ?? this.position,
        deleted: deleted ?? this.deleted,
      );
  GroupRow copyWithCompanion(CategoryGroupsCompanion data) {
    return GroupRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      position: data.position.present ? data.position.value : this.position,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GroupRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('position: $position, ')
          ..write('deleted: $deleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, position, deleted);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GroupRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.position == this.position &&
          other.deleted == this.deleted);
}

class CategoryGroupsCompanion extends UpdateCompanion<GroupRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> position;
  final Value<bool> deleted;
  final Value<int> rowid;
  const CategoryGroupsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.position = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoryGroupsCompanion.insert({
    required String id,
    this.name = const Value.absent(),
    this.position = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<GroupRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? position,
    Expression<bool>? deleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (position != null) 'position': position,
      if (deleted != null) 'deleted': deleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoryGroupsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<int>? position,
    Value<bool>? deleted,
    Value<int>? rowid,
  }) {
    return CategoryGroupsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      position: position ?? this.position,
      deleted: deleted ?? this.deleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoryGroupsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('position: $position, ')
          ..write('deleted: $deleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, CategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
    'group_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _hiddenMeta = const VerificationMeta('hidden');
  @override
  late final GeneratedColumn<bool> hidden = GeneratedColumn<bool>(
    'hidden',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hidden" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _goalKindMeta = const VerificationMeta(
    'goalKind',
  );
  @override
  late final GeneratedColumn<String> goalKind = GeneratedColumn<String>(
    'goal_kind',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _goalAmountMeta = const VerificationMeta(
    'goalAmount',
  );
  @override
  late final GeneratedColumn<int> goalAmount = GeneratedColumn<int>(
    'goal_amount',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _goalDayMeta = const VerificationMeta(
    'goalDay',
  );
  @override
  late final GeneratedColumn<int> goalDay = GeneratedColumn<int>(
    'goal_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _goalMonthMeta = const VerificationMeta(
    'goalMonth',
  );
  @override
  late final GeneratedColumn<String> goalMonth = GeneratedColumn<String>(
    'goal_month',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _goalEveryMeta = const VerificationMeta(
    'goalEvery',
  );
  @override
  late final GeneratedColumn<int> goalEvery = GeneratedColumn<int>(
    'goal_every',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _goalRefillMeta = const VerificationMeta(
    'goalRefill',
  );
  @override
  late final GeneratedColumn<bool> goalRefill = GeneratedColumn<bool>(
    'goal_refill',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("goal_refill" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _goalRepeatMeta = const VerificationMeta(
    'goalRepeat',
  );
  @override
  late final GeneratedColumn<bool> goalRepeat = GeneratedColumn<bool>(
    'goal_repeat',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("goal_repeat" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _goalSnoozedMeta = const VerificationMeta(
    'goalSnoozed',
  );
  @override
  late final GeneratedColumn<String> goalSnoozed = GeneratedColumn<String>(
    'goal_snoozed',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    groupId,
    name,
    position,
    hidden,
    deleted,
    goalKind,
    goalAmount,
    goalDay,
    goalMonth,
    goalEvery,
    goalRefill,
    goalRepeat,
    goalSnoozed,
    note,
    accountId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<CategoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    if (data.containsKey('hidden')) {
      context.handle(
        _hiddenMeta,
        hidden.isAcceptableOrUnknown(data['hidden']!, _hiddenMeta),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('goal_kind')) {
      context.handle(
        _goalKindMeta,
        goalKind.isAcceptableOrUnknown(data['goal_kind']!, _goalKindMeta),
      );
    }
    if (data.containsKey('goal_amount')) {
      context.handle(
        _goalAmountMeta,
        goalAmount.isAcceptableOrUnknown(data['goal_amount']!, _goalAmountMeta),
      );
    }
    if (data.containsKey('goal_day')) {
      context.handle(
        _goalDayMeta,
        goalDay.isAcceptableOrUnknown(data['goal_day']!, _goalDayMeta),
      );
    }
    if (data.containsKey('goal_month')) {
      context.handle(
        _goalMonthMeta,
        goalMonth.isAcceptableOrUnknown(data['goal_month']!, _goalMonthMeta),
      );
    }
    if (data.containsKey('goal_every')) {
      context.handle(
        _goalEveryMeta,
        goalEvery.isAcceptableOrUnknown(data['goal_every']!, _goalEveryMeta),
      );
    }
    if (data.containsKey('goal_refill')) {
      context.handle(
        _goalRefillMeta,
        goalRefill.isAcceptableOrUnknown(data['goal_refill']!, _goalRefillMeta),
      );
    }
    if (data.containsKey('goal_repeat')) {
      context.handle(
        _goalRepeatMeta,
        goalRepeat.isAcceptableOrUnknown(data['goal_repeat']!, _goalRepeatMeta),
      );
    }
    if (data.containsKey('goal_snoozed')) {
      context.handle(
        _goalSnoozedMeta,
        goalSnoozed.isAcceptableOrUnknown(
          data['goal_snoozed']!,
          _goalSnoozedMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_id'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      hidden: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hidden'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      goalKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}goal_kind'],
      ),
      goalAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}goal_amount'],
      ),
      goalDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}goal_day'],
      ),
      goalMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}goal_month'],
      ),
      goalEvery: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}goal_every'],
      ),
      goalRefill: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}goal_refill'],
      )!,
      goalRepeat: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}goal_repeat'],
      )!,
      goalSnoozed: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}goal_snoozed'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }
}

class CategoryRow extends DataClass implements Insertable<CategoryRow> {
  final String id;
  final String? groupId;
  final String name;
  final int position;
  final bool hidden;
  final bool deleted;

  /// `monthly`, `yearly`, `target` or `balance`; null without a goal.
  final String? goalKind;
  final int? goalAmount;

  /// Day of the month a monthly goal is due; null means the end of the month.
  final int? goalDay;

  /// `YYYY-MM` a target must be reached by, or a yearly goal falls due.
  final String? goalMonth;

  /// Months between two due dates of a yearly goal; null means a year.
  final int? goalEvery;

  /// A monthly or yearly goal that counts what the category still holds and
  /// only asks for what brings it back to its amount.
  final bool goalRefill;

  /// A target that starts again, a year later, once its month has passed.
  final bool goalRepeat;

  /// `YYYY-MM` the goal asks nothing in.
  final String? goalSnoozed;
  final String? note;

  /// The credit account this category keeps the money of its bill for:
  /// spending on the card moves here from the category it is filed under.
  final String? accountId;
  const CategoryRow({
    required this.id,
    this.groupId,
    required this.name,
    required this.position,
    required this.hidden,
    required this.deleted,
    this.goalKind,
    this.goalAmount,
    this.goalDay,
    this.goalMonth,
    this.goalEvery,
    required this.goalRefill,
    required this.goalRepeat,
    this.goalSnoozed,
    this.note,
    this.accountId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || groupId != null) {
      map['group_id'] = Variable<String>(groupId);
    }
    map['name'] = Variable<String>(name);
    map['position'] = Variable<int>(position);
    map['hidden'] = Variable<bool>(hidden);
    map['deleted'] = Variable<bool>(deleted);
    if (!nullToAbsent || goalKind != null) {
      map['goal_kind'] = Variable<String>(goalKind);
    }
    if (!nullToAbsent || goalAmount != null) {
      map['goal_amount'] = Variable<int>(goalAmount);
    }
    if (!nullToAbsent || goalDay != null) {
      map['goal_day'] = Variable<int>(goalDay);
    }
    if (!nullToAbsent || goalMonth != null) {
      map['goal_month'] = Variable<String>(goalMonth);
    }
    if (!nullToAbsent || goalEvery != null) {
      map['goal_every'] = Variable<int>(goalEvery);
    }
    map['goal_refill'] = Variable<bool>(goalRefill);
    map['goal_repeat'] = Variable<bool>(goalRepeat);
    if (!nullToAbsent || goalSnoozed != null) {
      map['goal_snoozed'] = Variable<String>(goalSnoozed);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      groupId: groupId == null && nullToAbsent
          ? const Value.absent()
          : Value(groupId),
      name: Value(name),
      position: Value(position),
      hidden: Value(hidden),
      deleted: Value(deleted),
      goalKind: goalKind == null && nullToAbsent
          ? const Value.absent()
          : Value(goalKind),
      goalAmount: goalAmount == null && nullToAbsent
          ? const Value.absent()
          : Value(goalAmount),
      goalDay: goalDay == null && nullToAbsent
          ? const Value.absent()
          : Value(goalDay),
      goalMonth: goalMonth == null && nullToAbsent
          ? const Value.absent()
          : Value(goalMonth),
      goalEvery: goalEvery == null && nullToAbsent
          ? const Value.absent()
          : Value(goalEvery),
      goalRefill: Value(goalRefill),
      goalRepeat: Value(goalRepeat),
      goalSnoozed: goalSnoozed == null && nullToAbsent
          ? const Value.absent()
          : Value(goalSnoozed),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
    );
  }

  factory CategoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryRow(
      id: serializer.fromJson<String>(json['id']),
      groupId: serializer.fromJson<String?>(json['groupId']),
      name: serializer.fromJson<String>(json['name']),
      position: serializer.fromJson<int>(json['position']),
      hidden: serializer.fromJson<bool>(json['hidden']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      goalKind: serializer.fromJson<String?>(json['goalKind']),
      goalAmount: serializer.fromJson<int?>(json['goalAmount']),
      goalDay: serializer.fromJson<int?>(json['goalDay']),
      goalMonth: serializer.fromJson<String?>(json['goalMonth']),
      goalEvery: serializer.fromJson<int?>(json['goalEvery']),
      goalRefill: serializer.fromJson<bool>(json['goalRefill']),
      goalRepeat: serializer.fromJson<bool>(json['goalRepeat']),
      goalSnoozed: serializer.fromJson<String?>(json['goalSnoozed']),
      note: serializer.fromJson<String?>(json['note']),
      accountId: serializer.fromJson<String?>(json['accountId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'groupId': serializer.toJson<String?>(groupId),
      'name': serializer.toJson<String>(name),
      'position': serializer.toJson<int>(position),
      'hidden': serializer.toJson<bool>(hidden),
      'deleted': serializer.toJson<bool>(deleted),
      'goalKind': serializer.toJson<String?>(goalKind),
      'goalAmount': serializer.toJson<int?>(goalAmount),
      'goalDay': serializer.toJson<int?>(goalDay),
      'goalMonth': serializer.toJson<String?>(goalMonth),
      'goalEvery': serializer.toJson<int?>(goalEvery),
      'goalRefill': serializer.toJson<bool>(goalRefill),
      'goalRepeat': serializer.toJson<bool>(goalRepeat),
      'goalSnoozed': serializer.toJson<String?>(goalSnoozed),
      'note': serializer.toJson<String?>(note),
      'accountId': serializer.toJson<String?>(accountId),
    };
  }

  CategoryRow copyWith({
    String? id,
    Value<String?> groupId = const Value.absent(),
    String? name,
    int? position,
    bool? hidden,
    bool? deleted,
    Value<String?> goalKind = const Value.absent(),
    Value<int?> goalAmount = const Value.absent(),
    Value<int?> goalDay = const Value.absent(),
    Value<String?> goalMonth = const Value.absent(),
    Value<int?> goalEvery = const Value.absent(),
    bool? goalRefill,
    bool? goalRepeat,
    Value<String?> goalSnoozed = const Value.absent(),
    Value<String?> note = const Value.absent(),
    Value<String?> accountId = const Value.absent(),
  }) => CategoryRow(
    id: id ?? this.id,
    groupId: groupId.present ? groupId.value : this.groupId,
    name: name ?? this.name,
    position: position ?? this.position,
    hidden: hidden ?? this.hidden,
    deleted: deleted ?? this.deleted,
    goalKind: goalKind.present ? goalKind.value : this.goalKind,
    goalAmount: goalAmount.present ? goalAmount.value : this.goalAmount,
    goalDay: goalDay.present ? goalDay.value : this.goalDay,
    goalMonth: goalMonth.present ? goalMonth.value : this.goalMonth,
    goalEvery: goalEvery.present ? goalEvery.value : this.goalEvery,
    goalRefill: goalRefill ?? this.goalRefill,
    goalRepeat: goalRepeat ?? this.goalRepeat,
    goalSnoozed: goalSnoozed.present ? goalSnoozed.value : this.goalSnoozed,
    note: note.present ? note.value : this.note,
    accountId: accountId.present ? accountId.value : this.accountId,
  );
  CategoryRow copyWithCompanion(CategoriesCompanion data) {
    return CategoryRow(
      id: data.id.present ? data.id.value : this.id,
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      name: data.name.present ? data.name.value : this.name,
      position: data.position.present ? data.position.value : this.position,
      hidden: data.hidden.present ? data.hidden.value : this.hidden,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      goalKind: data.goalKind.present ? data.goalKind.value : this.goalKind,
      goalAmount: data.goalAmount.present
          ? data.goalAmount.value
          : this.goalAmount,
      goalDay: data.goalDay.present ? data.goalDay.value : this.goalDay,
      goalMonth: data.goalMonth.present ? data.goalMonth.value : this.goalMonth,
      goalEvery: data.goalEvery.present ? data.goalEvery.value : this.goalEvery,
      goalRefill: data.goalRefill.present
          ? data.goalRefill.value
          : this.goalRefill,
      goalRepeat: data.goalRepeat.present
          ? data.goalRepeat.value
          : this.goalRepeat,
      goalSnoozed: data.goalSnoozed.present
          ? data.goalSnoozed.value
          : this.goalSnoozed,
      note: data.note.present ? data.note.value : this.note,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryRow(')
          ..write('id: $id, ')
          ..write('groupId: $groupId, ')
          ..write('name: $name, ')
          ..write('position: $position, ')
          ..write('hidden: $hidden, ')
          ..write('deleted: $deleted, ')
          ..write('goalKind: $goalKind, ')
          ..write('goalAmount: $goalAmount, ')
          ..write('goalDay: $goalDay, ')
          ..write('goalMonth: $goalMonth, ')
          ..write('goalEvery: $goalEvery, ')
          ..write('goalRefill: $goalRefill, ')
          ..write('goalRepeat: $goalRepeat, ')
          ..write('goalSnoozed: $goalSnoozed, ')
          ..write('note: $note, ')
          ..write('accountId: $accountId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    groupId,
    name,
    position,
    hidden,
    deleted,
    goalKind,
    goalAmount,
    goalDay,
    goalMonth,
    goalEvery,
    goalRefill,
    goalRepeat,
    goalSnoozed,
    note,
    accountId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryRow &&
          other.id == this.id &&
          other.groupId == this.groupId &&
          other.name == this.name &&
          other.position == this.position &&
          other.hidden == this.hidden &&
          other.deleted == this.deleted &&
          other.goalKind == this.goalKind &&
          other.goalAmount == this.goalAmount &&
          other.goalDay == this.goalDay &&
          other.goalMonth == this.goalMonth &&
          other.goalEvery == this.goalEvery &&
          other.goalRefill == this.goalRefill &&
          other.goalRepeat == this.goalRepeat &&
          other.goalSnoozed == this.goalSnoozed &&
          other.note == this.note &&
          other.accountId == this.accountId);
}

class CategoriesCompanion extends UpdateCompanion<CategoryRow> {
  final Value<String> id;
  final Value<String?> groupId;
  final Value<String> name;
  final Value<int> position;
  final Value<bool> hidden;
  final Value<bool> deleted;
  final Value<String?> goalKind;
  final Value<int?> goalAmount;
  final Value<int?> goalDay;
  final Value<String?> goalMonth;
  final Value<int?> goalEvery;
  final Value<bool> goalRefill;
  final Value<bool> goalRepeat;
  final Value<String?> goalSnoozed;
  final Value<String?> note;
  final Value<String?> accountId;
  final Value<int> rowid;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.groupId = const Value.absent(),
    this.name = const Value.absent(),
    this.position = const Value.absent(),
    this.hidden = const Value.absent(),
    this.deleted = const Value.absent(),
    this.goalKind = const Value.absent(),
    this.goalAmount = const Value.absent(),
    this.goalDay = const Value.absent(),
    this.goalMonth = const Value.absent(),
    this.goalEvery = const Value.absent(),
    this.goalRefill = const Value.absent(),
    this.goalRepeat = const Value.absent(),
    this.goalSnoozed = const Value.absent(),
    this.note = const Value.absent(),
    this.accountId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoriesCompanion.insert({
    required String id,
    this.groupId = const Value.absent(),
    this.name = const Value.absent(),
    this.position = const Value.absent(),
    this.hidden = const Value.absent(),
    this.deleted = const Value.absent(),
    this.goalKind = const Value.absent(),
    this.goalAmount = const Value.absent(),
    this.goalDay = const Value.absent(),
    this.goalMonth = const Value.absent(),
    this.goalEvery = const Value.absent(),
    this.goalRefill = const Value.absent(),
    this.goalRepeat = const Value.absent(),
    this.goalSnoozed = const Value.absent(),
    this.note = const Value.absent(),
    this.accountId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<CategoryRow> custom({
    Expression<String>? id,
    Expression<String>? groupId,
    Expression<String>? name,
    Expression<int>? position,
    Expression<bool>? hidden,
    Expression<bool>? deleted,
    Expression<String>? goalKind,
    Expression<int>? goalAmount,
    Expression<int>? goalDay,
    Expression<String>? goalMonth,
    Expression<int>? goalEvery,
    Expression<bool>? goalRefill,
    Expression<bool>? goalRepeat,
    Expression<String>? goalSnoozed,
    Expression<String>? note,
    Expression<String>? accountId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (groupId != null) 'group_id': groupId,
      if (name != null) 'name': name,
      if (position != null) 'position': position,
      if (hidden != null) 'hidden': hidden,
      if (deleted != null) 'deleted': deleted,
      if (goalKind != null) 'goal_kind': goalKind,
      if (goalAmount != null) 'goal_amount': goalAmount,
      if (goalDay != null) 'goal_day': goalDay,
      if (goalMonth != null) 'goal_month': goalMonth,
      if (goalEvery != null) 'goal_every': goalEvery,
      if (goalRefill != null) 'goal_refill': goalRefill,
      if (goalRepeat != null) 'goal_repeat': goalRepeat,
      if (goalSnoozed != null) 'goal_snoozed': goalSnoozed,
      if (note != null) 'note': note,
      if (accountId != null) 'account_id': accountId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoriesCompanion copyWith({
    Value<String>? id,
    Value<String?>? groupId,
    Value<String>? name,
    Value<int>? position,
    Value<bool>? hidden,
    Value<bool>? deleted,
    Value<String?>? goalKind,
    Value<int?>? goalAmount,
    Value<int?>? goalDay,
    Value<String?>? goalMonth,
    Value<int?>? goalEvery,
    Value<bool>? goalRefill,
    Value<bool>? goalRepeat,
    Value<String?>? goalSnoozed,
    Value<String?>? note,
    Value<String?>? accountId,
    Value<int>? rowid,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      name: name ?? this.name,
      position: position ?? this.position,
      hidden: hidden ?? this.hidden,
      deleted: deleted ?? this.deleted,
      goalKind: goalKind ?? this.goalKind,
      goalAmount: goalAmount ?? this.goalAmount,
      goalDay: goalDay ?? this.goalDay,
      goalMonth: goalMonth ?? this.goalMonth,
      goalEvery: goalEvery ?? this.goalEvery,
      goalRefill: goalRefill ?? this.goalRefill,
      goalRepeat: goalRepeat ?? this.goalRepeat,
      goalSnoozed: goalSnoozed ?? this.goalSnoozed,
      note: note ?? this.note,
      accountId: accountId ?? this.accountId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (groupId.present) {
      map['group_id'] = Variable<String>(groupId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (hidden.present) {
      map['hidden'] = Variable<bool>(hidden.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (goalKind.present) {
      map['goal_kind'] = Variable<String>(goalKind.value);
    }
    if (goalAmount.present) {
      map['goal_amount'] = Variable<int>(goalAmount.value);
    }
    if (goalDay.present) {
      map['goal_day'] = Variable<int>(goalDay.value);
    }
    if (goalMonth.present) {
      map['goal_month'] = Variable<String>(goalMonth.value);
    }
    if (goalEvery.present) {
      map['goal_every'] = Variable<int>(goalEvery.value);
    }
    if (goalRefill.present) {
      map['goal_refill'] = Variable<bool>(goalRefill.value);
    }
    if (goalRepeat.present) {
      map['goal_repeat'] = Variable<bool>(goalRepeat.value);
    }
    if (goalSnoozed.present) {
      map['goal_snoozed'] = Variable<String>(goalSnoozed.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('groupId: $groupId, ')
          ..write('name: $name, ')
          ..write('position: $position, ')
          ..write('hidden: $hidden, ')
          ..write('deleted: $deleted, ')
          ..write('goalKind: $goalKind, ')
          ..write('goalAmount: $goalAmount, ')
          ..write('goalDay: $goalDay, ')
          ..write('goalMonth: $goalMonth, ')
          ..write('goalEvery: $goalEvery, ')
          ..write('goalRefill: $goalRefill, ')
          ..write('goalRepeat: $goalRepeat, ')
          ..write('goalSnoozed: $goalSnoozed, ')
          ..write('note: $note, ')
          ..write('accountId: $accountId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AssignmentsTable extends Assignments
    with TableInfo<$AssignmentsTable, AssignmentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AssignmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _monthMeta = const VerificationMeta('month');
  @override
  late final GeneratedColumn<String> month = GeneratedColumn<String>(
    'month',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [id, categoryId, month, amount];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'assignments';
  @override
  VerificationContext validateIntegrity(
    Insertable<AssignmentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('month')) {
      context.handle(
        _monthMeta,
        month.isAcceptableOrUnknown(data['month']!, _monthMeta),
      );
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AssignmentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AssignmentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      month: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}month'],
      ),
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
    );
  }

  @override
  $AssignmentsTable createAlias(String alias) {
    return $AssignmentsTable(attachedDatabase, alias);
  }
}

class AssignmentRow extends DataClass implements Insertable<AssignmentRow> {
  /// Always `categoryId|month`. A random id would let two devices create two
  /// rows for the same category and month, and both amounts would count.
  final String id;
  final String? categoryId;

  /// `YYYY-MM`.
  final String? month;
  final int amount;
  const AssignmentRow({
    required this.id,
    this.categoryId,
    this.month,
    required this.amount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    if (!nullToAbsent || month != null) {
      map['month'] = Variable<String>(month);
    }
    map['amount'] = Variable<int>(amount);
    return map;
  }

  AssignmentsCompanion toCompanion(bool nullToAbsent) {
    return AssignmentsCompanion(
      id: Value(id),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      month: month == null && nullToAbsent
          ? const Value.absent()
          : Value(month),
      amount: Value(amount),
    );
  }

  factory AssignmentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AssignmentRow(
      id: serializer.fromJson<String>(json['id']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      month: serializer.fromJson<String?>(json['month']),
      amount: serializer.fromJson<int>(json['amount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'categoryId': serializer.toJson<String?>(categoryId),
      'month': serializer.toJson<String?>(month),
      'amount': serializer.toJson<int>(amount),
    };
  }

  AssignmentRow copyWith({
    String? id,
    Value<String?> categoryId = const Value.absent(),
    Value<String?> month = const Value.absent(),
    int? amount,
  }) => AssignmentRow(
    id: id ?? this.id,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    month: month.present ? month.value : this.month,
    amount: amount ?? this.amount,
  );
  AssignmentRow copyWithCompanion(AssignmentsCompanion data) {
    return AssignmentRow(
      id: data.id.present ? data.id.value : this.id,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      month: data.month.present ? data.month.value : this.month,
      amount: data.amount.present ? data.amount.value : this.amount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AssignmentRow(')
          ..write('id: $id, ')
          ..write('categoryId: $categoryId, ')
          ..write('month: $month, ')
          ..write('amount: $amount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, categoryId, month, amount);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AssignmentRow &&
          other.id == this.id &&
          other.categoryId == this.categoryId &&
          other.month == this.month &&
          other.amount == this.amount);
}

class AssignmentsCompanion extends UpdateCompanion<AssignmentRow> {
  final Value<String> id;
  final Value<String?> categoryId;
  final Value<String?> month;
  final Value<int> amount;
  final Value<int> rowid;
  const AssignmentsCompanion({
    this.id = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.month = const Value.absent(),
    this.amount = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AssignmentsCompanion.insert({
    required String id,
    this.categoryId = const Value.absent(),
    this.month = const Value.absent(),
    this.amount = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<AssignmentRow> custom({
    Expression<String>? id,
    Expression<String>? categoryId,
    Expression<String>? month,
    Expression<int>? amount,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (categoryId != null) 'category_id': categoryId,
      if (month != null) 'month': month,
      if (amount != null) 'amount': amount,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AssignmentsCompanion copyWith({
    Value<String>? id,
    Value<String?>? categoryId,
    Value<String?>? month,
    Value<int>? amount,
    Value<int>? rowid,
  }) {
    return AssignmentsCompanion(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      month: month ?? this.month,
      amount: amount ?? this.amount,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (month.present) {
      map['month'] = Variable<String>(month.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AssignmentsCompanion(')
          ..write('id: $id, ')
          ..write('categoryId: $categoryId, ')
          ..write('month: $month, ')
          ..write('amount: $amount, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AccountsTable extends Accounts
    with TableInfo<$AccountsTable, AccountRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('cash'),
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _pinnedMeta = const VerificationMeta('pinned');
  @override
  late final GeneratedColumn<bool> pinned = GeneratedColumn<bool>(
    'pinned',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("pinned" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _closedOnMeta = const VerificationMeta(
    'closedOn',
  );
  @override
  late final GeneratedColumn<String> closedOn = GeneratedColumn<String>(
    'closed_on',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reconciledOnMeta = const VerificationMeta(
    'reconciledOn',
  );
  @override
  late final GeneratedColumn<String> reconciledOn = GeneratedColumn<String>(
    'reconciled_on',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _loanRateMeta = const VerificationMeta(
    'loanRate',
  );
  @override
  late final GeneratedColumn<int> loanRate = GeneratedColumn<int>(
    'loan_rate',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _loanInsuranceMeta = const VerificationMeta(
    'loanInsurance',
  );
  @override
  late final GeneratedColumn<int> loanInsurance = GeneratedColumn<int>(
    'loan_insurance',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _loanOtherMeta = const VerificationMeta(
    'loanOther',
  );
  @override
  late final GeneratedColumn<int> loanOther = GeneratedColumn<int>(
    'loan_other',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _loanFromMeta = const VerificationMeta(
    'loanFrom',
  );
  @override
  late final GeneratedColumn<String> loanFrom = GeneratedColumn<String>(
    'loan_from',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    kind,
    type,
    deleted,
    pinned,
    closedOn,
    reconciledOn,
    loanRate,
    loanInsurance,
    loanOther,
    loanFrom,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<AccountRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('pinned')) {
      context.handle(
        _pinnedMeta,
        pinned.isAcceptableOrUnknown(data['pinned']!, _pinnedMeta),
      );
    }
    if (data.containsKey('closed_on')) {
      context.handle(
        _closedOnMeta,
        closedOn.isAcceptableOrUnknown(data['closed_on']!, _closedOnMeta),
      );
    }
    if (data.containsKey('reconciled_on')) {
      context.handle(
        _reconciledOnMeta,
        reconciledOn.isAcceptableOrUnknown(
          data['reconciled_on']!,
          _reconciledOnMeta,
        ),
      );
    }
    if (data.containsKey('loan_rate')) {
      context.handle(
        _loanRateMeta,
        loanRate.isAcceptableOrUnknown(data['loan_rate']!, _loanRateMeta),
      );
    }
    if (data.containsKey('loan_insurance')) {
      context.handle(
        _loanInsuranceMeta,
        loanInsurance.isAcceptableOrUnknown(
          data['loan_insurance']!,
          _loanInsuranceMeta,
        ),
      );
    }
    if (data.containsKey('loan_other')) {
      context.handle(
        _loanOtherMeta,
        loanOther.isAcceptableOrUnknown(data['loan_other']!, _loanOtherMeta),
      );
    }
    if (data.containsKey('loan_from')) {
      context.handle(
        _loanFromMeta,
        loanFrom.isAcceptableOrUnknown(data['loan_from']!, _loanFromMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AccountRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccountRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      ),
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      pinned: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}pinned'],
      )!,
      closedOn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}closed_on'],
      ),
      reconciledOn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reconciled_on'],
      ),
      loanRate: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}loan_rate'],
      ),
      loanInsurance: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}loan_insurance'],
      ),
      loanOther: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}loan_other'],
      ),
      loanFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}loan_from'],
      ),
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }
}

class AccountRow extends DataClass implements Insertable<AccountRow> {
  final String id;
  final String name;

  /// `cash`, `credit` or `tracking`. Tracking accounts stay out of the budget.
  final String kind;

  /// What the user called it when creating it (`Épargne`, `Prêt`…); [kind]
  /// is derived from it. Null on accounts created before it was recorded.
  final String? type;
  final bool deleted;

  /// Listed first in its family.
  final bool pinned;

  /// `YYYY-MM-DD` the account was closed on; null while it is open. A closed
  /// account keeps its history but is folded away from the lists.
  final String? closedOn;

  /// `YYYY-MM-DD` of the last reconciliation with the bank's statement.
  final String? reconciledOn;

  /// What a loan is charged each month, see `LoanTerms`; null when nothing.
  final int? loanRate;
  final int? loanInsurance;
  final int? loanOther;

  /// `YYYY-MM` of the first month the app writes these charges in itself.
  final String? loanFrom;
  const AccountRow({
    required this.id,
    required this.name,
    required this.kind,
    this.type,
    required this.deleted,
    required this.pinned,
    this.closedOn,
    this.reconciledOn,
    this.loanRate,
    this.loanInsurance,
    this.loanOther,
    this.loanFrom,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || type != null) {
      map['type'] = Variable<String>(type);
    }
    map['deleted'] = Variable<bool>(deleted);
    map['pinned'] = Variable<bool>(pinned);
    if (!nullToAbsent || closedOn != null) {
      map['closed_on'] = Variable<String>(closedOn);
    }
    if (!nullToAbsent || reconciledOn != null) {
      map['reconciled_on'] = Variable<String>(reconciledOn);
    }
    if (!nullToAbsent || loanRate != null) {
      map['loan_rate'] = Variable<int>(loanRate);
    }
    if (!nullToAbsent || loanInsurance != null) {
      map['loan_insurance'] = Variable<int>(loanInsurance);
    }
    if (!nullToAbsent || loanOther != null) {
      map['loan_other'] = Variable<int>(loanOther);
    }
    if (!nullToAbsent || loanFrom != null) {
      map['loan_from'] = Variable<String>(loanFrom);
    }
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      name: Value(name),
      kind: Value(kind),
      type: type == null && nullToAbsent ? const Value.absent() : Value(type),
      deleted: Value(deleted),
      pinned: Value(pinned),
      closedOn: closedOn == null && nullToAbsent
          ? const Value.absent()
          : Value(closedOn),
      reconciledOn: reconciledOn == null && nullToAbsent
          ? const Value.absent()
          : Value(reconciledOn),
      loanRate: loanRate == null && nullToAbsent
          ? const Value.absent()
          : Value(loanRate),
      loanInsurance: loanInsurance == null && nullToAbsent
          ? const Value.absent()
          : Value(loanInsurance),
      loanOther: loanOther == null && nullToAbsent
          ? const Value.absent()
          : Value(loanOther),
      loanFrom: loanFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(loanFrom),
    );
  }

  factory AccountRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccountRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      kind: serializer.fromJson<String>(json['kind']),
      type: serializer.fromJson<String?>(json['type']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      pinned: serializer.fromJson<bool>(json['pinned']),
      closedOn: serializer.fromJson<String?>(json['closedOn']),
      reconciledOn: serializer.fromJson<String?>(json['reconciledOn']),
      loanRate: serializer.fromJson<int?>(json['loanRate']),
      loanInsurance: serializer.fromJson<int?>(json['loanInsurance']),
      loanOther: serializer.fromJson<int?>(json['loanOther']),
      loanFrom: serializer.fromJson<String?>(json['loanFrom']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'kind': serializer.toJson<String>(kind),
      'type': serializer.toJson<String?>(type),
      'deleted': serializer.toJson<bool>(deleted),
      'pinned': serializer.toJson<bool>(pinned),
      'closedOn': serializer.toJson<String?>(closedOn),
      'reconciledOn': serializer.toJson<String?>(reconciledOn),
      'loanRate': serializer.toJson<int?>(loanRate),
      'loanInsurance': serializer.toJson<int?>(loanInsurance),
      'loanOther': serializer.toJson<int?>(loanOther),
      'loanFrom': serializer.toJson<String?>(loanFrom),
    };
  }

  AccountRow copyWith({
    String? id,
    String? name,
    String? kind,
    Value<String?> type = const Value.absent(),
    bool? deleted,
    bool? pinned,
    Value<String?> closedOn = const Value.absent(),
    Value<String?> reconciledOn = const Value.absent(),
    Value<int?> loanRate = const Value.absent(),
    Value<int?> loanInsurance = const Value.absent(),
    Value<int?> loanOther = const Value.absent(),
    Value<String?> loanFrom = const Value.absent(),
  }) => AccountRow(
    id: id ?? this.id,
    name: name ?? this.name,
    kind: kind ?? this.kind,
    type: type.present ? type.value : this.type,
    deleted: deleted ?? this.deleted,
    pinned: pinned ?? this.pinned,
    closedOn: closedOn.present ? closedOn.value : this.closedOn,
    reconciledOn: reconciledOn.present ? reconciledOn.value : this.reconciledOn,
    loanRate: loanRate.present ? loanRate.value : this.loanRate,
    loanInsurance: loanInsurance.present
        ? loanInsurance.value
        : this.loanInsurance,
    loanOther: loanOther.present ? loanOther.value : this.loanOther,
    loanFrom: loanFrom.present ? loanFrom.value : this.loanFrom,
  );
  AccountRow copyWithCompanion(AccountsCompanion data) {
    return AccountRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      kind: data.kind.present ? data.kind.value : this.kind,
      type: data.type.present ? data.type.value : this.type,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      pinned: data.pinned.present ? data.pinned.value : this.pinned,
      closedOn: data.closedOn.present ? data.closedOn.value : this.closedOn,
      reconciledOn: data.reconciledOn.present
          ? data.reconciledOn.value
          : this.reconciledOn,
      loanRate: data.loanRate.present ? data.loanRate.value : this.loanRate,
      loanInsurance: data.loanInsurance.present
          ? data.loanInsurance.value
          : this.loanInsurance,
      loanOther: data.loanOther.present ? data.loanOther.value : this.loanOther,
      loanFrom: data.loanFrom.present ? data.loanFrom.value : this.loanFrom,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('type: $type, ')
          ..write('deleted: $deleted, ')
          ..write('pinned: $pinned, ')
          ..write('closedOn: $closedOn, ')
          ..write('reconciledOn: $reconciledOn, ')
          ..write('loanRate: $loanRate, ')
          ..write('loanInsurance: $loanInsurance, ')
          ..write('loanOther: $loanOther, ')
          ..write('loanFrom: $loanFrom')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    kind,
    type,
    deleted,
    pinned,
    closedOn,
    reconciledOn,
    loanRate,
    loanInsurance,
    loanOther,
    loanFrom,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.kind == this.kind &&
          other.type == this.type &&
          other.deleted == this.deleted &&
          other.pinned == this.pinned &&
          other.closedOn == this.closedOn &&
          other.reconciledOn == this.reconciledOn &&
          other.loanRate == this.loanRate &&
          other.loanInsurance == this.loanInsurance &&
          other.loanOther == this.loanOther &&
          other.loanFrom == this.loanFrom);
}

class AccountsCompanion extends UpdateCompanion<AccountRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> kind;
  final Value<String?> type;
  final Value<bool> deleted;
  final Value<bool> pinned;
  final Value<String?> closedOn;
  final Value<String?> reconciledOn;
  final Value<int?> loanRate;
  final Value<int?> loanInsurance;
  final Value<int?> loanOther;
  final Value<String?> loanFrom;
  final Value<int> rowid;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.kind = const Value.absent(),
    this.type = const Value.absent(),
    this.deleted = const Value.absent(),
    this.pinned = const Value.absent(),
    this.closedOn = const Value.absent(),
    this.reconciledOn = const Value.absent(),
    this.loanRate = const Value.absent(),
    this.loanInsurance = const Value.absent(),
    this.loanOther = const Value.absent(),
    this.loanFrom = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountsCompanion.insert({
    required String id,
    this.name = const Value.absent(),
    this.kind = const Value.absent(),
    this.type = const Value.absent(),
    this.deleted = const Value.absent(),
    this.pinned = const Value.absent(),
    this.closedOn = const Value.absent(),
    this.reconciledOn = const Value.absent(),
    this.loanRate = const Value.absent(),
    this.loanInsurance = const Value.absent(),
    this.loanOther = const Value.absent(),
    this.loanFrom = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<AccountRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? kind,
    Expression<String>? type,
    Expression<bool>? deleted,
    Expression<bool>? pinned,
    Expression<String>? closedOn,
    Expression<String>? reconciledOn,
    Expression<int>? loanRate,
    Expression<int>? loanInsurance,
    Expression<int>? loanOther,
    Expression<String>? loanFrom,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (kind != null) 'kind': kind,
      if (type != null) 'type': type,
      if (deleted != null) 'deleted': deleted,
      if (pinned != null) 'pinned': pinned,
      if (closedOn != null) 'closed_on': closedOn,
      if (reconciledOn != null) 'reconciled_on': reconciledOn,
      if (loanRate != null) 'loan_rate': loanRate,
      if (loanInsurance != null) 'loan_insurance': loanInsurance,
      if (loanOther != null) 'loan_other': loanOther,
      if (loanFrom != null) 'loan_from': loanFrom,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? kind,
    Value<String?>? type,
    Value<bool>? deleted,
    Value<bool>? pinned,
    Value<String?>? closedOn,
    Value<String?>? reconciledOn,
    Value<int?>? loanRate,
    Value<int?>? loanInsurance,
    Value<int?>? loanOther,
    Value<String?>? loanFrom,
    Value<int>? rowid,
  }) {
    return AccountsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      type: type ?? this.type,
      deleted: deleted ?? this.deleted,
      pinned: pinned ?? this.pinned,
      closedOn: closedOn ?? this.closedOn,
      reconciledOn: reconciledOn ?? this.reconciledOn,
      loanRate: loanRate ?? this.loanRate,
      loanInsurance: loanInsurance ?? this.loanInsurance,
      loanOther: loanOther ?? this.loanOther,
      loanFrom: loanFrom ?? this.loanFrom,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (pinned.present) {
      map['pinned'] = Variable<bool>(pinned.value);
    }
    if (closedOn.present) {
      map['closed_on'] = Variable<String>(closedOn.value);
    }
    if (reconciledOn.present) {
      map['reconciled_on'] = Variable<String>(reconciledOn.value);
    }
    if (loanRate.present) {
      map['loan_rate'] = Variable<int>(loanRate.value);
    }
    if (loanInsurance.present) {
      map['loan_insurance'] = Variable<int>(loanInsurance.value);
    }
    if (loanOther.present) {
      map['loan_other'] = Variable<int>(loanOther.value);
    }
    if (loanFrom.present) {
      map['loan_from'] = Variable<String>(loanFrom.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('type: $type, ')
          ..write('deleted: $deleted, ')
          ..write('pinned: $pinned, ')
          ..write('closedOn: $closedOn, ')
          ..write('reconciledOn: $reconciledOn, ')
          ..write('loanRate: $loanRate, ')
          ..write('loanInsurance: $loanInsurance, ')
          ..write('loanOther: $loanOther, ')
          ..write('loanFrom: $loanFrom, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionsTable extends Transactions
    with TableInfo<$TransactionsTable, TransactionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
    'date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _payeeMeta = const VerificationMeta('payee');
  @override
  late final GeneratedColumn<String> payee = GeneratedColumn<String>(
    'payee',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _memoMeta = const VerificationMeta('memo');
  @override
  late final GeneratedColumn<String> memo = GeneratedColumn<String>(
    'memo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _inflowMeta = const VerificationMeta('inflow');
  @override
  late final GeneratedColumn<bool> inflow = GeneratedColumn<bool>(
    'inflow',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("inflow" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _clearedMeta = const VerificationMeta(
    'cleared',
  );
  @override
  late final GeneratedColumn<bool> cleared = GeneratedColumn<bool>(
    'cleared',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("cleared" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _transferIdMeta = const VerificationMeta(
    'transferId',
  );
  @override
  late final GeneratedColumn<String> transferId = GeneratedColumn<String>(
    'transfer_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pendingMeta = const VerificationMeta(
    'pending',
  );
  @override
  late final GeneratedColumn<bool> pending = GeneratedColumn<bool>(
    'pending',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("pending" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _bankLabelMeta = const VerificationMeta(
    'bankLabel',
  );
  @override
  late final GeneratedColumn<String> bankLabel = GeneratedColumn<String>(
    'bank_label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _reconciledMeta = const VerificationMeta(
    'reconciled',
  );
  @override
  late final GeneratedColumn<bool> reconciled = GeneratedColumn<bool>(
    'reconciled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("reconciled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _flagMeta = const VerificationMeta('flag');
  @override
  late final GeneratedColumn<String> flag = GeneratedColumn<String>(
    'flag',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _splitMeta = const VerificationMeta('split');
  @override
  late final GeneratedColumn<String> split = GeneratedColumn<String>(
    'split',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bankReferenceMeta = const VerificationMeta(
    'bankReference',
  );
  @override
  late final GeneratedColumn<String> bankReference = GeneratedColumn<String>(
    'bank_reference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    date,
    payee,
    memo,
    amount,
    categoryId,
    inflow,
    cleared,
    transferId,
    pending,
    bankLabel,
    deleted,
    reconciled,
    flag,
    split,
    bankReference,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transactions';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransactionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    }
    if (data.containsKey('payee')) {
      context.handle(
        _payeeMeta,
        payee.isAcceptableOrUnknown(data['payee']!, _payeeMeta),
      );
    }
    if (data.containsKey('memo')) {
      context.handle(
        _memoMeta,
        memo.isAcceptableOrUnknown(data['memo']!, _memoMeta),
      );
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('inflow')) {
      context.handle(
        _inflowMeta,
        inflow.isAcceptableOrUnknown(data['inflow']!, _inflowMeta),
      );
    }
    if (data.containsKey('cleared')) {
      context.handle(
        _clearedMeta,
        cleared.isAcceptableOrUnknown(data['cleared']!, _clearedMeta),
      );
    }
    if (data.containsKey('transfer_id')) {
      context.handle(
        _transferIdMeta,
        transferId.isAcceptableOrUnknown(data['transfer_id']!, _transferIdMeta),
      );
    }
    if (data.containsKey('pending')) {
      context.handle(
        _pendingMeta,
        pending.isAcceptableOrUnknown(data['pending']!, _pendingMeta),
      );
    }
    if (data.containsKey('bank_label')) {
      context.handle(
        _bankLabelMeta,
        bankLabel.isAcceptableOrUnknown(data['bank_label']!, _bankLabelMeta),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('reconciled')) {
      context.handle(
        _reconciledMeta,
        reconciled.isAcceptableOrUnknown(data['reconciled']!, _reconciledMeta),
      );
    }
    if (data.containsKey('flag')) {
      context.handle(
        _flagMeta,
        flag.isAcceptableOrUnknown(data['flag']!, _flagMeta),
      );
    }
    if (data.containsKey('split')) {
      context.handle(
        _splitMeta,
        split.isAcceptableOrUnknown(data['split']!, _splitMeta),
      );
    }
    if (data.containsKey('bank_reference')) {
      context.handle(
        _bankReferenceMeta,
        bankReference.isAcceptableOrUnknown(
          data['bank_reference']!,
          _bankReferenceMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TransactionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date'],
      ),
      payee: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payee'],
      )!,
      memo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}memo'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      inflow: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}inflow'],
      )!,
      cleared: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}cleared'],
      )!,
      transferId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transfer_id'],
      ),
      pending: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}pending'],
      )!,
      bankLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bank_label'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      reconciled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}reconciled'],
      )!,
      flag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flag'],
      ),
      split: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}split'],
      ),
      bankReference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bank_reference'],
      ),
    );
  }

  @override
  $TransactionsTable createAlias(String alias) {
    return $TransactionsTable(attachedDatabase, alias);
  }
}

class TransactionRow extends DataClass implements Insertable<TransactionRow> {
  final String id;
  final String? accountId;

  /// `YYYY-MM-DD`.
  final String? date;
  final String payee;
  final String memo;

  /// Integer cents; negative for money going out.
  final int amount;
  final String? categoryId;

  /// Income that feeds « à attribuer » instead of a category.
  final bool inflow;

  /// Seen on the bank's statement.
  final bool cleared;

  /// The other half of a transfer: the transaction of the other account,
  /// which carries the opposite amount.
  final String? transferId;

  /// Came from the bank and still waits for the user to approve it. It
  /// already counts in the account and in the budget.
  final bool pending;

  /// The line as the bank wrote it; empty on a transaction entered by hand.
  final String bankLabel;
  final bool deleted;

  /// Cleared and checked against the bank's balance: locked, it can no longer
  /// be uncleared.
  final bool reconciled;

  /// The colour of the marker the user put on it (`red`, `blue`); null
  /// without one.
  final String? flag;

  /// The shares of a transaction split between several categories, as
  /// written by `encodeSplit`; [categoryId] is then null. The whole list is
  /// one field, so that two devices never merge into shares that no longer
  /// add up to [amount].
  final String? split;

  /// The bank's own identifier of the line it sent: an OFX `FITID` or an
  /// Enable Banking `entry_reference`. Null on a transaction entered by
  /// hand, or from a file that writes none.
  final String? bankReference;
  const TransactionRow({
    required this.id,
    this.accountId,
    this.date,
    required this.payee,
    required this.memo,
    required this.amount,
    this.categoryId,
    required this.inflow,
    required this.cleared,
    this.transferId,
    required this.pending,
    required this.bankLabel,
    required this.deleted,
    required this.reconciled,
    this.flag,
    this.split,
    this.bankReference,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    if (!nullToAbsent || date != null) {
      map['date'] = Variable<String>(date);
    }
    map['payee'] = Variable<String>(payee);
    map['memo'] = Variable<String>(memo);
    map['amount'] = Variable<int>(amount);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['inflow'] = Variable<bool>(inflow);
    map['cleared'] = Variable<bool>(cleared);
    if (!nullToAbsent || transferId != null) {
      map['transfer_id'] = Variable<String>(transferId);
    }
    map['pending'] = Variable<bool>(pending);
    map['bank_label'] = Variable<String>(bankLabel);
    map['deleted'] = Variable<bool>(deleted);
    map['reconciled'] = Variable<bool>(reconciled);
    if (!nullToAbsent || flag != null) {
      map['flag'] = Variable<String>(flag);
    }
    if (!nullToAbsent || split != null) {
      map['split'] = Variable<String>(split);
    }
    if (!nullToAbsent || bankReference != null) {
      map['bank_reference'] = Variable<String>(bankReference);
    }
    return map;
  }

  TransactionsCompanion toCompanion(bool nullToAbsent) {
    return TransactionsCompanion(
      id: Value(id),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      date: date == null && nullToAbsent ? const Value.absent() : Value(date),
      payee: Value(payee),
      memo: Value(memo),
      amount: Value(amount),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      inflow: Value(inflow),
      cleared: Value(cleared),
      transferId: transferId == null && nullToAbsent
          ? const Value.absent()
          : Value(transferId),
      pending: Value(pending),
      bankLabel: Value(bankLabel),
      deleted: Value(deleted),
      reconciled: Value(reconciled),
      flag: flag == null && nullToAbsent ? const Value.absent() : Value(flag),
      split: split == null && nullToAbsent
          ? const Value.absent()
          : Value(split),
      bankReference: bankReference == null && nullToAbsent
          ? const Value.absent()
          : Value(bankReference),
    );
  }

  factory TransactionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionRow(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      date: serializer.fromJson<String?>(json['date']),
      payee: serializer.fromJson<String>(json['payee']),
      memo: serializer.fromJson<String>(json['memo']),
      amount: serializer.fromJson<int>(json['amount']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      inflow: serializer.fromJson<bool>(json['inflow']),
      cleared: serializer.fromJson<bool>(json['cleared']),
      transferId: serializer.fromJson<String?>(json['transferId']),
      pending: serializer.fromJson<bool>(json['pending']),
      bankLabel: serializer.fromJson<String>(json['bankLabel']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      reconciled: serializer.fromJson<bool>(json['reconciled']),
      flag: serializer.fromJson<String?>(json['flag']),
      split: serializer.fromJson<String?>(json['split']),
      bankReference: serializer.fromJson<String?>(json['bankReference']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String?>(accountId),
      'date': serializer.toJson<String?>(date),
      'payee': serializer.toJson<String>(payee),
      'memo': serializer.toJson<String>(memo),
      'amount': serializer.toJson<int>(amount),
      'categoryId': serializer.toJson<String?>(categoryId),
      'inflow': serializer.toJson<bool>(inflow),
      'cleared': serializer.toJson<bool>(cleared),
      'transferId': serializer.toJson<String?>(transferId),
      'pending': serializer.toJson<bool>(pending),
      'bankLabel': serializer.toJson<String>(bankLabel),
      'deleted': serializer.toJson<bool>(deleted),
      'reconciled': serializer.toJson<bool>(reconciled),
      'flag': serializer.toJson<String?>(flag),
      'split': serializer.toJson<String?>(split),
      'bankReference': serializer.toJson<String?>(bankReference),
    };
  }

  TransactionRow copyWith({
    String? id,
    Value<String?> accountId = const Value.absent(),
    Value<String?> date = const Value.absent(),
    String? payee,
    String? memo,
    int? amount,
    Value<String?> categoryId = const Value.absent(),
    bool? inflow,
    bool? cleared,
    Value<String?> transferId = const Value.absent(),
    bool? pending,
    String? bankLabel,
    bool? deleted,
    bool? reconciled,
    Value<String?> flag = const Value.absent(),
    Value<String?> split = const Value.absent(),
    Value<String?> bankReference = const Value.absent(),
  }) => TransactionRow(
    id: id ?? this.id,
    accountId: accountId.present ? accountId.value : this.accountId,
    date: date.present ? date.value : this.date,
    payee: payee ?? this.payee,
    memo: memo ?? this.memo,
    amount: amount ?? this.amount,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    inflow: inflow ?? this.inflow,
    cleared: cleared ?? this.cleared,
    transferId: transferId.present ? transferId.value : this.transferId,
    pending: pending ?? this.pending,
    bankLabel: bankLabel ?? this.bankLabel,
    deleted: deleted ?? this.deleted,
    reconciled: reconciled ?? this.reconciled,
    flag: flag.present ? flag.value : this.flag,
    split: split.present ? split.value : this.split,
    bankReference: bankReference.present
        ? bankReference.value
        : this.bankReference,
  );
  TransactionRow copyWithCompanion(TransactionsCompanion data) {
    return TransactionRow(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      date: data.date.present ? data.date.value : this.date,
      payee: data.payee.present ? data.payee.value : this.payee,
      memo: data.memo.present ? data.memo.value : this.memo,
      amount: data.amount.present ? data.amount.value : this.amount,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      inflow: data.inflow.present ? data.inflow.value : this.inflow,
      cleared: data.cleared.present ? data.cleared.value : this.cleared,
      transferId: data.transferId.present
          ? data.transferId.value
          : this.transferId,
      pending: data.pending.present ? data.pending.value : this.pending,
      bankLabel: data.bankLabel.present ? data.bankLabel.value : this.bankLabel,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      reconciled: data.reconciled.present
          ? data.reconciled.value
          : this.reconciled,
      flag: data.flag.present ? data.flag.value : this.flag,
      split: data.split.present ? data.split.value : this.split,
      bankReference: data.bankReference.present
          ? data.bankReference.value
          : this.bankReference,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionRow(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('date: $date, ')
          ..write('payee: $payee, ')
          ..write('memo: $memo, ')
          ..write('amount: $amount, ')
          ..write('categoryId: $categoryId, ')
          ..write('inflow: $inflow, ')
          ..write('cleared: $cleared, ')
          ..write('transferId: $transferId, ')
          ..write('pending: $pending, ')
          ..write('bankLabel: $bankLabel, ')
          ..write('deleted: $deleted, ')
          ..write('reconciled: $reconciled, ')
          ..write('flag: $flag, ')
          ..write('split: $split, ')
          ..write('bankReference: $bankReference')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    date,
    payee,
    memo,
    amount,
    categoryId,
    inflow,
    cleared,
    transferId,
    pending,
    bankLabel,
    deleted,
    reconciled,
    flag,
    split,
    bankReference,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionRow &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.date == this.date &&
          other.payee == this.payee &&
          other.memo == this.memo &&
          other.amount == this.amount &&
          other.categoryId == this.categoryId &&
          other.inflow == this.inflow &&
          other.cleared == this.cleared &&
          other.transferId == this.transferId &&
          other.pending == this.pending &&
          other.bankLabel == this.bankLabel &&
          other.deleted == this.deleted &&
          other.reconciled == this.reconciled &&
          other.flag == this.flag &&
          other.split == this.split &&
          other.bankReference == this.bankReference);
}

class TransactionsCompanion extends UpdateCompanion<TransactionRow> {
  final Value<String> id;
  final Value<String?> accountId;
  final Value<String?> date;
  final Value<String> payee;
  final Value<String> memo;
  final Value<int> amount;
  final Value<String?> categoryId;
  final Value<bool> inflow;
  final Value<bool> cleared;
  final Value<String?> transferId;
  final Value<bool> pending;
  final Value<String> bankLabel;
  final Value<bool> deleted;
  final Value<bool> reconciled;
  final Value<String?> flag;
  final Value<String?> split;
  final Value<String?> bankReference;
  final Value<int> rowid;
  const TransactionsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.date = const Value.absent(),
    this.payee = const Value.absent(),
    this.memo = const Value.absent(),
    this.amount = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.inflow = const Value.absent(),
    this.cleared = const Value.absent(),
    this.transferId = const Value.absent(),
    this.pending = const Value.absent(),
    this.bankLabel = const Value.absent(),
    this.deleted = const Value.absent(),
    this.reconciled = const Value.absent(),
    this.flag = const Value.absent(),
    this.split = const Value.absent(),
    this.bankReference = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionsCompanion.insert({
    required String id,
    this.accountId = const Value.absent(),
    this.date = const Value.absent(),
    this.payee = const Value.absent(),
    this.memo = const Value.absent(),
    this.amount = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.inflow = const Value.absent(),
    this.cleared = const Value.absent(),
    this.transferId = const Value.absent(),
    this.pending = const Value.absent(),
    this.bankLabel = const Value.absent(),
    this.deleted = const Value.absent(),
    this.reconciled = const Value.absent(),
    this.flag = const Value.absent(),
    this.split = const Value.absent(),
    this.bankReference = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<TransactionRow> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<String>? date,
    Expression<String>? payee,
    Expression<String>? memo,
    Expression<int>? amount,
    Expression<String>? categoryId,
    Expression<bool>? inflow,
    Expression<bool>? cleared,
    Expression<String>? transferId,
    Expression<bool>? pending,
    Expression<String>? bankLabel,
    Expression<bool>? deleted,
    Expression<bool>? reconciled,
    Expression<String>? flag,
    Expression<String>? split,
    Expression<String>? bankReference,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (date != null) 'date': date,
      if (payee != null) 'payee': payee,
      if (memo != null) 'memo': memo,
      if (amount != null) 'amount': amount,
      if (categoryId != null) 'category_id': categoryId,
      if (inflow != null) 'inflow': inflow,
      if (cleared != null) 'cleared': cleared,
      if (transferId != null) 'transfer_id': transferId,
      if (pending != null) 'pending': pending,
      if (bankLabel != null) 'bank_label': bankLabel,
      if (deleted != null) 'deleted': deleted,
      if (reconciled != null) 'reconciled': reconciled,
      if (flag != null) 'flag': flag,
      if (split != null) 'split': split,
      if (bankReference != null) 'bank_reference': bankReference,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionsCompanion copyWith({
    Value<String>? id,
    Value<String?>? accountId,
    Value<String?>? date,
    Value<String>? payee,
    Value<String>? memo,
    Value<int>? amount,
    Value<String?>? categoryId,
    Value<bool>? inflow,
    Value<bool>? cleared,
    Value<String?>? transferId,
    Value<bool>? pending,
    Value<String>? bankLabel,
    Value<bool>? deleted,
    Value<bool>? reconciled,
    Value<String?>? flag,
    Value<String?>? split,
    Value<String?>? bankReference,
    Value<int>? rowid,
  }) {
    return TransactionsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      date: date ?? this.date,
      payee: payee ?? this.payee,
      memo: memo ?? this.memo,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      inflow: inflow ?? this.inflow,
      cleared: cleared ?? this.cleared,
      transferId: transferId ?? this.transferId,
      pending: pending ?? this.pending,
      bankLabel: bankLabel ?? this.bankLabel,
      deleted: deleted ?? this.deleted,
      reconciled: reconciled ?? this.reconciled,
      flag: flag ?? this.flag,
      split: split ?? this.split,
      bankReference: bankReference ?? this.bankReference,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (payee.present) {
      map['payee'] = Variable<String>(payee.value);
    }
    if (memo.present) {
      map['memo'] = Variable<String>(memo.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (inflow.present) {
      map['inflow'] = Variable<bool>(inflow.value);
    }
    if (cleared.present) {
      map['cleared'] = Variable<bool>(cleared.value);
    }
    if (transferId.present) {
      map['transfer_id'] = Variable<String>(transferId.value);
    }
    if (pending.present) {
      map['pending'] = Variable<bool>(pending.value);
    }
    if (bankLabel.present) {
      map['bank_label'] = Variable<String>(bankLabel.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (reconciled.present) {
      map['reconciled'] = Variable<bool>(reconciled.value);
    }
    if (flag.present) {
      map['flag'] = Variable<String>(flag.value);
    }
    if (split.present) {
      map['split'] = Variable<String>(split.value);
    }
    if (bankReference.present) {
      map['bank_reference'] = Variable<String>(bankReference.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('date: $date, ')
          ..write('payee: $payee, ')
          ..write('memo: $memo, ')
          ..write('amount: $amount, ')
          ..write('categoryId: $categoryId, ')
          ..write('inflow: $inflow, ')
          ..write('cleared: $cleared, ')
          ..write('transferId: $transferId, ')
          ..write('pending: $pending, ')
          ..write('bankLabel: $bankLabel, ')
          ..write('deleted: $deleted, ')
          ..write('reconciled: $reconciled, ')
          ..write('flag: $flag, ')
          ..write('split: $split, ')
          ..write('bankReference: $bankReference, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ScheduledTransactionsTable extends ScheduledTransactions
    with TableInfo<$ScheduledTransactionsTable, ScheduledRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScheduledTransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
    'date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _payeeMeta = const VerificationMeta('payee');
  @override
  late final GeneratedColumn<String> payee = GeneratedColumn<String>(
    'payee',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _memoMeta = const VerificationMeta('memo');
  @override
  late final GeneratedColumn<String> memo = GeneratedColumn<String>(
    'memo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _inflowMeta = const VerificationMeta('inflow');
  @override
  late final GeneratedColumn<bool> inflow = GeneratedColumn<bool>(
    'inflow',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("inflow" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _transferAccountIdMeta = const VerificationMeta(
    'transferAccountId',
  );
  @override
  late final GeneratedColumn<String> transferAccountId =
      GeneratedColumn<String>(
        'transfer_account_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _everyMeta = const VerificationMeta('every');
  @override
  late final GeneratedColumn<String> every = GeneratedColumn<String>(
    'every',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<int> day = GeneratedColumn<int>(
    'day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _splitMeta = const VerificationMeta('split');
  @override
  late final GeneratedColumn<String> split = GeneratedColumn<String>(
    'split',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _flagMeta = const VerificationMeta('flag');
  @override
  late final GeneratedColumn<String> flag = GeneratedColumn<String>(
    'flag',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    date,
    payee,
    memo,
    amount,
    categoryId,
    inflow,
    transferAccountId,
    every,
    day,
    split,
    flag,
    deleted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'scheduled_transactions';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScheduledRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    }
    if (data.containsKey('payee')) {
      context.handle(
        _payeeMeta,
        payee.isAcceptableOrUnknown(data['payee']!, _payeeMeta),
      );
    }
    if (data.containsKey('memo')) {
      context.handle(
        _memoMeta,
        memo.isAcceptableOrUnknown(data['memo']!, _memoMeta),
      );
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('inflow')) {
      context.handle(
        _inflowMeta,
        inflow.isAcceptableOrUnknown(data['inflow']!, _inflowMeta),
      );
    }
    if (data.containsKey('transfer_account_id')) {
      context.handle(
        _transferAccountIdMeta,
        transferAccountId.isAcceptableOrUnknown(
          data['transfer_account_id']!,
          _transferAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('every')) {
      context.handle(
        _everyMeta,
        every.isAcceptableOrUnknown(data['every']!, _everyMeta),
      );
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    }
    if (data.containsKey('split')) {
      context.handle(
        _splitMeta,
        split.isAcceptableOrUnknown(data['split']!, _splitMeta),
      );
    }
    if (data.containsKey('flag')) {
      context.handle(
        _flagMeta,
        flag.isAcceptableOrUnknown(data['flag']!, _flagMeta),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScheduledRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduledRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date'],
      ),
      payee: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payee'],
      )!,
      memo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}memo'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      inflow: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}inflow'],
      )!,
      transferAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transfer_account_id'],
      ),
      every: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}every'],
      ),
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day'],
      ),
      split: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}split'],
      ),
      flag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flag'],
      ),
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
    );
  }

  @override
  $ScheduledTransactionsTable createAlias(String alias) {
    return $ScheduledTransactionsTable(attachedDatabase, alias);
  }
}

class ScheduledRow extends DataClass implements Insertable<ScheduledRow> {
  final String id;
  final String? accountId;

  /// `YYYY-MM-DD` of the next occurrence.
  final String? date;
  final String payee;
  final String memo;

  /// Integer cents; negative for money leaving [accountId].
  final int amount;
  final String? categoryId;
  final bool inflow;

  /// The account money goes to when this is a transfer.
  final String? transferAccountId;

  /// A [Repeat] name; null for a transaction that happens once.
  final String? every;

  /// The day of the month the user chose. Monthly occurrences fall back to
  /// the last day of shorter months, and come back to this one after.
  final int? day;

  /// Given to each occurrence, as [Transactions.split].
  final String? split;

  /// Given to each occurrence, as [Transactions.flag].
  final String? flag;
  final bool deleted;
  const ScheduledRow({
    required this.id,
    this.accountId,
    this.date,
    required this.payee,
    required this.memo,
    required this.amount,
    this.categoryId,
    required this.inflow,
    this.transferAccountId,
    this.every,
    this.day,
    this.split,
    this.flag,
    required this.deleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    if (!nullToAbsent || date != null) {
      map['date'] = Variable<String>(date);
    }
    map['payee'] = Variable<String>(payee);
    map['memo'] = Variable<String>(memo);
    map['amount'] = Variable<int>(amount);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['inflow'] = Variable<bool>(inflow);
    if (!nullToAbsent || transferAccountId != null) {
      map['transfer_account_id'] = Variable<String>(transferAccountId);
    }
    if (!nullToAbsent || every != null) {
      map['every'] = Variable<String>(every);
    }
    if (!nullToAbsent || day != null) {
      map['day'] = Variable<int>(day);
    }
    if (!nullToAbsent || split != null) {
      map['split'] = Variable<String>(split);
    }
    if (!nullToAbsent || flag != null) {
      map['flag'] = Variable<String>(flag);
    }
    map['deleted'] = Variable<bool>(deleted);
    return map;
  }

  ScheduledTransactionsCompanion toCompanion(bool nullToAbsent) {
    return ScheduledTransactionsCompanion(
      id: Value(id),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      date: date == null && nullToAbsent ? const Value.absent() : Value(date),
      payee: Value(payee),
      memo: Value(memo),
      amount: Value(amount),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      inflow: Value(inflow),
      transferAccountId: transferAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(transferAccountId),
      every: every == null && nullToAbsent
          ? const Value.absent()
          : Value(every),
      day: day == null && nullToAbsent ? const Value.absent() : Value(day),
      split: split == null && nullToAbsent
          ? const Value.absent()
          : Value(split),
      flag: flag == null && nullToAbsent ? const Value.absent() : Value(flag),
      deleted: Value(deleted),
    );
  }

  factory ScheduledRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduledRow(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      date: serializer.fromJson<String?>(json['date']),
      payee: serializer.fromJson<String>(json['payee']),
      memo: serializer.fromJson<String>(json['memo']),
      amount: serializer.fromJson<int>(json['amount']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      inflow: serializer.fromJson<bool>(json['inflow']),
      transferAccountId: serializer.fromJson<String?>(
        json['transferAccountId'],
      ),
      every: serializer.fromJson<String?>(json['every']),
      day: serializer.fromJson<int?>(json['day']),
      split: serializer.fromJson<String?>(json['split']),
      flag: serializer.fromJson<String?>(json['flag']),
      deleted: serializer.fromJson<bool>(json['deleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String?>(accountId),
      'date': serializer.toJson<String?>(date),
      'payee': serializer.toJson<String>(payee),
      'memo': serializer.toJson<String>(memo),
      'amount': serializer.toJson<int>(amount),
      'categoryId': serializer.toJson<String?>(categoryId),
      'inflow': serializer.toJson<bool>(inflow),
      'transferAccountId': serializer.toJson<String?>(transferAccountId),
      'every': serializer.toJson<String?>(every),
      'day': serializer.toJson<int?>(day),
      'split': serializer.toJson<String?>(split),
      'flag': serializer.toJson<String?>(flag),
      'deleted': serializer.toJson<bool>(deleted),
    };
  }

  ScheduledRow copyWith({
    String? id,
    Value<String?> accountId = const Value.absent(),
    Value<String?> date = const Value.absent(),
    String? payee,
    String? memo,
    int? amount,
    Value<String?> categoryId = const Value.absent(),
    bool? inflow,
    Value<String?> transferAccountId = const Value.absent(),
    Value<String?> every = const Value.absent(),
    Value<int?> day = const Value.absent(),
    Value<String?> split = const Value.absent(),
    Value<String?> flag = const Value.absent(),
    bool? deleted,
  }) => ScheduledRow(
    id: id ?? this.id,
    accountId: accountId.present ? accountId.value : this.accountId,
    date: date.present ? date.value : this.date,
    payee: payee ?? this.payee,
    memo: memo ?? this.memo,
    amount: amount ?? this.amount,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    inflow: inflow ?? this.inflow,
    transferAccountId: transferAccountId.present
        ? transferAccountId.value
        : this.transferAccountId,
    every: every.present ? every.value : this.every,
    day: day.present ? day.value : this.day,
    split: split.present ? split.value : this.split,
    flag: flag.present ? flag.value : this.flag,
    deleted: deleted ?? this.deleted,
  );
  ScheduledRow copyWithCompanion(ScheduledTransactionsCompanion data) {
    return ScheduledRow(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      date: data.date.present ? data.date.value : this.date,
      payee: data.payee.present ? data.payee.value : this.payee,
      memo: data.memo.present ? data.memo.value : this.memo,
      amount: data.amount.present ? data.amount.value : this.amount,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      inflow: data.inflow.present ? data.inflow.value : this.inflow,
      transferAccountId: data.transferAccountId.present
          ? data.transferAccountId.value
          : this.transferAccountId,
      every: data.every.present ? data.every.value : this.every,
      day: data.day.present ? data.day.value : this.day,
      split: data.split.present ? data.split.value : this.split,
      flag: data.flag.present ? data.flag.value : this.flag,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledRow(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('date: $date, ')
          ..write('payee: $payee, ')
          ..write('memo: $memo, ')
          ..write('amount: $amount, ')
          ..write('categoryId: $categoryId, ')
          ..write('inflow: $inflow, ')
          ..write('transferAccountId: $transferAccountId, ')
          ..write('every: $every, ')
          ..write('day: $day, ')
          ..write('split: $split, ')
          ..write('flag: $flag, ')
          ..write('deleted: $deleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    date,
    payee,
    memo,
    amount,
    categoryId,
    inflow,
    transferAccountId,
    every,
    day,
    split,
    flag,
    deleted,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduledRow &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.date == this.date &&
          other.payee == this.payee &&
          other.memo == this.memo &&
          other.amount == this.amount &&
          other.categoryId == this.categoryId &&
          other.inflow == this.inflow &&
          other.transferAccountId == this.transferAccountId &&
          other.every == this.every &&
          other.day == this.day &&
          other.split == this.split &&
          other.flag == this.flag &&
          other.deleted == this.deleted);
}

class ScheduledTransactionsCompanion extends UpdateCompanion<ScheduledRow> {
  final Value<String> id;
  final Value<String?> accountId;
  final Value<String?> date;
  final Value<String> payee;
  final Value<String> memo;
  final Value<int> amount;
  final Value<String?> categoryId;
  final Value<bool> inflow;
  final Value<String?> transferAccountId;
  final Value<String?> every;
  final Value<int?> day;
  final Value<String?> split;
  final Value<String?> flag;
  final Value<bool> deleted;
  final Value<int> rowid;
  const ScheduledTransactionsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.date = const Value.absent(),
    this.payee = const Value.absent(),
    this.memo = const Value.absent(),
    this.amount = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.inflow = const Value.absent(),
    this.transferAccountId = const Value.absent(),
    this.every = const Value.absent(),
    this.day = const Value.absent(),
    this.split = const Value.absent(),
    this.flag = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ScheduledTransactionsCompanion.insert({
    required String id,
    this.accountId = const Value.absent(),
    this.date = const Value.absent(),
    this.payee = const Value.absent(),
    this.memo = const Value.absent(),
    this.amount = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.inflow = const Value.absent(),
    this.transferAccountId = const Value.absent(),
    this.every = const Value.absent(),
    this.day = const Value.absent(),
    this.split = const Value.absent(),
    this.flag = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<ScheduledRow> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<String>? date,
    Expression<String>? payee,
    Expression<String>? memo,
    Expression<int>? amount,
    Expression<String>? categoryId,
    Expression<bool>? inflow,
    Expression<String>? transferAccountId,
    Expression<String>? every,
    Expression<int>? day,
    Expression<String>? split,
    Expression<String>? flag,
    Expression<bool>? deleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (date != null) 'date': date,
      if (payee != null) 'payee': payee,
      if (memo != null) 'memo': memo,
      if (amount != null) 'amount': amount,
      if (categoryId != null) 'category_id': categoryId,
      if (inflow != null) 'inflow': inflow,
      if (transferAccountId != null) 'transfer_account_id': transferAccountId,
      if (every != null) 'every': every,
      if (day != null) 'day': day,
      if (split != null) 'split': split,
      if (flag != null) 'flag': flag,
      if (deleted != null) 'deleted': deleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ScheduledTransactionsCompanion copyWith({
    Value<String>? id,
    Value<String?>? accountId,
    Value<String?>? date,
    Value<String>? payee,
    Value<String>? memo,
    Value<int>? amount,
    Value<String?>? categoryId,
    Value<bool>? inflow,
    Value<String?>? transferAccountId,
    Value<String?>? every,
    Value<int?>? day,
    Value<String?>? split,
    Value<String?>? flag,
    Value<bool>? deleted,
    Value<int>? rowid,
  }) {
    return ScheduledTransactionsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      date: date ?? this.date,
      payee: payee ?? this.payee,
      memo: memo ?? this.memo,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      inflow: inflow ?? this.inflow,
      transferAccountId: transferAccountId ?? this.transferAccountId,
      every: every ?? this.every,
      day: day ?? this.day,
      split: split ?? this.split,
      flag: flag ?? this.flag,
      deleted: deleted ?? this.deleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (payee.present) {
      map['payee'] = Variable<String>(payee.value);
    }
    if (memo.present) {
      map['memo'] = Variable<String>(memo.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (inflow.present) {
      map['inflow'] = Variable<bool>(inflow.value);
    }
    if (transferAccountId.present) {
      map['transfer_account_id'] = Variable<String>(transferAccountId.value);
    }
    if (every.present) {
      map['every'] = Variable<String>(every.value);
    }
    if (day.present) {
      map['day'] = Variable<int>(day.value);
    }
    if (split.present) {
      map['split'] = Variable<String>(split.value);
    }
    if (flag.present) {
      map['flag'] = Variable<String>(flag.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledTransactionsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('date: $date, ')
          ..write('payee: $payee, ')
          ..write('memo: $memo, ')
          ..write('amount: $amount, ')
          ..write('categoryId: $categoryId, ')
          ..write('inflow: $inflow, ')
          ..write('transferAccountId: $transferAccountId, ')
          ..write('every: $every, ')
          ..write('day: $day, ')
          ..write('split: $split, ')
          ..write('flag: $flag, ')
          ..write('deleted: $deleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BudgetSettingsTable extends BudgetSettings
    with TableInfo<$BudgetSettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budget_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      ),
    );
  }

  @override
  $BudgetSettingsTable createAlias(String alias) {
    return $BudgetSettingsTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String id;
  final String? value;
  const SettingRow({required this.id, this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || value != null) {
      map['value'] = Variable<String>(value);
    }
    return map;
  }

  BudgetSettingsCompanion toCompanion(bool nullToAbsent) {
    return BudgetSettingsCompanion(
      id: Value(id),
      value: value == null && nullToAbsent
          ? const Value.absent()
          : Value(value),
    );
  }

  factory SettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      id: serializer.fromJson<String>(json['id']),
      value: serializer.fromJson<String?>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'value': serializer.toJson<String?>(value),
    };
  }

  SettingRow copyWith({
    String? id,
    Value<String?> value = const Value.absent(),
  }) => SettingRow(
    id: id ?? this.id,
    value: value.present ? value.value : this.value,
  );
  SettingRow copyWithCompanion(BudgetSettingsCompanion data) {
    return SettingRow(
      id: data.id.present ? data.id.value : this.id,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('id: $id, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow && other.id == this.id && other.value == this.value);
}

class BudgetSettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> id;
  final Value<String?> value;
  final Value<int> rowid;
  const BudgetSettingsCompanion({
    this.id = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BudgetSettingsCompanion.insert({
    required String id,
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<SettingRow> custom({
    Expression<String>? id,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BudgetSettingsCompanion copyWith({
    Value<String>? id,
    Value<String?>? value,
    Value<int>? rowid,
  }) {
    return BudgetSettingsCompanion(
      id: id ?? this.id,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BudgetSettingsCompanion(')
          ..write('id: $id, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PayeesTable extends Payees with TableInfo<$PayeesTable, PayeeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PayeesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _labelContainsMeta = const VerificationMeta(
    'labelContains',
  );
  @override
  late final GeneratedColumn<String> labelContains = GeneratedColumn<String>(
    'label_contains',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _suggestMeta = const VerificationMeta(
    'suggest',
  );
  @override
  late final GeneratedColumn<bool> suggest = GeneratedColumn<bool>(
    'suggest',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("suggest" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _fromLabelMeta = const VerificationMeta(
    'fromLabel',
  );
  @override
  late final GeneratedColumn<bool> fromLabel = GeneratedColumn<bool>(
    'from_label',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("from_label" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    categoryId,
    labelContains,
    suggest,
    fromLabel,
    deleted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'payees';
  @override
  VerificationContext validateIntegrity(
    Insertable<PayeeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('label_contains')) {
      context.handle(
        _labelContainsMeta,
        labelContains.isAcceptableOrUnknown(
          data['label_contains']!,
          _labelContainsMeta,
        ),
      );
    }
    if (data.containsKey('suggest')) {
      context.handle(
        _suggestMeta,
        suggest.isAcceptableOrUnknown(data['suggest']!, _suggestMeta),
      );
    }
    if (data.containsKey('from_label')) {
      context.handle(
        _fromLabelMeta,
        fromLabel.isAcceptableOrUnknown(data['from_label']!, _fromLabelMeta),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PayeeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PayeeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      labelContains: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label_contains'],
      ),
      suggest: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}suggest'],
      )!,
      fromLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}from_label'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
    );
  }

  @override
  $PayeesTable createAlias(String alias) {
    return $PayeesTable(attachedDatabase, alias);
  }
}

class PayeeRow extends DataClass implements Insertable<PayeeRow> {
  final String id;
  final String name;

  /// Proposed when this payee is chosen in the transaction form, and given
  /// to the bank lines its rule catches.
  final String? categoryId;

  /// The single rule of schema 12 and earlier, which became a
  /// [PayeeRules] row: read only to move it there.
  final String? labelContains;

  /// Offered among the suggestions of the transaction form.
  final bool suggest;

  /// Named after a bank label and never renamed: its rule files the lines it
  /// catches, and each keeps its own label as its payee.
  final bool fromLabel;
  final bool deleted;
  const PayeeRow({
    required this.id,
    required this.name,
    this.categoryId,
    this.labelContains,
    required this.suggest,
    required this.fromLabel,
    required this.deleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    if (!nullToAbsent || labelContains != null) {
      map['label_contains'] = Variable<String>(labelContains);
    }
    map['suggest'] = Variable<bool>(suggest);
    map['from_label'] = Variable<bool>(fromLabel);
    map['deleted'] = Variable<bool>(deleted);
    return map;
  }

  PayeesCompanion toCompanion(bool nullToAbsent) {
    return PayeesCompanion(
      id: Value(id),
      name: Value(name),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      labelContains: labelContains == null && nullToAbsent
          ? const Value.absent()
          : Value(labelContains),
      suggest: Value(suggest),
      fromLabel: Value(fromLabel),
      deleted: Value(deleted),
    );
  }

  factory PayeeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PayeeRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      labelContains: serializer.fromJson<String?>(json['labelContains']),
      suggest: serializer.fromJson<bool>(json['suggest']),
      fromLabel: serializer.fromJson<bool>(json['fromLabel']),
      deleted: serializer.fromJson<bool>(json['deleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'categoryId': serializer.toJson<String?>(categoryId),
      'labelContains': serializer.toJson<String?>(labelContains),
      'suggest': serializer.toJson<bool>(suggest),
      'fromLabel': serializer.toJson<bool>(fromLabel),
      'deleted': serializer.toJson<bool>(deleted),
    };
  }

  PayeeRow copyWith({
    String? id,
    String? name,
    Value<String?> categoryId = const Value.absent(),
    Value<String?> labelContains = const Value.absent(),
    bool? suggest,
    bool? fromLabel,
    bool? deleted,
  }) => PayeeRow(
    id: id ?? this.id,
    name: name ?? this.name,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    labelContains: labelContains.present
        ? labelContains.value
        : this.labelContains,
    suggest: suggest ?? this.suggest,
    fromLabel: fromLabel ?? this.fromLabel,
    deleted: deleted ?? this.deleted,
  );
  PayeeRow copyWithCompanion(PayeesCompanion data) {
    return PayeeRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      labelContains: data.labelContains.present
          ? data.labelContains.value
          : this.labelContains,
      suggest: data.suggest.present ? data.suggest.value : this.suggest,
      fromLabel: data.fromLabel.present ? data.fromLabel.value : this.fromLabel,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PayeeRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('categoryId: $categoryId, ')
          ..write('labelContains: $labelContains, ')
          ..write('suggest: $suggest, ')
          ..write('fromLabel: $fromLabel, ')
          ..write('deleted: $deleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    categoryId,
    labelContains,
    suggest,
    fromLabel,
    deleted,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PayeeRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.categoryId == this.categoryId &&
          other.labelContains == this.labelContains &&
          other.suggest == this.suggest &&
          other.fromLabel == this.fromLabel &&
          other.deleted == this.deleted);
}

class PayeesCompanion extends UpdateCompanion<PayeeRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> categoryId;
  final Value<String?> labelContains;
  final Value<bool> suggest;
  final Value<bool> fromLabel;
  final Value<bool> deleted;
  final Value<int> rowid;
  const PayeesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.labelContains = const Value.absent(),
    this.suggest = const Value.absent(),
    this.fromLabel = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PayeesCompanion.insert({
    required String id,
    this.name = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.labelContains = const Value.absent(),
    this.suggest = const Value.absent(),
    this.fromLabel = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<PayeeRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? categoryId,
    Expression<String>? labelContains,
    Expression<bool>? suggest,
    Expression<bool>? fromLabel,
    Expression<bool>? deleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (categoryId != null) 'category_id': categoryId,
      if (labelContains != null) 'label_contains': labelContains,
      if (suggest != null) 'suggest': suggest,
      if (fromLabel != null) 'from_label': fromLabel,
      if (deleted != null) 'deleted': deleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PayeesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? categoryId,
    Value<String?>? labelContains,
    Value<bool>? suggest,
    Value<bool>? fromLabel,
    Value<bool>? deleted,
    Value<int>? rowid,
  }) {
    return PayeesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      labelContains: labelContains ?? this.labelContains,
      suggest: suggest ?? this.suggest,
      fromLabel: fromLabel ?? this.fromLabel,
      deleted: deleted ?? this.deleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (labelContains.present) {
      map['label_contains'] = Variable<String>(labelContains.value);
    }
    if (suggest.present) {
      map['suggest'] = Variable<bool>(suggest.value);
    }
    if (fromLabel.present) {
      map['from_label'] = Variable<bool>(fromLabel.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PayeesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('categoryId: $categoryId, ')
          ..write('labelContains: $labelContains, ')
          ..write('suggest: $suggest, ')
          ..write('fromLabel: $fromLabel, ')
          ..write('deleted: $deleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PayeeRulesTable extends PayeeRules
    with TableInfo<$PayeeRulesTable, PayeeRuleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PayeeRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payeeIdMeta = const VerificationMeta(
    'payeeId',
  );
  @override
  late final GeneratedColumn<String> payeeId = GeneratedColumn<String>(
    'payee_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('contains'),
  );
  static const VerificationMeta _patternMeta = const VerificationMeta(
    'pattern',
  );
  @override
  late final GeneratedColumn<String> pattern = GeneratedColumn<String>(
    'pattern',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amountMinMeta = const VerificationMeta(
    'amountMin',
  );
  @override
  late final GeneratedColumn<int> amountMin = GeneratedColumn<int>(
    'amount_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amountMaxMeta = const VerificationMeta(
    'amountMax',
  );
  @override
  late final GeneratedColumn<int> amountMax = GeneratedColumn<int>(
    'amount_max',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    payeeId,
    kind,
    pattern,
    accountId,
    amountMin,
    amountMax,
    deleted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'payee_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<PayeeRuleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('payee_id')) {
      context.handle(
        _payeeIdMeta,
        payeeId.isAcceptableOrUnknown(data['payee_id']!, _payeeIdMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('pattern')) {
      context.handle(
        _patternMeta,
        pattern.isAcceptableOrUnknown(data['pattern']!, _patternMeta),
      );
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('amount_min')) {
      context.handle(
        _amountMinMeta,
        amountMin.isAcceptableOrUnknown(data['amount_min']!, _amountMinMeta),
      );
    }
    if (data.containsKey('amount_max')) {
      context.handle(
        _amountMaxMeta,
        amountMax.isAcceptableOrUnknown(data['amount_max']!, _amountMaxMeta),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PayeeRuleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PayeeRuleRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      payeeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payee_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      pattern: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pattern'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      amountMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_min'],
      ),
      amountMax: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_max'],
      ),
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
    );
  }

  @override
  $PayeeRulesTable createAlias(String alias) {
    return $PayeeRulesTable(attachedDatabase, alias);
  }
}

class PayeeRuleRow extends DataClass implements Insertable<PayeeRuleRow> {
  final String id;
  final String payeeId;

  /// How [pattern] reads the label: contains, startsWith, endsWith, equals
  /// or regex.
  final String kind;
  final String pattern;
  final String? accountId;

  /// Bounds, in cents, of the amount's size whatever its sign.
  final int? amountMin;
  final int? amountMax;
  final bool deleted;
  const PayeeRuleRow({
    required this.id,
    required this.payeeId,
    required this.kind,
    required this.pattern,
    this.accountId,
    this.amountMin,
    this.amountMax,
    required this.deleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payee_id'] = Variable<String>(payeeId);
    map['kind'] = Variable<String>(kind);
    map['pattern'] = Variable<String>(pattern);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    if (!nullToAbsent || amountMin != null) {
      map['amount_min'] = Variable<int>(amountMin);
    }
    if (!nullToAbsent || amountMax != null) {
      map['amount_max'] = Variable<int>(amountMax);
    }
    map['deleted'] = Variable<bool>(deleted);
    return map;
  }

  PayeeRulesCompanion toCompanion(bool nullToAbsent) {
    return PayeeRulesCompanion(
      id: Value(id),
      payeeId: Value(payeeId),
      kind: Value(kind),
      pattern: Value(pattern),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      amountMin: amountMin == null && nullToAbsent
          ? const Value.absent()
          : Value(amountMin),
      amountMax: amountMax == null && nullToAbsent
          ? const Value.absent()
          : Value(amountMax),
      deleted: Value(deleted),
    );
  }

  factory PayeeRuleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PayeeRuleRow(
      id: serializer.fromJson<String>(json['id']),
      payeeId: serializer.fromJson<String>(json['payeeId']),
      kind: serializer.fromJson<String>(json['kind']),
      pattern: serializer.fromJson<String>(json['pattern']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      amountMin: serializer.fromJson<int?>(json['amountMin']),
      amountMax: serializer.fromJson<int?>(json['amountMax']),
      deleted: serializer.fromJson<bool>(json['deleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'payeeId': serializer.toJson<String>(payeeId),
      'kind': serializer.toJson<String>(kind),
      'pattern': serializer.toJson<String>(pattern),
      'accountId': serializer.toJson<String?>(accountId),
      'amountMin': serializer.toJson<int?>(amountMin),
      'amountMax': serializer.toJson<int?>(amountMax),
      'deleted': serializer.toJson<bool>(deleted),
    };
  }

  PayeeRuleRow copyWith({
    String? id,
    String? payeeId,
    String? kind,
    String? pattern,
    Value<String?> accountId = const Value.absent(),
    Value<int?> amountMin = const Value.absent(),
    Value<int?> amountMax = const Value.absent(),
    bool? deleted,
  }) => PayeeRuleRow(
    id: id ?? this.id,
    payeeId: payeeId ?? this.payeeId,
    kind: kind ?? this.kind,
    pattern: pattern ?? this.pattern,
    accountId: accountId.present ? accountId.value : this.accountId,
    amountMin: amountMin.present ? amountMin.value : this.amountMin,
    amountMax: amountMax.present ? amountMax.value : this.amountMax,
    deleted: deleted ?? this.deleted,
  );
  PayeeRuleRow copyWithCompanion(PayeeRulesCompanion data) {
    return PayeeRuleRow(
      id: data.id.present ? data.id.value : this.id,
      payeeId: data.payeeId.present ? data.payeeId.value : this.payeeId,
      kind: data.kind.present ? data.kind.value : this.kind,
      pattern: data.pattern.present ? data.pattern.value : this.pattern,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      amountMin: data.amountMin.present ? data.amountMin.value : this.amountMin,
      amountMax: data.amountMax.present ? data.amountMax.value : this.amountMax,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PayeeRuleRow(')
          ..write('id: $id, ')
          ..write('payeeId: $payeeId, ')
          ..write('kind: $kind, ')
          ..write('pattern: $pattern, ')
          ..write('accountId: $accountId, ')
          ..write('amountMin: $amountMin, ')
          ..write('amountMax: $amountMax, ')
          ..write('deleted: $deleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    payeeId,
    kind,
    pattern,
    accountId,
    amountMin,
    amountMax,
    deleted,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PayeeRuleRow &&
          other.id == this.id &&
          other.payeeId == this.payeeId &&
          other.kind == this.kind &&
          other.pattern == this.pattern &&
          other.accountId == this.accountId &&
          other.amountMin == this.amountMin &&
          other.amountMax == this.amountMax &&
          other.deleted == this.deleted);
}

class PayeeRulesCompanion extends UpdateCompanion<PayeeRuleRow> {
  final Value<String> id;
  final Value<String> payeeId;
  final Value<String> kind;
  final Value<String> pattern;
  final Value<String?> accountId;
  final Value<int?> amountMin;
  final Value<int?> amountMax;
  final Value<bool> deleted;
  final Value<int> rowid;
  const PayeeRulesCompanion({
    this.id = const Value.absent(),
    this.payeeId = const Value.absent(),
    this.kind = const Value.absent(),
    this.pattern = const Value.absent(),
    this.accountId = const Value.absent(),
    this.amountMin = const Value.absent(),
    this.amountMax = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PayeeRulesCompanion.insert({
    required String id,
    this.payeeId = const Value.absent(),
    this.kind = const Value.absent(),
    this.pattern = const Value.absent(),
    this.accountId = const Value.absent(),
    this.amountMin = const Value.absent(),
    this.amountMax = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<PayeeRuleRow> custom({
    Expression<String>? id,
    Expression<String>? payeeId,
    Expression<String>? kind,
    Expression<String>? pattern,
    Expression<String>? accountId,
    Expression<int>? amountMin,
    Expression<int>? amountMax,
    Expression<bool>? deleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payeeId != null) 'payee_id': payeeId,
      if (kind != null) 'kind': kind,
      if (pattern != null) 'pattern': pattern,
      if (accountId != null) 'account_id': accountId,
      if (amountMin != null) 'amount_min': amountMin,
      if (amountMax != null) 'amount_max': amountMax,
      if (deleted != null) 'deleted': deleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PayeeRulesCompanion copyWith({
    Value<String>? id,
    Value<String>? payeeId,
    Value<String>? kind,
    Value<String>? pattern,
    Value<String?>? accountId,
    Value<int?>? amountMin,
    Value<int?>? amountMax,
    Value<bool>? deleted,
    Value<int>? rowid,
  }) {
    return PayeeRulesCompanion(
      id: id ?? this.id,
      payeeId: payeeId ?? this.payeeId,
      kind: kind ?? this.kind,
      pattern: pattern ?? this.pattern,
      accountId: accountId ?? this.accountId,
      amountMin: amountMin ?? this.amountMin,
      amountMax: amountMax ?? this.amountMax,
      deleted: deleted ?? this.deleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (payeeId.present) {
      map['payee_id'] = Variable<String>(payeeId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (pattern.present) {
      map['pattern'] = Variable<String>(pattern.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (amountMin.present) {
      map['amount_min'] = Variable<int>(amountMin.value);
    }
    if (amountMax.present) {
      map['amount_max'] = Variable<int>(amountMax.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PayeeRulesCompanion(')
          ..write('id: $id, ')
          ..write('payeeId: $payeeId, ')
          ..write('kind: $kind, ')
          ..write('pattern: $pattern, ')
          ..write('accountId: $accountId, ')
          ..write('amountMin: $amountMin, ')
          ..write('amountMax: $amountMax, ')
          ..write('deleted: $deleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BankConnectionsTable extends BankConnections
    with TableInfo<$BankConnectionsTable, BankConnectionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BankConnectionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bankMeta = const VerificationMeta('bank');
  @override
  late final GeneratedColumn<String> bank = GeneratedColumn<String>(
    'bank',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _countryMeta = const VerificationMeta(
    'country',
  );
  @override
  late final GeneratedColumn<String> country = GeneratedColumn<String>(
    'country',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _validUntilMeta = const VerificationMeta(
    'validUntil',
  );
  @override
  late final GeneratedColumn<String> validUntil = GeneratedColumn<String>(
    'valid_until',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _consentDaysMeta = const VerificationMeta(
    'consentDays',
  );
  @override
  late final GeneratedColumn<int> consentDays = GeneratedColumn<int>(
    'consent_days',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _frequencyMeta = const VerificationMeta(
    'frequency',
  );
  @override
  late final GeneratedColumn<String> frequency = GeneratedColumn<String>(
    'frequency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('every6h'),
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bank,
    country,
    sessionId,
    validUntil,
    consentDays,
    frequency,
    deleted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bank_connections';
  @override
  VerificationContext validateIntegrity(
    Insertable<BankConnectionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('bank')) {
      context.handle(
        _bankMeta,
        bank.isAcceptableOrUnknown(data['bank']!, _bankMeta),
      );
    }
    if (data.containsKey('country')) {
      context.handle(
        _countryMeta,
        country.isAcceptableOrUnknown(data['country']!, _countryMeta),
      );
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    }
    if (data.containsKey('valid_until')) {
      context.handle(
        _validUntilMeta,
        validUntil.isAcceptableOrUnknown(data['valid_until']!, _validUntilMeta),
      );
    }
    if (data.containsKey('consent_days')) {
      context.handle(
        _consentDaysMeta,
        consentDays.isAcceptableOrUnknown(
          data['consent_days']!,
          _consentDaysMeta,
        ),
      );
    }
    if (data.containsKey('frequency')) {
      context.handle(
        _frequencyMeta,
        frequency.isAcceptableOrUnknown(data['frequency']!, _frequencyMeta),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BankConnectionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BankConnectionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      bank: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bank'],
      )!,
      country: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}country'],
      ),
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      ),
      validUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}valid_until'],
      ),
      consentDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}consent_days'],
      ),
      frequency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}frequency'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
    );
  }

  @override
  $BankConnectionsTable createAlias(String alias) {
    return $BankConnectionsTable(attachedDatabase, alias);
  }
}

class BankConnectionRow extends DataClass
    implements Insertable<BankConnectionRow> {
  final String id;

  /// The bank as the aggregator names it.
  final String bank;

  /// Two-letter ISO 3166 code.
  final String? country;
  final String? sessionId;

  /// UTC ISO 8601 date-time the consent ends at.
  final String? validUntil;

  /// How many days the consent was granted for.
  final int? consentDays;

  /// A [BankFrequency] name.
  final String frequency;
  final bool deleted;
  const BankConnectionRow({
    required this.id,
    required this.bank,
    this.country,
    this.sessionId,
    this.validUntil,
    this.consentDays,
    required this.frequency,
    required this.deleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['bank'] = Variable<String>(bank);
    if (!nullToAbsent || country != null) {
      map['country'] = Variable<String>(country);
    }
    if (!nullToAbsent || sessionId != null) {
      map['session_id'] = Variable<String>(sessionId);
    }
    if (!nullToAbsent || validUntil != null) {
      map['valid_until'] = Variable<String>(validUntil);
    }
    if (!nullToAbsent || consentDays != null) {
      map['consent_days'] = Variable<int>(consentDays);
    }
    map['frequency'] = Variable<String>(frequency);
    map['deleted'] = Variable<bool>(deleted);
    return map;
  }

  BankConnectionsCompanion toCompanion(bool nullToAbsent) {
    return BankConnectionsCompanion(
      id: Value(id),
      bank: Value(bank),
      country: country == null && nullToAbsent
          ? const Value.absent()
          : Value(country),
      sessionId: sessionId == null && nullToAbsent
          ? const Value.absent()
          : Value(sessionId),
      validUntil: validUntil == null && nullToAbsent
          ? const Value.absent()
          : Value(validUntil),
      consentDays: consentDays == null && nullToAbsent
          ? const Value.absent()
          : Value(consentDays),
      frequency: Value(frequency),
      deleted: Value(deleted),
    );
  }

  factory BankConnectionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BankConnectionRow(
      id: serializer.fromJson<String>(json['id']),
      bank: serializer.fromJson<String>(json['bank']),
      country: serializer.fromJson<String?>(json['country']),
      sessionId: serializer.fromJson<String?>(json['sessionId']),
      validUntil: serializer.fromJson<String?>(json['validUntil']),
      consentDays: serializer.fromJson<int?>(json['consentDays']),
      frequency: serializer.fromJson<String>(json['frequency']),
      deleted: serializer.fromJson<bool>(json['deleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'bank': serializer.toJson<String>(bank),
      'country': serializer.toJson<String?>(country),
      'sessionId': serializer.toJson<String?>(sessionId),
      'validUntil': serializer.toJson<String?>(validUntil),
      'consentDays': serializer.toJson<int?>(consentDays),
      'frequency': serializer.toJson<String>(frequency),
      'deleted': serializer.toJson<bool>(deleted),
    };
  }

  BankConnectionRow copyWith({
    String? id,
    String? bank,
    Value<String?> country = const Value.absent(),
    Value<String?> sessionId = const Value.absent(),
    Value<String?> validUntil = const Value.absent(),
    Value<int?> consentDays = const Value.absent(),
    String? frequency,
    bool? deleted,
  }) => BankConnectionRow(
    id: id ?? this.id,
    bank: bank ?? this.bank,
    country: country.present ? country.value : this.country,
    sessionId: sessionId.present ? sessionId.value : this.sessionId,
    validUntil: validUntil.present ? validUntil.value : this.validUntil,
    consentDays: consentDays.present ? consentDays.value : this.consentDays,
    frequency: frequency ?? this.frequency,
    deleted: deleted ?? this.deleted,
  );
  BankConnectionRow copyWithCompanion(BankConnectionsCompanion data) {
    return BankConnectionRow(
      id: data.id.present ? data.id.value : this.id,
      bank: data.bank.present ? data.bank.value : this.bank,
      country: data.country.present ? data.country.value : this.country,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      validUntil: data.validUntil.present
          ? data.validUntil.value
          : this.validUntil,
      consentDays: data.consentDays.present
          ? data.consentDays.value
          : this.consentDays,
      frequency: data.frequency.present ? data.frequency.value : this.frequency,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BankConnectionRow(')
          ..write('id: $id, ')
          ..write('bank: $bank, ')
          ..write('country: $country, ')
          ..write('sessionId: $sessionId, ')
          ..write('validUntil: $validUntil, ')
          ..write('consentDays: $consentDays, ')
          ..write('frequency: $frequency, ')
          ..write('deleted: $deleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bank,
    country,
    sessionId,
    validUntil,
    consentDays,
    frequency,
    deleted,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BankConnectionRow &&
          other.id == this.id &&
          other.bank == this.bank &&
          other.country == this.country &&
          other.sessionId == this.sessionId &&
          other.validUntil == this.validUntil &&
          other.consentDays == this.consentDays &&
          other.frequency == this.frequency &&
          other.deleted == this.deleted);
}

class BankConnectionsCompanion extends UpdateCompanion<BankConnectionRow> {
  final Value<String> id;
  final Value<String> bank;
  final Value<String?> country;
  final Value<String?> sessionId;
  final Value<String?> validUntil;
  final Value<int?> consentDays;
  final Value<String> frequency;
  final Value<bool> deleted;
  final Value<int> rowid;
  const BankConnectionsCompanion({
    this.id = const Value.absent(),
    this.bank = const Value.absent(),
    this.country = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.validUntil = const Value.absent(),
    this.consentDays = const Value.absent(),
    this.frequency = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BankConnectionsCompanion.insert({
    required String id,
    this.bank = const Value.absent(),
    this.country = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.validUntil = const Value.absent(),
    this.consentDays = const Value.absent(),
    this.frequency = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<BankConnectionRow> custom({
    Expression<String>? id,
    Expression<String>? bank,
    Expression<String>? country,
    Expression<String>? sessionId,
    Expression<String>? validUntil,
    Expression<int>? consentDays,
    Expression<String>? frequency,
    Expression<bool>? deleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bank != null) 'bank': bank,
      if (country != null) 'country': country,
      if (sessionId != null) 'session_id': sessionId,
      if (validUntil != null) 'valid_until': validUntil,
      if (consentDays != null) 'consent_days': consentDays,
      if (frequency != null) 'frequency': frequency,
      if (deleted != null) 'deleted': deleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BankConnectionsCompanion copyWith({
    Value<String>? id,
    Value<String>? bank,
    Value<String?>? country,
    Value<String?>? sessionId,
    Value<String?>? validUntil,
    Value<int?>? consentDays,
    Value<String>? frequency,
    Value<bool>? deleted,
    Value<int>? rowid,
  }) {
    return BankConnectionsCompanion(
      id: id ?? this.id,
      bank: bank ?? this.bank,
      country: country ?? this.country,
      sessionId: sessionId ?? this.sessionId,
      validUntil: validUntil ?? this.validUntil,
      consentDays: consentDays ?? this.consentDays,
      frequency: frequency ?? this.frequency,
      deleted: deleted ?? this.deleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (bank.present) {
      map['bank'] = Variable<String>(bank.value);
    }
    if (country.present) {
      map['country'] = Variable<String>(country.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (validUntil.present) {
      map['valid_until'] = Variable<String>(validUntil.value);
    }
    if (consentDays.present) {
      map['consent_days'] = Variable<int>(consentDays.value);
    }
    if (frequency.present) {
      map['frequency'] = Variable<String>(frequency.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BankConnectionsCompanion(')
          ..write('id: $id, ')
          ..write('bank: $bank, ')
          ..write('country: $country, ')
          ..write('sessionId: $sessionId, ')
          ..write('validUntil: $validUntil, ')
          ..write('consentDays: $consentDays, ')
          ..write('frequency: $frequency, ')
          ..write('deleted: $deleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BankLinksTable extends BankLinks
    with TableInfo<$BankLinksTable, BankLinkRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BankLinksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _connectionIdMeta = const VerificationMeta(
    'connectionId',
  );
  @override
  late final GeneratedColumn<String> connectionId = GeneratedColumn<String>(
    'connection_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hashMeta = const VerificationMeta('hash');
  @override
  late final GeneratedColumn<String> hash = GeneratedColumn<String>(
    'hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _ibanMeta = const VerificationMeta('iban');
  @override
  late final GeneratedColumn<String> iban = GeneratedColumn<String>(
    'iban',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sinceMeta = const VerificationMeta('since');
  @override
  late final GeneratedColumn<String> since = GeneratedColumn<String>(
    'since',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    connectionId,
    accountId,
    hash,
    uid,
    name,
    iban,
    since,
    enabled,
    deleted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bank_links';
  @override
  VerificationContext validateIntegrity(
    Insertable<BankLinkRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('connection_id')) {
      context.handle(
        _connectionIdMeta,
        connectionId.isAcceptableOrUnknown(
          data['connection_id']!,
          _connectionIdMeta,
        ),
      );
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('hash')) {
      context.handle(
        _hashMeta,
        hash.isAcceptableOrUnknown(data['hash']!, _hashMeta),
      );
    }
    if (data.containsKey('uid')) {
      context.handle(
        _uidMeta,
        uid.isAcceptableOrUnknown(data['uid']!, _uidMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('iban')) {
      context.handle(
        _ibanMeta,
        iban.isAcceptableOrUnknown(data['iban']!, _ibanMeta),
      );
    }
    if (data.containsKey('since')) {
      context.handle(
        _sinceMeta,
        since.isAcceptableOrUnknown(data['since']!, _sinceMeta),
      );
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BankLinkRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BankLinkRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      connectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}connection_id'],
      ),
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      hash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hash'],
      ),
      uid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uid'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      iban: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}iban'],
      ),
      since: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}since'],
      ),
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
    );
  }

  @override
  $BankLinksTable createAlias(String alias) {
    return $BankLinksTable(attachedDatabase, alias);
  }
}

class BankLinkRow extends DataClass implements Insertable<BankLinkRow> {
  /// Always `connectionId|hash`: renewing the consent finds the same row.
  final String id;
  final String? connectionId;

  /// Null while the user has not said where its transactions go: it is then
  /// left out of every sync.
  final String? accountId;

  /// The aggregator's identification hash, the same in every session.
  final String? hash;

  /// The aggregator's id of the account in the current session.
  final String? uid;

  /// The account as the bank names it.
  final String name;

  /// Masked: only the country code and the last four characters are kept.
  final String? iban;

  /// `YYYY-MM-DD` of the oldest transaction to bring in.
  final String? since;
  final bool enabled;
  final bool deleted;
  const BankLinkRow({
    required this.id,
    this.connectionId,
    this.accountId,
    this.hash,
    this.uid,
    required this.name,
    this.iban,
    this.since,
    required this.enabled,
    required this.deleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || connectionId != null) {
      map['connection_id'] = Variable<String>(connectionId);
    }
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    if (!nullToAbsent || hash != null) {
      map['hash'] = Variable<String>(hash);
    }
    if (!nullToAbsent || uid != null) {
      map['uid'] = Variable<String>(uid);
    }
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || iban != null) {
      map['iban'] = Variable<String>(iban);
    }
    if (!nullToAbsent || since != null) {
      map['since'] = Variable<String>(since);
    }
    map['enabled'] = Variable<bool>(enabled);
    map['deleted'] = Variable<bool>(deleted);
    return map;
  }

  BankLinksCompanion toCompanion(bool nullToAbsent) {
    return BankLinksCompanion(
      id: Value(id),
      connectionId: connectionId == null && nullToAbsent
          ? const Value.absent()
          : Value(connectionId),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      hash: hash == null && nullToAbsent ? const Value.absent() : Value(hash),
      uid: uid == null && nullToAbsent ? const Value.absent() : Value(uid),
      name: Value(name),
      iban: iban == null && nullToAbsent ? const Value.absent() : Value(iban),
      since: since == null && nullToAbsent
          ? const Value.absent()
          : Value(since),
      enabled: Value(enabled),
      deleted: Value(deleted),
    );
  }

  factory BankLinkRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BankLinkRow(
      id: serializer.fromJson<String>(json['id']),
      connectionId: serializer.fromJson<String?>(json['connectionId']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      hash: serializer.fromJson<String?>(json['hash']),
      uid: serializer.fromJson<String?>(json['uid']),
      name: serializer.fromJson<String>(json['name']),
      iban: serializer.fromJson<String?>(json['iban']),
      since: serializer.fromJson<String?>(json['since']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      deleted: serializer.fromJson<bool>(json['deleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'connectionId': serializer.toJson<String?>(connectionId),
      'accountId': serializer.toJson<String?>(accountId),
      'hash': serializer.toJson<String?>(hash),
      'uid': serializer.toJson<String?>(uid),
      'name': serializer.toJson<String>(name),
      'iban': serializer.toJson<String?>(iban),
      'since': serializer.toJson<String?>(since),
      'enabled': serializer.toJson<bool>(enabled),
      'deleted': serializer.toJson<bool>(deleted),
    };
  }

  BankLinkRow copyWith({
    String? id,
    Value<String?> connectionId = const Value.absent(),
    Value<String?> accountId = const Value.absent(),
    Value<String?> hash = const Value.absent(),
    Value<String?> uid = const Value.absent(),
    String? name,
    Value<String?> iban = const Value.absent(),
    Value<String?> since = const Value.absent(),
    bool? enabled,
    bool? deleted,
  }) => BankLinkRow(
    id: id ?? this.id,
    connectionId: connectionId.present ? connectionId.value : this.connectionId,
    accountId: accountId.present ? accountId.value : this.accountId,
    hash: hash.present ? hash.value : this.hash,
    uid: uid.present ? uid.value : this.uid,
    name: name ?? this.name,
    iban: iban.present ? iban.value : this.iban,
    since: since.present ? since.value : this.since,
    enabled: enabled ?? this.enabled,
    deleted: deleted ?? this.deleted,
  );
  BankLinkRow copyWithCompanion(BankLinksCompanion data) {
    return BankLinkRow(
      id: data.id.present ? data.id.value : this.id,
      connectionId: data.connectionId.present
          ? data.connectionId.value
          : this.connectionId,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      hash: data.hash.present ? data.hash.value : this.hash,
      uid: data.uid.present ? data.uid.value : this.uid,
      name: data.name.present ? data.name.value : this.name,
      iban: data.iban.present ? data.iban.value : this.iban,
      since: data.since.present ? data.since.value : this.since,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BankLinkRow(')
          ..write('id: $id, ')
          ..write('connectionId: $connectionId, ')
          ..write('accountId: $accountId, ')
          ..write('hash: $hash, ')
          ..write('uid: $uid, ')
          ..write('name: $name, ')
          ..write('iban: $iban, ')
          ..write('since: $since, ')
          ..write('enabled: $enabled, ')
          ..write('deleted: $deleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    connectionId,
    accountId,
    hash,
    uid,
    name,
    iban,
    since,
    enabled,
    deleted,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BankLinkRow &&
          other.id == this.id &&
          other.connectionId == this.connectionId &&
          other.accountId == this.accountId &&
          other.hash == this.hash &&
          other.uid == this.uid &&
          other.name == this.name &&
          other.iban == this.iban &&
          other.since == this.since &&
          other.enabled == this.enabled &&
          other.deleted == this.deleted);
}

class BankLinksCompanion extends UpdateCompanion<BankLinkRow> {
  final Value<String> id;
  final Value<String?> connectionId;
  final Value<String?> accountId;
  final Value<String?> hash;
  final Value<String?> uid;
  final Value<String> name;
  final Value<String?> iban;
  final Value<String?> since;
  final Value<bool> enabled;
  final Value<bool> deleted;
  final Value<int> rowid;
  const BankLinksCompanion({
    this.id = const Value.absent(),
    this.connectionId = const Value.absent(),
    this.accountId = const Value.absent(),
    this.hash = const Value.absent(),
    this.uid = const Value.absent(),
    this.name = const Value.absent(),
    this.iban = const Value.absent(),
    this.since = const Value.absent(),
    this.enabled = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BankLinksCompanion.insert({
    required String id,
    this.connectionId = const Value.absent(),
    this.accountId = const Value.absent(),
    this.hash = const Value.absent(),
    this.uid = const Value.absent(),
    this.name = const Value.absent(),
    this.iban = const Value.absent(),
    this.since = const Value.absent(),
    this.enabled = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<BankLinkRow> custom({
    Expression<String>? id,
    Expression<String>? connectionId,
    Expression<String>? accountId,
    Expression<String>? hash,
    Expression<String>? uid,
    Expression<String>? name,
    Expression<String>? iban,
    Expression<String>? since,
    Expression<bool>? enabled,
    Expression<bool>? deleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (connectionId != null) 'connection_id': connectionId,
      if (accountId != null) 'account_id': accountId,
      if (hash != null) 'hash': hash,
      if (uid != null) 'uid': uid,
      if (name != null) 'name': name,
      if (iban != null) 'iban': iban,
      if (since != null) 'since': since,
      if (enabled != null) 'enabled': enabled,
      if (deleted != null) 'deleted': deleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BankLinksCompanion copyWith({
    Value<String>? id,
    Value<String?>? connectionId,
    Value<String?>? accountId,
    Value<String?>? hash,
    Value<String?>? uid,
    Value<String>? name,
    Value<String?>? iban,
    Value<String?>? since,
    Value<bool>? enabled,
    Value<bool>? deleted,
    Value<int>? rowid,
  }) {
    return BankLinksCompanion(
      id: id ?? this.id,
      connectionId: connectionId ?? this.connectionId,
      accountId: accountId ?? this.accountId,
      hash: hash ?? this.hash,
      uid: uid ?? this.uid,
      name: name ?? this.name,
      iban: iban ?? this.iban,
      since: since ?? this.since,
      enabled: enabled ?? this.enabled,
      deleted: deleted ?? this.deleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (connectionId.present) {
      map['connection_id'] = Variable<String>(connectionId.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (hash.present) {
      map['hash'] = Variable<String>(hash.value);
    }
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (iban.present) {
      map['iban'] = Variable<String>(iban.value);
    }
    if (since.present) {
      map['since'] = Variable<String>(since.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BankLinksCompanion(')
          ..write('id: $id, ')
          ..write('connectionId: $connectionId, ')
          ..write('accountId: $accountId, ')
          ..write('hash: $hash, ')
          ..write('uid: $uid, ')
          ..write('name: $name, ')
          ..write('iban: $iban, ')
          ..write('since: $since, ')
          ..write('enabled: $enabled, ')
          ..write('deleted: $deleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MonthNotesTable extends MonthNotes
    with TableInfo<$MonthNotesTable, MonthNoteRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MonthNotesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, note];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'month_notes';
  @override
  VerificationContext validateIntegrity(
    Insertable<MonthNoteRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MonthNoteRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MonthNoteRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
    );
  }

  @override
  $MonthNotesTable createAlias(String alias) {
    return $MonthNotesTable(attachedDatabase, alias);
  }
}

class MonthNoteRow extends DataClass implements Insertable<MonthNoteRow> {
  /// `YYYY-MM`.
  final String id;
  final String? note;
  const MonthNoteRow({required this.id, this.note});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    return map;
  }

  MonthNotesCompanion toCompanion(bool nullToAbsent) {
    return MonthNotesCompanion(
      id: Value(id),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
    );
  }

  factory MonthNoteRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MonthNoteRow(
      id: serializer.fromJson<String>(json['id']),
      note: serializer.fromJson<String?>(json['note']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'note': serializer.toJson<String?>(note),
    };
  }

  MonthNoteRow copyWith({
    String? id,
    Value<String?> note = const Value.absent(),
  }) => MonthNoteRow(
    id: id ?? this.id,
    note: note.present ? note.value : this.note,
  );
  MonthNoteRow copyWithCompanion(MonthNotesCompanion data) {
    return MonthNoteRow(
      id: data.id.present ? data.id.value : this.id,
      note: data.note.present ? data.note.value : this.note,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MonthNoteRow(')
          ..write('id: $id, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, note);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MonthNoteRow && other.id == this.id && other.note == this.note);
}

class MonthNotesCompanion extends UpdateCompanion<MonthNoteRow> {
  final Value<String> id;
  final Value<String?> note;
  final Value<int> rowid;
  const MonthNotesCompanion({
    this.id = const Value.absent(),
    this.note = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MonthNotesCompanion.insert({
    required String id,
    this.note = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<MonthNoteRow> custom({
    Expression<String>? id,
    Expression<String>? note,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (note != null) 'note': note,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MonthNotesCompanion copyWith({
    Value<String>? id,
    Value<String?>? note,
    Value<int>? rowid,
  }) {
    return MonthNotesCompanion(
      id: id ?? this.id,
      note: note ?? this.note,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MonthNotesCompanion(')
          ..write('id: $id, ')
          ..write('note: $note, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $OpsTable ops = $OpsTable(this);
  late final $BatchesTable batches = $BatchesTable(this);
  late final $MetaTable meta = $MetaTable(this);
  late final $CategoryGroupsTable categoryGroups = $CategoryGroupsTable(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $AssignmentsTable assignments = $AssignmentsTable(this);
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $TransactionsTable transactions = $TransactionsTable(this);
  late final $ScheduledTransactionsTable scheduledTransactions =
      $ScheduledTransactionsTable(this);
  late final $BudgetSettingsTable budgetSettings = $BudgetSettingsTable(this);
  late final $PayeesTable payees = $PayeesTable(this);
  late final $PayeeRulesTable payeeRules = $PayeeRulesTable(this);
  late final $BankConnectionsTable bankConnections = $BankConnectionsTable(
    this,
  );
  late final $BankLinksTable bankLinks = $BankLinksTable(this);
  late final $MonthNotesTable monthNotes = $MonthNotesTable(this);
  late final Index opsByField = Index(
    'ops_by_field',
    'CREATE INDEX ops_by_field ON ops (entity, "row", field, id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    ops,
    batches,
    meta,
    categoryGroups,
    categories,
    assignments,
    accounts,
    transactions,
    scheduledTransactions,
    budgetSettings,
    payees,
    payeeRules,
    bankConnections,
    bankLinks,
    monthNotes,
    opsByField,
  ];
}

typedef $$OpsTableCreateCompanionBuilder = OpsCompanion Function({
  required String id,
  required String batch,
  required String entity,
  required String row,
  required String field,
  required String value,
  Value<String?> prev,
  Value<int> rowid,
});
typedef $$OpsTableUpdateCompanionBuilder = OpsCompanion Function({
  Value<String> id,
  Value<String> batch,
  Value<String> entity,
  Value<String> row,
  Value<String> field,
  Value<String> value,
  Value<String?> prev,
  Value<int> rowid,
});

class $$OpsTableFilterComposer extends Composer<_$AppDatabase, $OpsTable> {
  $$OpsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get batch => $composableBuilder(
    column: $table.batch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entity => $composableBuilder(
    column: $table.entity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get row => $composableBuilder(
    column: $table.row,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get field => $composableBuilder(
    column: $table.field,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prev => $composableBuilder(
    column: $table.prev,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OpsTableOrderingComposer extends Composer<_$AppDatabase, $OpsTable> {
  $$OpsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get batch => $composableBuilder(
    column: $table.batch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entity => $composableBuilder(
    column: $table.entity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get row => $composableBuilder(
    column: $table.row,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get field => $composableBuilder(
    column: $table.field,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prev => $composableBuilder(
    column: $table.prev,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OpsTableAnnotationComposer extends Composer<_$AppDatabase, $OpsTable> {
  $$OpsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get batch =>
      $composableBuilder(column: $table.batch, builder: (column) => column);

  GeneratedColumn<String> get entity =>
      $composableBuilder(column: $table.entity, builder: (column) => column);

  GeneratedColumn<String> get row =>
      $composableBuilder(column: $table.row, builder: (column) => column);

  GeneratedColumn<String> get field =>
      $composableBuilder(column: $table.field, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<String> get prev =>
      $composableBuilder(column: $table.prev, builder: (column) => column);
}

class $$OpsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OpsTable,
          Op,
          $$OpsTableFilterComposer,
          $$OpsTableOrderingComposer,
          $$OpsTableAnnotationComposer,
          $$OpsTableCreateCompanionBuilder,
          $$OpsTableUpdateCompanionBuilder,
          (Op, BaseReferences<_$AppDatabase, $OpsTable, Op>),
          Op,
          PrefetchHooks Function()
        > {
  $$OpsTableTableManager(_$AppDatabase db, $OpsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OpsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OpsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OpsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> batch = const Value.absent(),
                Value<String> entity = const Value.absent(),
                Value<String> row = const Value.absent(),
                Value<String> field = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<String?> prev = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OpsCompanion(
                id: id,
                batch: batch,
                entity: entity,
                row: row,
                field: field,
                value: value,
                prev: prev,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String batch,
                required String entity,
                required String row,
                required String field,
                required String value,
                Value<String?> prev = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OpsCompanion.insert(
                id: id,
                batch: batch,
                entity: entity,
                row: row,
                field: field,
                value: value,
                prev: prev,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OpsTable, Op>(table),
                  BaseReferences<_$AppDatabase, $OpsTable, Op>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OpsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OpsTable,
      Op,
      $$OpsTableFilterComposer,
      $$OpsTableOrderingComposer,
      $$OpsTableAnnotationComposer,
      $$OpsTableCreateCompanionBuilder,
      $$OpsTableUpdateCompanionBuilder,
      (Op, BaseReferences<_$AppDatabase, $OpsTable, Op>),
      Op,
      PrefetchHooks Function()
    >;
typedef $$BatchesTableCreateCompanionBuilder = BatchesCompanion Function({
  required String id,
  required String label,
  Value<String?> undoes,
  Value<bool> undone,
  Value<int> rowid,
});
typedef $$BatchesTableUpdateCompanionBuilder = BatchesCompanion Function({
  Value<String> id,
  Value<String> label,
  Value<String?> undoes,
  Value<bool> undone,
  Value<int> rowid,
});

class $$BatchesTableFilterComposer
    extends Composer<_$AppDatabase, $BatchesTable> {
  $$BatchesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get undoes => $composableBuilder(
    column: $table.undoes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get undone => $composableBuilder(
    column: $table.undone,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BatchesTableOrderingComposer
    extends Composer<_$AppDatabase, $BatchesTable> {
  $$BatchesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get undoes => $composableBuilder(
    column: $table.undoes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get undone => $composableBuilder(
    column: $table.undone,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BatchesTableAnnotationComposer
    extends Composer<_$AppDatabase, $BatchesTable> {
  $$BatchesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get undoes =>
      $composableBuilder(column: $table.undoes, builder: (column) => column);

  GeneratedColumn<bool> get undone =>
      $composableBuilder(column: $table.undone, builder: (column) => column);
}

class $$BatchesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BatchesTable,
          BatchRow,
          $$BatchesTableFilterComposer,
          $$BatchesTableOrderingComposer,
          $$BatchesTableAnnotationComposer,
          $$BatchesTableCreateCompanionBuilder,
          $$BatchesTableUpdateCompanionBuilder,
          (BatchRow, BaseReferences<_$AppDatabase, $BatchesTable, BatchRow>),
          BatchRow,
          PrefetchHooks Function()
        > {
  $$BatchesTableTableManager(_$AppDatabase db, $BatchesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BatchesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BatchesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BatchesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String?> undoes = const Value.absent(),
                Value<bool> undone = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BatchesCompanion(
                id: id,
                label: label,
                undoes: undoes,
                undone: undone,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String label,
                Value<String?> undoes = const Value.absent(),
                Value<bool> undone = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BatchesCompanion.insert(
                id: id,
                label: label,
                undoes: undoes,
                undone: undone,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BatchesTable, BatchRow>(table),
                  BaseReferences<_$AppDatabase, $BatchesTable, BatchRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BatchesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BatchesTable,
      BatchRow,
      $$BatchesTableFilterComposer,
      $$BatchesTableOrderingComposer,
      $$BatchesTableAnnotationComposer,
      $$BatchesTableCreateCompanionBuilder,
      $$BatchesTableUpdateCompanionBuilder,
      (BatchRow, BaseReferences<_$AppDatabase, $BatchesTable, BatchRow>),
      BatchRow,
      PrefetchHooks Function()
    >;
typedef $$MetaTableCreateCompanionBuilder = MetaCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$MetaTableUpdateCompanionBuilder = MetaCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$MetaTableFilterComposer extends Composer<_$AppDatabase, $MetaTable> {
  $$MetaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MetaTableOrderingComposer extends Composer<_$AppDatabase, $MetaTable> {
  $$MetaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MetaTableAnnotationComposer
    extends Composer<_$AppDatabase, $MetaTable> {
  $$MetaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$MetaTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MetaTable,
          MetaData,
          $$MetaTableFilterComposer,
          $$MetaTableOrderingComposer,
          $$MetaTableAnnotationComposer,
          $$MetaTableCreateCompanionBuilder,
          $$MetaTableUpdateCompanionBuilder,
          (MetaData, BaseReferences<_$AppDatabase, $MetaTable, MetaData>),
          MetaData,
          PrefetchHooks Function()
        > {
  $$MetaTableTableManager(_$AppDatabase db, $MetaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => MetaCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => MetaCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MetaTable, MetaData>(table),
                  BaseReferences<_$AppDatabase, $MetaTable, MetaData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MetaTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MetaTable,
      MetaData,
      $$MetaTableFilterComposer,
      $$MetaTableOrderingComposer,
      $$MetaTableAnnotationComposer,
      $$MetaTableCreateCompanionBuilder,
      $$MetaTableUpdateCompanionBuilder,
      (MetaData, BaseReferences<_$AppDatabase, $MetaTable, MetaData>),
      MetaData,
      PrefetchHooks Function()
    >;
typedef $$CategoryGroupsTableCreateCompanionBuilder =
    CategoryGroupsCompanion Function({
      required String id,
      Value<String> name,
      Value<int> position,
      Value<bool> deleted,
      Value<int> rowid,
    });
typedef $$CategoryGroupsTableUpdateCompanionBuilder =
    CategoryGroupsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<int> position,
      Value<bool> deleted,
      Value<int> rowid,
    });

class $$CategoryGroupsTableFilterComposer
    extends Composer<_$AppDatabase, $CategoryGroupsTable> {
  $$CategoryGroupsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CategoryGroupsTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoryGroupsTable> {
  $$CategoryGroupsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CategoryGroupsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoryGroupsTable> {
  $$CategoryGroupsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);
}

class $$CategoryGroupsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoryGroupsTable,
          GroupRow,
          $$CategoryGroupsTableFilterComposer,
          $$CategoryGroupsTableOrderingComposer,
          $$CategoryGroupsTableAnnotationComposer,
          $$CategoryGroupsTableCreateCompanionBuilder,
          $$CategoryGroupsTableUpdateCompanionBuilder,
          (
            GroupRow,
            BaseReferences<_$AppDatabase, $CategoryGroupsTable, GroupRow>,
          ),
          GroupRow,
          PrefetchHooks Function()
        > {
  $$CategoryGroupsTableTableManager(
    _$AppDatabase db,
    $CategoryGroupsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoryGroupsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoryGroupsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoryGroupsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoryGroupsCompanion(
                id: id,
                name: name,
                position: position,
                deleted: deleted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> name = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoryGroupsCompanion.insert(
                id: id,
                name: name,
                position: position,
                deleted: deleted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CategoryGroupsTable, GroupRow>(table),
                  BaseReferences<_$AppDatabase, $CategoryGroupsTable, GroupRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CategoryGroupsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoryGroupsTable,
      GroupRow,
      $$CategoryGroupsTableFilterComposer,
      $$CategoryGroupsTableOrderingComposer,
      $$CategoryGroupsTableAnnotationComposer,
      $$CategoryGroupsTableCreateCompanionBuilder,
      $$CategoryGroupsTableUpdateCompanionBuilder,
      (GroupRow, BaseReferences<_$AppDatabase, $CategoryGroupsTable, GroupRow>),
      GroupRow,
      PrefetchHooks Function()
    >;
typedef $$CategoriesTableCreateCompanionBuilder = CategoriesCompanion Function({
  required String id,
  Value<String?> groupId,
  Value<String> name,
  Value<int> position,
  Value<bool> hidden,
  Value<bool> deleted,
  Value<String?> goalKind,
  Value<int?> goalAmount,
  Value<int?> goalDay,
  Value<String?> goalMonth,
  Value<int?> goalEvery,
  Value<bool> goalRefill,
  Value<bool> goalRepeat,
  Value<String?> goalSnoozed,
  Value<String?> note,
  Value<String?> accountId,
  Value<int> rowid,
});
typedef $$CategoriesTableUpdateCompanionBuilder = CategoriesCompanion Function({
  Value<String> id,
  Value<String?> groupId,
  Value<String> name,
  Value<int> position,
  Value<bool> hidden,
  Value<bool> deleted,
  Value<String?> goalKind,
  Value<int?> goalAmount,
  Value<int?> goalDay,
  Value<String?> goalMonth,
  Value<int?> goalEvery,
  Value<bool> goalRefill,
  Value<bool> goalRepeat,
  Value<String?> goalSnoozed,
  Value<String?> note,
  Value<String?> accountId,
  Value<int> rowid,
});

class $$CategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hidden => $composableBuilder(
    column: $table.hidden,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get goalKind => $composableBuilder(
    column: $table.goalKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get goalAmount => $composableBuilder(
    column: $table.goalAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get goalDay => $composableBuilder(
    column: $table.goalDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get goalMonth => $composableBuilder(
    column: $table.goalMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get goalEvery => $composableBuilder(
    column: $table.goalEvery,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get goalRefill => $composableBuilder(
    column: $table.goalRefill,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get goalRepeat => $composableBuilder(
    column: $table.goalRepeat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get goalSnoozed => $composableBuilder(
    column: $table.goalSnoozed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hidden => $composableBuilder(
    column: $table.hidden,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get goalKind => $composableBuilder(
    column: $table.goalKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get goalAmount => $composableBuilder(
    column: $table.goalAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get goalDay => $composableBuilder(
    column: $table.goalDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get goalMonth => $composableBuilder(
    column: $table.goalMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get goalEvery => $composableBuilder(
    column: $table.goalEvery,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get goalRefill => $composableBuilder(
    column: $table.goalRefill,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get goalRepeat => $composableBuilder(
    column: $table.goalRepeat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get goalSnoozed => $composableBuilder(
    column: $table.goalSnoozed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get groupId =>
      $composableBuilder(column: $table.groupId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<bool> get hidden =>
      $composableBuilder(column: $table.hidden, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<String> get goalKind =>
      $composableBuilder(column: $table.goalKind, builder: (column) => column);

  GeneratedColumn<int> get goalAmount => $composableBuilder(
    column: $table.goalAmount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get goalDay =>
      $composableBuilder(column: $table.goalDay, builder: (column) => column);

  GeneratedColumn<String> get goalMonth =>
      $composableBuilder(column: $table.goalMonth, builder: (column) => column);

  GeneratedColumn<int> get goalEvery =>
      $composableBuilder(column: $table.goalEvery, builder: (column) => column);

  GeneratedColumn<bool> get goalRefill => $composableBuilder(
    column: $table.goalRefill,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get goalRepeat => $composableBuilder(
    column: $table.goalRepeat,
    builder: (column) => column,
  );

  GeneratedColumn<String> get goalSnoozed => $composableBuilder(
    column: $table.goalSnoozed,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);
}

class $$CategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoriesTable,
          CategoryRow,
          $$CategoriesTableFilterComposer,
          $$CategoriesTableOrderingComposer,
          $$CategoriesTableAnnotationComposer,
          $$CategoriesTableCreateCompanionBuilder,
          $$CategoriesTableUpdateCompanionBuilder,
          (
            CategoryRow,
            BaseReferences<_$AppDatabase, $CategoriesTable, CategoryRow>,
          ),
          CategoryRow,
          PrefetchHooks Function()
        > {
  $$CategoriesTableTableManager(_$AppDatabase db, $CategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> groupId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<bool> hidden = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<String?> goalKind = const Value.absent(),
                Value<int?> goalAmount = const Value.absent(),
                Value<int?> goalDay = const Value.absent(),
                Value<String?> goalMonth = const Value.absent(),
                Value<int?> goalEvery = const Value.absent(),
                Value<bool> goalRefill = const Value.absent(),
                Value<bool> goalRepeat = const Value.absent(),
                Value<String?> goalSnoozed = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion(
                id: id,
                groupId: groupId,
                name: name,
                position: position,
                hidden: hidden,
                deleted: deleted,
                goalKind: goalKind,
                goalAmount: goalAmount,
                goalDay: goalDay,
                goalMonth: goalMonth,
                goalEvery: goalEvery,
                goalRefill: goalRefill,
                goalRepeat: goalRepeat,
                goalSnoozed: goalSnoozed,
                note: note,
                accountId: accountId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> groupId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<bool> hidden = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<String?> goalKind = const Value.absent(),
                Value<int?> goalAmount = const Value.absent(),
                Value<int?> goalDay = const Value.absent(),
                Value<String?> goalMonth = const Value.absent(),
                Value<int?> goalEvery = const Value.absent(),
                Value<bool> goalRefill = const Value.absent(),
                Value<bool> goalRepeat = const Value.absent(),
                Value<String?> goalSnoozed = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion.insert(
                id: id,
                groupId: groupId,
                name: name,
                position: position,
                hidden: hidden,
                deleted: deleted,
                goalKind: goalKind,
                goalAmount: goalAmount,
                goalDay: goalDay,
                goalMonth: goalMonth,
                goalEvery: goalEvery,
                goalRefill: goalRefill,
                goalRepeat: goalRepeat,
                goalSnoozed: goalSnoozed,
                note: note,
                accountId: accountId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CategoriesTable, CategoryRow>(table),
                  BaseReferences<_$AppDatabase, $CategoriesTable, CategoryRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoriesTable,
      CategoryRow,
      $$CategoriesTableFilterComposer,
      $$CategoriesTableOrderingComposer,
      $$CategoriesTableAnnotationComposer,
      $$CategoriesTableCreateCompanionBuilder,
      $$CategoriesTableUpdateCompanionBuilder,
      (
        CategoryRow,
        BaseReferences<_$AppDatabase, $CategoriesTable, CategoryRow>,
      ),
      CategoryRow,
      PrefetchHooks Function()
    >;
typedef $$AssignmentsTableCreateCompanionBuilder =
    AssignmentsCompanion Function({
      required String id,
      Value<String?> categoryId,
      Value<String?> month,
      Value<int> amount,
      Value<int> rowid,
    });
typedef $$AssignmentsTableUpdateCompanionBuilder =
    AssignmentsCompanion Function({
      Value<String> id,
      Value<String?> categoryId,
      Value<String?> month,
      Value<int> amount,
      Value<int> rowid,
    });

class $$AssignmentsTableFilterComposer
    extends Composer<_$AppDatabase, $AssignmentsTable> {
  $$AssignmentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AssignmentsTableOrderingComposer
    extends Composer<_$AppDatabase, $AssignmentsTable> {
  $$AssignmentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AssignmentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AssignmentsTable> {
  $$AssignmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get month =>
      $composableBuilder(column: $table.month, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);
}

class $$AssignmentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AssignmentsTable,
          AssignmentRow,
          $$AssignmentsTableFilterComposer,
          $$AssignmentsTableOrderingComposer,
          $$AssignmentsTableAnnotationComposer,
          $$AssignmentsTableCreateCompanionBuilder,
          $$AssignmentsTableUpdateCompanionBuilder,
          (
            AssignmentRow,
            BaseReferences<_$AppDatabase, $AssignmentsTable, AssignmentRow>,
          ),
          AssignmentRow,
          PrefetchHooks Function()
        > {
  $$AssignmentsTableTableManager(_$AppDatabase db, $AssignmentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AssignmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AssignmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AssignmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> month = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AssignmentsCompanion(
                id: id,
                categoryId: categoryId,
                month: month,
                amount: amount,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> categoryId = const Value.absent(),
                Value<String?> month = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AssignmentsCompanion.insert(
                id: id,
                categoryId: categoryId,
                month: month,
                amount: amount,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AssignmentsTable, AssignmentRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AssignmentsTable,
                    AssignmentRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AssignmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AssignmentsTable,
      AssignmentRow,
      $$AssignmentsTableFilterComposer,
      $$AssignmentsTableOrderingComposer,
      $$AssignmentsTableAnnotationComposer,
      $$AssignmentsTableCreateCompanionBuilder,
      $$AssignmentsTableUpdateCompanionBuilder,
      (
        AssignmentRow,
        BaseReferences<_$AppDatabase, $AssignmentsTable, AssignmentRow>,
      ),
      AssignmentRow,
      PrefetchHooks Function()
    >;
typedef $$AccountsTableCreateCompanionBuilder = AccountsCompanion Function({
  required String id,
  Value<String> name,
  Value<String> kind,
  Value<String?> type,
  Value<bool> deleted,
  Value<bool> pinned,
  Value<String?> closedOn,
  Value<String?> reconciledOn,
  Value<int?> loanRate,
  Value<int?> loanInsurance,
  Value<int?> loanOther,
  Value<String?> loanFrom,
  Value<int> rowid,
});
typedef $$AccountsTableUpdateCompanionBuilder = AccountsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> kind,
  Value<String?> type,
  Value<bool> deleted,
  Value<bool> pinned,
  Value<String?> closedOn,
  Value<String?> reconciledOn,
  Value<int?> loanRate,
  Value<int?> loanInsurance,
  Value<int?> loanOther,
  Value<String?> loanFrom,
  Value<int> rowid,
});

class $$AccountsTableFilterComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get pinned => $composableBuilder(
    column: $table.pinned,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get closedOn => $composableBuilder(
    column: $table.closedOn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reconciledOn => $composableBuilder(
    column: $table.reconciledOn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get loanRate => $composableBuilder(
    column: $table.loanRate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get loanInsurance => $composableBuilder(
    column: $table.loanInsurance,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get loanOther => $composableBuilder(
    column: $table.loanOther,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get loanFrom => $composableBuilder(
    column: $table.loanFrom,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AccountsTableOrderingComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get pinned => $composableBuilder(
    column: $table.pinned,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get closedOn => $composableBuilder(
    column: $table.closedOn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reconciledOn => $composableBuilder(
    column: $table.reconciledOn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get loanRate => $composableBuilder(
    column: $table.loanRate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get loanInsurance => $composableBuilder(
    column: $table.loanInsurance,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get loanOther => $composableBuilder(
    column: $table.loanOther,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get loanFrom => $composableBuilder(
    column: $table.loanFrom,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AccountsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<bool> get pinned =>
      $composableBuilder(column: $table.pinned, builder: (column) => column);

  GeneratedColumn<String> get closedOn =>
      $composableBuilder(column: $table.closedOn, builder: (column) => column);

  GeneratedColumn<String> get reconciledOn => $composableBuilder(
    column: $table.reconciledOn,
    builder: (column) => column,
  );

  GeneratedColumn<int> get loanRate =>
      $composableBuilder(column: $table.loanRate, builder: (column) => column);

  GeneratedColumn<int> get loanInsurance => $composableBuilder(
    column: $table.loanInsurance,
    builder: (column) => column,
  );

  GeneratedColumn<int> get loanOther =>
      $composableBuilder(column: $table.loanOther, builder: (column) => column);

  GeneratedColumn<String> get loanFrom =>
      $composableBuilder(column: $table.loanFrom, builder: (column) => column);
}

class $$AccountsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AccountsTable,
          AccountRow,
          $$AccountsTableFilterComposer,
          $$AccountsTableOrderingComposer,
          $$AccountsTableAnnotationComposer,
          $$AccountsTableCreateCompanionBuilder,
          $$AccountsTableUpdateCompanionBuilder,
          (
            AccountRow,
            BaseReferences<_$AppDatabase, $AccountsTable, AccountRow>,
          ),
          AccountRow,
          PrefetchHooks Function()
        > {
  $$AccountsTableTableManager(_$AppDatabase db, $AccountsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> type = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<bool> pinned = const Value.absent(),
                Value<String?> closedOn = const Value.absent(),
                Value<String?> reconciledOn = const Value.absent(),
                Value<int?> loanRate = const Value.absent(),
                Value<int?> loanInsurance = const Value.absent(),
                Value<int?> loanOther = const Value.absent(),
                Value<String?> loanFrom = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion(
                id: id,
                name: name,
                kind: kind,
                type: type,
                deleted: deleted,
                pinned: pinned,
                closedOn: closedOn,
                reconciledOn: reconciledOn,
                loanRate: loanRate,
                loanInsurance: loanInsurance,
                loanOther: loanOther,
                loanFrom: loanFrom,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> name = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> type = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<bool> pinned = const Value.absent(),
                Value<String?> closedOn = const Value.absent(),
                Value<String?> reconciledOn = const Value.absent(),
                Value<int?> loanRate = const Value.absent(),
                Value<int?> loanInsurance = const Value.absent(),
                Value<int?> loanOther = const Value.absent(),
                Value<String?> loanFrom = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion.insert(
                id: id,
                name: name,
                kind: kind,
                type: type,
                deleted: deleted,
                pinned: pinned,
                closedOn: closedOn,
                reconciledOn: reconciledOn,
                loanRate: loanRate,
                loanInsurance: loanInsurance,
                loanOther: loanOther,
                loanFrom: loanFrom,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AccountsTable, AccountRow>(table),
                  BaseReferences<_$AppDatabase, $AccountsTable, AccountRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AccountsTable,
      AccountRow,
      $$AccountsTableFilterComposer,
      $$AccountsTableOrderingComposer,
      $$AccountsTableAnnotationComposer,
      $$AccountsTableCreateCompanionBuilder,
      $$AccountsTableUpdateCompanionBuilder,
      (AccountRow, BaseReferences<_$AppDatabase, $AccountsTable, AccountRow>),
      AccountRow,
      PrefetchHooks Function()
    >;
typedef $$TransactionsTableCreateCompanionBuilder =
    TransactionsCompanion Function({
      required String id,
      Value<String?> accountId,
      Value<String?> date,
      Value<String> payee,
      Value<String> memo,
      Value<int> amount,
      Value<String?> categoryId,
      Value<bool> inflow,
      Value<bool> cleared,
      Value<String?> transferId,
      Value<bool> pending,
      Value<String> bankLabel,
      Value<bool> deleted,
      Value<bool> reconciled,
      Value<String?> flag,
      Value<String?> split,
      Value<String?> bankReference,
      Value<int> rowid,
    });
typedef $$TransactionsTableUpdateCompanionBuilder =
    TransactionsCompanion Function({
      Value<String> id,
      Value<String?> accountId,
      Value<String?> date,
      Value<String> payee,
      Value<String> memo,
      Value<int> amount,
      Value<String?> categoryId,
      Value<bool> inflow,
      Value<bool> cleared,
      Value<String?> transferId,
      Value<bool> pending,
      Value<String> bankLabel,
      Value<bool> deleted,
      Value<bool> reconciled,
      Value<String?> flag,
      Value<String?> split,
      Value<String?> bankReference,
      Value<int> rowid,
    });

class $$TransactionsTableFilterComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payee => $composableBuilder(
    column: $table.payee,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memo => $composableBuilder(
    column: $table.memo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get inflow => $composableBuilder(
    column: $table.inflow,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get cleared => $composableBuilder(
    column: $table.cleared,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transferId => $composableBuilder(
    column: $table.transferId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get pending => $composableBuilder(
    column: $table.pending,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bankLabel => $composableBuilder(
    column: $table.bankLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get reconciled => $composableBuilder(
    column: $table.reconciled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flag => $composableBuilder(
    column: $table.flag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get split => $composableBuilder(
    column: $table.split,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bankReference => $composableBuilder(
    column: $table.bankReference,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TransactionsTableOrderingComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payee => $composableBuilder(
    column: $table.payee,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memo => $composableBuilder(
    column: $table.memo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get inflow => $composableBuilder(
    column: $table.inflow,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get cleared => $composableBuilder(
    column: $table.cleared,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transferId => $composableBuilder(
    column: $table.transferId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get pending => $composableBuilder(
    column: $table.pending,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bankLabel => $composableBuilder(
    column: $table.bankLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get reconciled => $composableBuilder(
    column: $table.reconciled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flag => $composableBuilder(
    column: $table.flag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get split => $composableBuilder(
    column: $table.split,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bankReference => $composableBuilder(
    column: $table.bankReference,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TransactionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<String> get payee =>
      $composableBuilder(column: $table.payee, builder: (column) => column);

  GeneratedColumn<String> get memo =>
      $composableBuilder(column: $table.memo, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get inflow =>
      $composableBuilder(column: $table.inflow, builder: (column) => column);

  GeneratedColumn<bool> get cleared =>
      $composableBuilder(column: $table.cleared, builder: (column) => column);

  GeneratedColumn<String> get transferId => $composableBuilder(
    column: $table.transferId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get pending =>
      $composableBuilder(column: $table.pending, builder: (column) => column);

  GeneratedColumn<String> get bankLabel =>
      $composableBuilder(column: $table.bankLabel, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<bool> get reconciled => $composableBuilder(
    column: $table.reconciled,
    builder: (column) => column,
  );

  GeneratedColumn<String> get flag =>
      $composableBuilder(column: $table.flag, builder: (column) => column);

  GeneratedColumn<String> get split =>
      $composableBuilder(column: $table.split, builder: (column) => column);

  GeneratedColumn<String> get bankReference => $composableBuilder(
    column: $table.bankReference,
    builder: (column) => column,
  );
}

class $$TransactionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransactionsTable,
          TransactionRow,
          $$TransactionsTableFilterComposer,
          $$TransactionsTableOrderingComposer,
          $$TransactionsTableAnnotationComposer,
          $$TransactionsTableCreateCompanionBuilder,
          $$TransactionsTableUpdateCompanionBuilder,
          (
            TransactionRow,
            BaseReferences<_$AppDatabase, $TransactionsTable, TransactionRow>,
          ),
          TransactionRow,
          PrefetchHooks Function()
        > {
  $$TransactionsTableTableManager(_$AppDatabase db, $TransactionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransactionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String?> date = const Value.absent(),
                Value<String> payee = const Value.absent(),
                Value<String> memo = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<bool> inflow = const Value.absent(),
                Value<bool> cleared = const Value.absent(),
                Value<String?> transferId = const Value.absent(),
                Value<bool> pending = const Value.absent(),
                Value<String> bankLabel = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<bool> reconciled = const Value.absent(),
                Value<String?> flag = const Value.absent(),
                Value<String?> split = const Value.absent(),
                Value<String?> bankReference = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionsCompanion(
                id: id,
                accountId: accountId,
                date: date,
                payee: payee,
                memo: memo,
                amount: amount,
                categoryId: categoryId,
                inflow: inflow,
                cleared: cleared,
                transferId: transferId,
                pending: pending,
                bankLabel: bankLabel,
                deleted: deleted,
                reconciled: reconciled,
                flag: flag,
                split: split,
                bankReference: bankReference,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> accountId = const Value.absent(),
                Value<String?> date = const Value.absent(),
                Value<String> payee = const Value.absent(),
                Value<String> memo = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<bool> inflow = const Value.absent(),
                Value<bool> cleared = const Value.absent(),
                Value<String?> transferId = const Value.absent(),
                Value<bool> pending = const Value.absent(),
                Value<String> bankLabel = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<bool> reconciled = const Value.absent(),
                Value<String?> flag = const Value.absent(),
                Value<String?> split = const Value.absent(),
                Value<String?> bankReference = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionsCompanion.insert(
                id: id,
                accountId: accountId,
                date: date,
                payee: payee,
                memo: memo,
                amount: amount,
                categoryId: categoryId,
                inflow: inflow,
                cleared: cleared,
                transferId: transferId,
                pending: pending,
                bankLabel: bankLabel,
                deleted: deleted,
                reconciled: reconciled,
                flag: flag,
                split: split,
                bankReference: bankReference,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TransactionsTable, TransactionRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $TransactionsTable,
                    TransactionRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TransactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransactionsTable,
      TransactionRow,
      $$TransactionsTableFilterComposer,
      $$TransactionsTableOrderingComposer,
      $$TransactionsTableAnnotationComposer,
      $$TransactionsTableCreateCompanionBuilder,
      $$TransactionsTableUpdateCompanionBuilder,
      (
        TransactionRow,
        BaseReferences<_$AppDatabase, $TransactionsTable, TransactionRow>,
      ),
      TransactionRow,
      PrefetchHooks Function()
    >;
typedef $$ScheduledTransactionsTableCreateCompanionBuilder =
    ScheduledTransactionsCompanion Function({
      required String id,
      Value<String?> accountId,
      Value<String?> date,
      Value<String> payee,
      Value<String> memo,
      Value<int> amount,
      Value<String?> categoryId,
      Value<bool> inflow,
      Value<String?> transferAccountId,
      Value<String?> every,
      Value<int?> day,
      Value<String?> split,
      Value<String?> flag,
      Value<bool> deleted,
      Value<int> rowid,
    });
typedef $$ScheduledTransactionsTableUpdateCompanionBuilder =
    ScheduledTransactionsCompanion Function({
      Value<String> id,
      Value<String?> accountId,
      Value<String?> date,
      Value<String> payee,
      Value<String> memo,
      Value<int> amount,
      Value<String?> categoryId,
      Value<bool> inflow,
      Value<String?> transferAccountId,
      Value<String?> every,
      Value<int?> day,
      Value<String?> split,
      Value<String?> flag,
      Value<bool> deleted,
      Value<int> rowid,
    });

class $$ScheduledTransactionsTableFilterComposer
    extends Composer<_$AppDatabase, $ScheduledTransactionsTable> {
  $$ScheduledTransactionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payee => $composableBuilder(
    column: $table.payee,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memo => $composableBuilder(
    column: $table.memo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get inflow => $composableBuilder(
    column: $table.inflow,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transferAccountId => $composableBuilder(
    column: $table.transferAccountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get every => $composableBuilder(
    column: $table.every,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get split => $composableBuilder(
    column: $table.split,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flag => $composableBuilder(
    column: $table.flag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ScheduledTransactionsTableOrderingComposer
    extends Composer<_$AppDatabase, $ScheduledTransactionsTable> {
  $$ScheduledTransactionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payee => $composableBuilder(
    column: $table.payee,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memo => $composableBuilder(
    column: $table.memo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get inflow => $composableBuilder(
    column: $table.inflow,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transferAccountId => $composableBuilder(
    column: $table.transferAccountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get every => $composableBuilder(
    column: $table.every,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get split => $composableBuilder(
    column: $table.split,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flag => $composableBuilder(
    column: $table.flag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ScheduledTransactionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ScheduledTransactionsTable> {
  $$ScheduledTransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<String> get payee =>
      $composableBuilder(column: $table.payee, builder: (column) => column);

  GeneratedColumn<String> get memo =>
      $composableBuilder(column: $table.memo, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get inflow =>
      $composableBuilder(column: $table.inflow, builder: (column) => column);

  GeneratedColumn<String> get transferAccountId => $composableBuilder(
    column: $table.transferAccountId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get every =>
      $composableBuilder(column: $table.every, builder: (column) => column);

  GeneratedColumn<int> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<String> get split =>
      $composableBuilder(column: $table.split, builder: (column) => column);

  GeneratedColumn<String> get flag =>
      $composableBuilder(column: $table.flag, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);
}

class $$ScheduledTransactionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ScheduledTransactionsTable,
          ScheduledRow,
          $$ScheduledTransactionsTableFilterComposer,
          $$ScheduledTransactionsTableOrderingComposer,
          $$ScheduledTransactionsTableAnnotationComposer,
          $$ScheduledTransactionsTableCreateCompanionBuilder,
          $$ScheduledTransactionsTableUpdateCompanionBuilder,
          (
            ScheduledRow,
            BaseReferences<
              _$AppDatabase,
              $ScheduledTransactionsTable,
              ScheduledRow
            >,
          ),
          ScheduledRow,
          PrefetchHooks Function()
        > {
  $$ScheduledTransactionsTableTableManager(
    _$AppDatabase db,
    $ScheduledTransactionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ScheduledTransactionsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$ScheduledTransactionsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ScheduledTransactionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String?> date = const Value.absent(),
                Value<String> payee = const Value.absent(),
                Value<String> memo = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<bool> inflow = const Value.absent(),
                Value<String?> transferAccountId = const Value.absent(),
                Value<String?> every = const Value.absent(),
                Value<int?> day = const Value.absent(),
                Value<String?> split = const Value.absent(),
                Value<String?> flag = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScheduledTransactionsCompanion(
                id: id,
                accountId: accountId,
                date: date,
                payee: payee,
                memo: memo,
                amount: amount,
                categoryId: categoryId,
                inflow: inflow,
                transferAccountId: transferAccountId,
                every: every,
                day: day,
                split: split,
                flag: flag,
                deleted: deleted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> accountId = const Value.absent(),
                Value<String?> date = const Value.absent(),
                Value<String> payee = const Value.absent(),
                Value<String> memo = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<bool> inflow = const Value.absent(),
                Value<String?> transferAccountId = const Value.absent(),
                Value<String?> every = const Value.absent(),
                Value<int?> day = const Value.absent(),
                Value<String?> split = const Value.absent(),
                Value<String?> flag = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScheduledTransactionsCompanion.insert(
                id: id,
                accountId: accountId,
                date: date,
                payee: payee,
                memo: memo,
                amount: amount,
                categoryId: categoryId,
                inflow: inflow,
                transferAccountId: transferAccountId,
                every: every,
                day: day,
                split: split,
                flag: flag,
                deleted: deleted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ScheduledTransactionsTable, ScheduledRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ScheduledTransactionsTable,
                    ScheduledRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ScheduledTransactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ScheduledTransactionsTable,
      ScheduledRow,
      $$ScheduledTransactionsTableFilterComposer,
      $$ScheduledTransactionsTableOrderingComposer,
      $$ScheduledTransactionsTableAnnotationComposer,
      $$ScheduledTransactionsTableCreateCompanionBuilder,
      $$ScheduledTransactionsTableUpdateCompanionBuilder,
      (
        ScheduledRow,
        BaseReferences<
          _$AppDatabase,
          $ScheduledTransactionsTable,
          ScheduledRow
        >,
      ),
      ScheduledRow,
      PrefetchHooks Function()
    >;
typedef $$BudgetSettingsTableCreateCompanionBuilder =
    BudgetSettingsCompanion Function({
      required String id,
      Value<String?> value,
      Value<int> rowid,
    });
typedef $$BudgetSettingsTableUpdateCompanionBuilder =
    BudgetSettingsCompanion Function({
      Value<String> id,
      Value<String?> value,
      Value<int> rowid,
    });

class $$BudgetSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $BudgetSettingsTable> {
  $$BudgetSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BudgetSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $BudgetSettingsTable> {
  $$BudgetSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BudgetSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BudgetSettingsTable> {
  $$BudgetSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$BudgetSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BudgetSettingsTable,
          SettingRow,
          $$BudgetSettingsTableFilterComposer,
          $$BudgetSettingsTableOrderingComposer,
          $$BudgetSettingsTableAnnotationComposer,
          $$BudgetSettingsTableCreateCompanionBuilder,
          $$BudgetSettingsTableUpdateCompanionBuilder,
          (
            SettingRow,
            BaseReferences<_$AppDatabase, $BudgetSettingsTable, SettingRow>,
          ),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$BudgetSettingsTableTableManager(
    _$AppDatabase db,
    $BudgetSettingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BudgetSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BudgetSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BudgetSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String?> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => BudgetSettingsCompanion(id: id, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BudgetSettingsCompanion.insert(
                id: id,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BudgetSettingsTable, SettingRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $BudgetSettingsTable,
                    SettingRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BudgetSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BudgetSettingsTable,
      SettingRow,
      $$BudgetSettingsTableFilterComposer,
      $$BudgetSettingsTableOrderingComposer,
      $$BudgetSettingsTableAnnotationComposer,
      $$BudgetSettingsTableCreateCompanionBuilder,
      $$BudgetSettingsTableUpdateCompanionBuilder,
      (
        SettingRow,
        BaseReferences<_$AppDatabase, $BudgetSettingsTable, SettingRow>,
      ),
      SettingRow,
      PrefetchHooks Function()
    >;
typedef $$PayeesTableCreateCompanionBuilder = PayeesCompanion Function({
  required String id,
  Value<String> name,
  Value<String?> categoryId,
  Value<String?> labelContains,
  Value<bool> suggest,
  Value<bool> fromLabel,
  Value<bool> deleted,
  Value<int> rowid,
});
typedef $$PayeesTableUpdateCompanionBuilder = PayeesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String?> categoryId,
  Value<String?> labelContains,
  Value<bool> suggest,
  Value<bool> fromLabel,
  Value<bool> deleted,
  Value<int> rowid,
});

class $$PayeesTableFilterComposer
    extends Composer<_$AppDatabase, $PayeesTable> {
  $$PayeesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get labelContains => $composableBuilder(
    column: $table.labelContains,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get suggest => $composableBuilder(
    column: $table.suggest,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get fromLabel => $composableBuilder(
    column: $table.fromLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PayeesTableOrderingComposer
    extends Composer<_$AppDatabase, $PayeesTable> {
  $$PayeesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get labelContains => $composableBuilder(
    column: $table.labelContains,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get suggest => $composableBuilder(
    column: $table.suggest,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get fromLabel => $composableBuilder(
    column: $table.fromLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PayeesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PayeesTable> {
  $$PayeesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get labelContains => $composableBuilder(
    column: $table.labelContains,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get suggest =>
      $composableBuilder(column: $table.suggest, builder: (column) => column);

  GeneratedColumn<bool> get fromLabel =>
      $composableBuilder(column: $table.fromLabel, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);
}

class $$PayeesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PayeesTable,
          PayeeRow,
          $$PayeesTableFilterComposer,
          $$PayeesTableOrderingComposer,
          $$PayeesTableAnnotationComposer,
          $$PayeesTableCreateCompanionBuilder,
          $$PayeesTableUpdateCompanionBuilder,
          (PayeeRow, BaseReferences<_$AppDatabase, $PayeesTable, PayeeRow>),
          PayeeRow,
          PrefetchHooks Function()
        > {
  $$PayeesTableTableManager(_$AppDatabase db, $PayeesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PayeesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PayeesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PayeesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> labelContains = const Value.absent(),
                Value<bool> suggest = const Value.absent(),
                Value<bool> fromLabel = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PayeesCompanion(
                id: id,
                name: name,
                categoryId: categoryId,
                labelContains: labelContains,
                suggest: suggest,
                fromLabel: fromLabel,
                deleted: deleted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> name = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> labelContains = const Value.absent(),
                Value<bool> suggest = const Value.absent(),
                Value<bool> fromLabel = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PayeesCompanion.insert(
                id: id,
                name: name,
                categoryId: categoryId,
                labelContains: labelContains,
                suggest: suggest,
                fromLabel: fromLabel,
                deleted: deleted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PayeesTable, PayeeRow>(table),
                  BaseReferences<_$AppDatabase, $PayeesTable, PayeeRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PayeesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PayeesTable,
      PayeeRow,
      $$PayeesTableFilterComposer,
      $$PayeesTableOrderingComposer,
      $$PayeesTableAnnotationComposer,
      $$PayeesTableCreateCompanionBuilder,
      $$PayeesTableUpdateCompanionBuilder,
      (PayeeRow, BaseReferences<_$AppDatabase, $PayeesTable, PayeeRow>),
      PayeeRow,
      PrefetchHooks Function()
    >;
typedef $$PayeeRulesTableCreateCompanionBuilder = PayeeRulesCompanion Function({
  required String id,
  Value<String> payeeId,
  Value<String> kind,
  Value<String> pattern,
  Value<String?> accountId,
  Value<int?> amountMin,
  Value<int?> amountMax,
  Value<bool> deleted,
  Value<int> rowid,
});
typedef $$PayeeRulesTableUpdateCompanionBuilder = PayeeRulesCompanion Function({
  Value<String> id,
  Value<String> payeeId,
  Value<String> kind,
  Value<String> pattern,
  Value<String?> accountId,
  Value<int?> amountMin,
  Value<int?> amountMax,
  Value<bool> deleted,
  Value<int> rowid,
});

class $$PayeeRulesTableFilterComposer
    extends Composer<_$AppDatabase, $PayeeRulesTable> {
  $$PayeeRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payeeId => $composableBuilder(
    column: $table.payeeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pattern => $composableBuilder(
    column: $table.pattern,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountMin => $composableBuilder(
    column: $table.amountMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountMax => $composableBuilder(
    column: $table.amountMax,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PayeeRulesTableOrderingComposer
    extends Composer<_$AppDatabase, $PayeeRulesTable> {
  $$PayeeRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payeeId => $composableBuilder(
    column: $table.payeeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pattern => $composableBuilder(
    column: $table.pattern,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountMin => $composableBuilder(
    column: $table.amountMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountMax => $composableBuilder(
    column: $table.amountMax,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PayeeRulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PayeeRulesTable> {
  $$PayeeRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payeeId =>
      $composableBuilder(column: $table.payeeId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get pattern =>
      $composableBuilder(column: $table.pattern, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<int> get amountMin =>
      $composableBuilder(column: $table.amountMin, builder: (column) => column);

  GeneratedColumn<int> get amountMax =>
      $composableBuilder(column: $table.amountMax, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);
}

class $$PayeeRulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PayeeRulesTable,
          PayeeRuleRow,
          $$PayeeRulesTableFilterComposer,
          $$PayeeRulesTableOrderingComposer,
          $$PayeeRulesTableAnnotationComposer,
          $$PayeeRulesTableCreateCompanionBuilder,
          $$PayeeRulesTableUpdateCompanionBuilder,
          (
            PayeeRuleRow,
            BaseReferences<_$AppDatabase, $PayeeRulesTable, PayeeRuleRow>,
          ),
          PayeeRuleRow,
          PrefetchHooks Function()
        > {
  $$PayeeRulesTableTableManager(_$AppDatabase db, $PayeeRulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PayeeRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PayeeRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PayeeRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> payeeId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> pattern = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<int?> amountMin = const Value.absent(),
                Value<int?> amountMax = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PayeeRulesCompanion(
                id: id,
                payeeId: payeeId,
                kind: kind,
                pattern: pattern,
                accountId: accountId,
                amountMin: amountMin,
                amountMax: amountMax,
                deleted: deleted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> payeeId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> pattern = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<int?> amountMin = const Value.absent(),
                Value<int?> amountMax = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PayeeRulesCompanion.insert(
                id: id,
                payeeId: payeeId,
                kind: kind,
                pattern: pattern,
                accountId: accountId,
                amountMin: amountMin,
                amountMax: amountMax,
                deleted: deleted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PayeeRulesTable, PayeeRuleRow>(table),
                  BaseReferences<_$AppDatabase, $PayeeRulesTable, PayeeRuleRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PayeeRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PayeeRulesTable,
      PayeeRuleRow,
      $$PayeeRulesTableFilterComposer,
      $$PayeeRulesTableOrderingComposer,
      $$PayeeRulesTableAnnotationComposer,
      $$PayeeRulesTableCreateCompanionBuilder,
      $$PayeeRulesTableUpdateCompanionBuilder,
      (
        PayeeRuleRow,
        BaseReferences<_$AppDatabase, $PayeeRulesTable, PayeeRuleRow>,
      ),
      PayeeRuleRow,
      PrefetchHooks Function()
    >;
typedef $$BankConnectionsTableCreateCompanionBuilder =
    BankConnectionsCompanion Function({
      required String id,
      Value<String> bank,
      Value<String?> country,
      Value<String?> sessionId,
      Value<String?> validUntil,
      Value<int?> consentDays,
      Value<String> frequency,
      Value<bool> deleted,
      Value<int> rowid,
    });
typedef $$BankConnectionsTableUpdateCompanionBuilder =
    BankConnectionsCompanion Function({
      Value<String> id,
      Value<String> bank,
      Value<String?> country,
      Value<String?> sessionId,
      Value<String?> validUntil,
      Value<int?> consentDays,
      Value<String> frequency,
      Value<bool> deleted,
      Value<int> rowid,
    });

class $$BankConnectionsTableFilterComposer
    extends Composer<_$AppDatabase, $BankConnectionsTable> {
  $$BankConnectionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bank => $composableBuilder(
    column: $table.bank,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get country => $composableBuilder(
    column: $table.country,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get validUntil => $composableBuilder(
    column: $table.validUntil,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get consentDays => $composableBuilder(
    column: $table.consentDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get frequency => $composableBuilder(
    column: $table.frequency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BankConnectionsTableOrderingComposer
    extends Composer<_$AppDatabase, $BankConnectionsTable> {
  $$BankConnectionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bank => $composableBuilder(
    column: $table.bank,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get country => $composableBuilder(
    column: $table.country,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get validUntil => $composableBuilder(
    column: $table.validUntil,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get consentDays => $composableBuilder(
    column: $table.consentDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get frequency => $composableBuilder(
    column: $table.frequency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BankConnectionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BankConnectionsTable> {
  $$BankConnectionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get bank =>
      $composableBuilder(column: $table.bank, builder: (column) => column);

  GeneratedColumn<String> get country =>
      $composableBuilder(column: $table.country, builder: (column) => column);

  GeneratedColumn<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<String> get validUntil => $composableBuilder(
    column: $table.validUntil,
    builder: (column) => column,
  );

  GeneratedColumn<int> get consentDays => $composableBuilder(
    column: $table.consentDays,
    builder: (column) => column,
  );

  GeneratedColumn<String> get frequency =>
      $composableBuilder(column: $table.frequency, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);
}

class $$BankConnectionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BankConnectionsTable,
          BankConnectionRow,
          $$BankConnectionsTableFilterComposer,
          $$BankConnectionsTableOrderingComposer,
          $$BankConnectionsTableAnnotationComposer,
          $$BankConnectionsTableCreateCompanionBuilder,
          $$BankConnectionsTableUpdateCompanionBuilder,
          (
            BankConnectionRow,
            BaseReferences<
              _$AppDatabase,
              $BankConnectionsTable,
              BankConnectionRow
            >,
          ),
          BankConnectionRow,
          PrefetchHooks Function()
        > {
  $$BankConnectionsTableTableManager(
    _$AppDatabase db,
    $BankConnectionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BankConnectionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BankConnectionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BankConnectionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> bank = const Value.absent(),
                Value<String?> country = const Value.absent(),
                Value<String?> sessionId = const Value.absent(),
                Value<String?> validUntil = const Value.absent(),
                Value<int?> consentDays = const Value.absent(),
                Value<String> frequency = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BankConnectionsCompanion(
                id: id,
                bank: bank,
                country: country,
                sessionId: sessionId,
                validUntil: validUntil,
                consentDays: consentDays,
                frequency: frequency,
                deleted: deleted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> bank = const Value.absent(),
                Value<String?> country = const Value.absent(),
                Value<String?> sessionId = const Value.absent(),
                Value<String?> validUntil = const Value.absent(),
                Value<int?> consentDays = const Value.absent(),
                Value<String> frequency = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BankConnectionsCompanion.insert(
                id: id,
                bank: bank,
                country: country,
                sessionId: sessionId,
                validUntil: validUntil,
                consentDays: consentDays,
                frequency: frequency,
                deleted: deleted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BankConnectionsTable, BankConnectionRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $BankConnectionsTable,
                    BankConnectionRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BankConnectionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BankConnectionsTable,
      BankConnectionRow,
      $$BankConnectionsTableFilterComposer,
      $$BankConnectionsTableOrderingComposer,
      $$BankConnectionsTableAnnotationComposer,
      $$BankConnectionsTableCreateCompanionBuilder,
      $$BankConnectionsTableUpdateCompanionBuilder,
      (
        BankConnectionRow,
        BaseReferences<_$AppDatabase, $BankConnectionsTable, BankConnectionRow>,
      ),
      BankConnectionRow,
      PrefetchHooks Function()
    >;
typedef $$BankLinksTableCreateCompanionBuilder = BankLinksCompanion Function({
  required String id,
  Value<String?> connectionId,
  Value<String?> accountId,
  Value<String?> hash,
  Value<String?> uid,
  Value<String> name,
  Value<String?> iban,
  Value<String?> since,
  Value<bool> enabled,
  Value<bool> deleted,
  Value<int> rowid,
});
typedef $$BankLinksTableUpdateCompanionBuilder = BankLinksCompanion Function({
  Value<String> id,
  Value<String?> connectionId,
  Value<String?> accountId,
  Value<String?> hash,
  Value<String?> uid,
  Value<String> name,
  Value<String?> iban,
  Value<String?> since,
  Value<bool> enabled,
  Value<bool> deleted,
  Value<int> rowid,
});

class $$BankLinksTableFilterComposer
    extends Composer<_$AppDatabase, $BankLinksTable> {
  $$BankLinksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get connectionId => $composableBuilder(
    column: $table.connectionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hash => $composableBuilder(
    column: $table.hash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uid => $composableBuilder(
    column: $table.uid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iban => $composableBuilder(
    column: $table.iban,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get since => $composableBuilder(
    column: $table.since,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BankLinksTableOrderingComposer
    extends Composer<_$AppDatabase, $BankLinksTable> {
  $$BankLinksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get connectionId => $composableBuilder(
    column: $table.connectionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hash => $composableBuilder(
    column: $table.hash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uid => $composableBuilder(
    column: $table.uid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iban => $composableBuilder(
    column: $table.iban,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get since => $composableBuilder(
    column: $table.since,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BankLinksTableAnnotationComposer
    extends Composer<_$AppDatabase, $BankLinksTable> {
  $$BankLinksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get connectionId => $composableBuilder(
    column: $table.connectionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get hash =>
      $composableBuilder(column: $table.hash, builder: (column) => column);

  GeneratedColumn<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get iban =>
      $composableBuilder(column: $table.iban, builder: (column) => column);

  GeneratedColumn<String> get since =>
      $composableBuilder(column: $table.since, builder: (column) => column);

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);
}

class $$BankLinksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BankLinksTable,
          BankLinkRow,
          $$BankLinksTableFilterComposer,
          $$BankLinksTableOrderingComposer,
          $$BankLinksTableAnnotationComposer,
          $$BankLinksTableCreateCompanionBuilder,
          $$BankLinksTableUpdateCompanionBuilder,
          (
            BankLinkRow,
            BaseReferences<_$AppDatabase, $BankLinksTable, BankLinkRow>,
          ),
          BankLinkRow,
          PrefetchHooks Function()
        > {
  $$BankLinksTableTableManager(_$AppDatabase db, $BankLinksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BankLinksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BankLinksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BankLinksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> connectionId = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String?> hash = const Value.absent(),
                Value<String?> uid = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> iban = const Value.absent(),
                Value<String?> since = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BankLinksCompanion(
                id: id,
                connectionId: connectionId,
                accountId: accountId,
                hash: hash,
                uid: uid,
                name: name,
                iban: iban,
                since: since,
                enabled: enabled,
                deleted: deleted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> connectionId = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String?> hash = const Value.absent(),
                Value<String?> uid = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> iban = const Value.absent(),
                Value<String?> since = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BankLinksCompanion.insert(
                id: id,
                connectionId: connectionId,
                accountId: accountId,
                hash: hash,
                uid: uid,
                name: name,
                iban: iban,
                since: since,
                enabled: enabled,
                deleted: deleted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BankLinksTable, BankLinkRow>(table),
                  BaseReferences<_$AppDatabase, $BankLinksTable, BankLinkRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BankLinksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BankLinksTable,
      BankLinkRow,
      $$BankLinksTableFilterComposer,
      $$BankLinksTableOrderingComposer,
      $$BankLinksTableAnnotationComposer,
      $$BankLinksTableCreateCompanionBuilder,
      $$BankLinksTableUpdateCompanionBuilder,
      (
        BankLinkRow,
        BaseReferences<_$AppDatabase, $BankLinksTable, BankLinkRow>,
      ),
      BankLinkRow,
      PrefetchHooks Function()
    >;
typedef $$MonthNotesTableCreateCompanionBuilder = MonthNotesCompanion Function({
  required String id,
  Value<String?> note,
  Value<int> rowid,
});
typedef $$MonthNotesTableUpdateCompanionBuilder = MonthNotesCompanion Function({
  Value<String> id,
  Value<String?> note,
  Value<int> rowid,
});

class $$MonthNotesTableFilterComposer
    extends Composer<_$AppDatabase, $MonthNotesTable> {
  $$MonthNotesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MonthNotesTableOrderingComposer
    extends Composer<_$AppDatabase, $MonthNotesTable> {
  $$MonthNotesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MonthNotesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MonthNotesTable> {
  $$MonthNotesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);
}

class $$MonthNotesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MonthNotesTable,
          MonthNoteRow,
          $$MonthNotesTableFilterComposer,
          $$MonthNotesTableOrderingComposer,
          $$MonthNotesTableAnnotationComposer,
          $$MonthNotesTableCreateCompanionBuilder,
          $$MonthNotesTableUpdateCompanionBuilder,
          (
            MonthNoteRow,
            BaseReferences<_$AppDatabase, $MonthNotesTable, MonthNoteRow>,
          ),
          MonthNoteRow,
          PrefetchHooks Function()
        > {
  $$MonthNotesTableTableManager(_$AppDatabase db, $MonthNotesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MonthNotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MonthNotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MonthNotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String?> note = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => MonthNotesCompanion(id: id, note: note, rowid: rowid),
          createCompanionCallback: ({
            required String id,
            Value<String?> note = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => MonthNotesCompanion.insert(id: id, note: note, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MonthNotesTable, MonthNoteRow>(table),
                  BaseReferences<_$AppDatabase, $MonthNotesTable, MonthNoteRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MonthNotesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MonthNotesTable,
      MonthNoteRow,
      $$MonthNotesTableFilterComposer,
      $$MonthNotesTableOrderingComposer,
      $$MonthNotesTableAnnotationComposer,
      $$MonthNotesTableCreateCompanionBuilder,
      $$MonthNotesTableUpdateCompanionBuilder,
      (
        MonthNoteRow,
        BaseReferences<_$AppDatabase, $MonthNotesTable, MonthNoteRow>,
      ),
      MonthNoteRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$OpsTableTableManager get ops => $$OpsTableTableManager(_db, _db.ops);
  $$BatchesTableTableManager get batches =>
      $$BatchesTableTableManager(_db, _db.batches);
  $$MetaTableTableManager get meta => $$MetaTableTableManager(_db, _db.meta);
  $$CategoryGroupsTableTableManager get categoryGroups =>
      $$CategoryGroupsTableTableManager(_db, _db.categoryGroups);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$AssignmentsTableTableManager get assignments =>
      $$AssignmentsTableTableManager(_db, _db.assignments);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db, _db.accounts);
  $$TransactionsTableTableManager get transactions =>
      $$TransactionsTableTableManager(_db, _db.transactions);
  $$ScheduledTransactionsTableTableManager get scheduledTransactions =>
      $$ScheduledTransactionsTableTableManager(_db, _db.scheduledTransactions);
  $$BudgetSettingsTableTableManager get budgetSettings =>
      $$BudgetSettingsTableTableManager(_db, _db.budgetSettings);
  $$PayeesTableTableManager get payees =>
      $$PayeesTableTableManager(_db, _db.payees);
  $$PayeeRulesTableTableManager get payeeRules =>
      $$PayeeRulesTableTableManager(_db, _db.payeeRules);
  $$BankConnectionsTableTableManager get bankConnections =>
      $$BankConnectionsTableTableManager(_db, _db.bankConnections);
  $$BankLinksTableTableManager get bankLinks =>
      $$BankLinksTableTableManager(_db, _db.bankLinks);
  $$MonthNotesTableTableManager get monthNotes =>
      $$MonthNotesTableTableManager(_db, _db.monthNotes);
}
