// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_database.dart';

// ignore_for_file: type=lint
class $DeviceBudgetsTable extends DeviceBudgets
    with TableInfo<$DeviceBudgetsTable, DeviceBudget> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeviceBudgetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<BudgetState, String> state =
      GeneratedColumn<String>(
        'state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<BudgetState>($DeviceBudgetsTable.$converterstate);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastOpenMeta = const VerificationMeta(
    'lastOpen',
  );
  @override
  late final GeneratedColumn<DateTime> lastOpen = GeneratedColumn<DateTime>(
    'last_open',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> peers =
      GeneratedColumn<String>(
        'peers',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      ).withConverter<List<String>>($DeviceBudgetsTable.$converterpeers);
  @override
  List<GeneratedColumn> get $columns => [id, state, name, lastOpen, peers];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'device_budgets';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeviceBudget> instance, {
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
    if (data.containsKey('last_open')) {
      context.handle(
        _lastOpenMeta,
        lastOpen.isAcceptableOrUnknown(data['last_open']!, _lastOpenMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DeviceBudget map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeviceBudget(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      state: $DeviceBudgetsTable.$converterstate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}state'],
        )!,
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      lastOpen: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_open'],
      ),
      peers: $DeviceBudgetsTable.$converterpeers.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}peers'],
        )!,
      ),
    );
  }

  @override
  $DeviceBudgetsTable createAlias(String alias) {
    return $DeviceBudgetsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<BudgetState, String, String> $converterstate =
      const EnumNameConverter<BudgetState>(BudgetState.values);
  static JsonTypeConverter2<List<String>, String, Object?> $converterpeers =
      TypeConverter.json2(fromJson: (ids) => (ids! as List).cast<String>());
}

class DeviceBudget extends DataClass implements Insertable<DeviceBudget> {
  final String id;
  final BudgetState state;

  /// As of the last time it closed, like the columns below.
  final String? name;
  final DateTime? lastOpen;

  /// The ids of the devices paired with it.
  final List<String> peers;
  const DeviceBudget({
    required this.id,
    required this.state,
    this.name,
    this.lastOpen,
    required this.peers,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['state'] = Variable<String>(
        $DeviceBudgetsTable.$converterstate.toSql(state),
      );
    }
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    if (!nullToAbsent || lastOpen != null) {
      map['last_open'] = Variable<DateTime>(lastOpen);
    }
    {
      map['peers'] = Variable<String>(
        $DeviceBudgetsTable.$converterpeers.toSql(peers),
      );
    }
    return map;
  }

  DeviceBudgetsCompanion toCompanion(bool nullToAbsent) {
    return DeviceBudgetsCompanion(
      id: Value(id),
      state: Value(state),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      lastOpen: lastOpen == null && nullToAbsent
          ? const Value.absent()
          : Value(lastOpen),
      peers: Value(peers),
    );
  }

  factory DeviceBudget.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeviceBudget(
      id: serializer.fromJson<String>(json['id']),
      state: $DeviceBudgetsTable.$converterstate.fromJson(
        serializer.fromJson<String>(json['state']),
      ),
      name: serializer.fromJson<String?>(json['name']),
      lastOpen: serializer.fromJson<DateTime?>(json['lastOpen']),
      peers: $DeviceBudgetsTable.$converterpeers.fromJson(
        serializer.fromJson<Object?>(json['peers']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'state': serializer.toJson<String>(
        $DeviceBudgetsTable.$converterstate.toJson(state),
      ),
      'name': serializer.toJson<String?>(name),
      'lastOpen': serializer.toJson<DateTime?>(lastOpen),
      'peers': serializer.toJson<Object?>(
        $DeviceBudgetsTable.$converterpeers.toJson(peers),
      ),
    };
  }

  DeviceBudget copyWith({
    String? id,
    BudgetState? state,
    Value<String?> name = const Value.absent(),
    Value<DateTime?> lastOpen = const Value.absent(),
    List<String>? peers,
  }) => DeviceBudget(
    id: id ?? this.id,
    state: state ?? this.state,
    name: name.present ? name.value : this.name,
    lastOpen: lastOpen.present ? lastOpen.value : this.lastOpen,
    peers: peers ?? this.peers,
  );
  DeviceBudget copyWithCompanion(DeviceBudgetsCompanion data) {
    return DeviceBudget(
      id: data.id.present ? data.id.value : this.id,
      state: data.state.present ? data.state.value : this.state,
      name: data.name.present ? data.name.value : this.name,
      lastOpen: data.lastOpen.present ? data.lastOpen.value : this.lastOpen,
      peers: data.peers.present ? data.peers.value : this.peers,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeviceBudget(')
          ..write('id: $id, ')
          ..write('state: $state, ')
          ..write('name: $name, ')
          ..write('lastOpen: $lastOpen, ')
          ..write('peers: $peers')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, state, name, lastOpen, peers);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeviceBudget &&
          other.id == this.id &&
          other.state == this.state &&
          other.name == this.name &&
          other.lastOpen == this.lastOpen &&
          other.peers == this.peers);
}

class DeviceBudgetsCompanion extends UpdateCompanion<DeviceBudget> {
  final Value<String> id;
  final Value<BudgetState> state;
  final Value<String?> name;
  final Value<DateTime?> lastOpen;
  final Value<List<String>> peers;
  final Value<int> rowid;
  const DeviceBudgetsCompanion({
    this.id = const Value.absent(),
    this.state = const Value.absent(),
    this.name = const Value.absent(),
    this.lastOpen = const Value.absent(),
    this.peers = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DeviceBudgetsCompanion.insert({
    required String id,
    required BudgetState state,
    this.name = const Value.absent(),
    this.lastOpen = const Value.absent(),
    this.peers = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       state = Value(state);
  static Insertable<DeviceBudget> custom({
    Expression<String>? id,
    Expression<String>? state,
    Expression<String>? name,
    Expression<DateTime>? lastOpen,
    Expression<String>? peers,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (state != null) 'state': state,
      if (name != null) 'name': name,
      if (lastOpen != null) 'last_open': lastOpen,
      if (peers != null) 'peers': peers,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DeviceBudgetsCompanion copyWith({
    Value<String>? id,
    Value<BudgetState>? state,
    Value<String?>? name,
    Value<DateTime?>? lastOpen,
    Value<List<String>>? peers,
    Value<int>? rowid,
  }) {
    return DeviceBudgetsCompanion(
      id: id ?? this.id,
      state: state ?? this.state,
      name: name ?? this.name,
      lastOpen: lastOpen ?? this.lastOpen,
      peers: peers ?? this.peers,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(
        $DeviceBudgetsTable.$converterstate.toSql(state.value),
      );
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (lastOpen.present) {
      map['last_open'] = Variable<DateTime>(lastOpen.value);
    }
    if (peers.present) {
      map['peers'] = Variable<String>(
        $DeviceBudgetsTable.$converterpeers.toSql(peers.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DeviceBudgetsCompanion(')
          ..write('id: $id, ')
          ..write('state: $state, ')
          ..write('name: $name, ')
          ..write('lastOpen: $lastOpen, ')
          ..write('peers: $peers, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DeviceMetaTable extends DeviceMeta
    with TableInfo<$DeviceMetaTable, DeviceMetaData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeviceMetaTable(this.attachedDatabase, [this._alias]);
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
  static const String $name = 'device_meta';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeviceMetaData> instance, {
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
  DeviceMetaData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeviceMetaData(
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
  $DeviceMetaTable createAlias(String alias) {
    return $DeviceMetaTable(attachedDatabase, alias);
  }
}

class DeviceMetaData extends DataClass implements Insertable<DeviceMetaData> {
  final String key;
  final String value;
  const DeviceMetaData({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  DeviceMetaCompanion toCompanion(bool nullToAbsent) {
    return DeviceMetaCompanion(key: Value(key), value: Value(value));
  }

  factory DeviceMetaData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeviceMetaData(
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

  DeviceMetaData copyWith({String? key, String? value}) =>
      DeviceMetaData(key: key ?? this.key, value: value ?? this.value);
  DeviceMetaData copyWithCompanion(DeviceMetaCompanion data) {
    return DeviceMetaData(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeviceMetaData(')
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
      (other is DeviceMetaData &&
          other.key == this.key &&
          other.value == this.value);
}

class DeviceMetaCompanion extends UpdateCompanion<DeviceMetaData> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const DeviceMetaCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DeviceMetaCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<DeviceMetaData> custom({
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

  DeviceMetaCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return DeviceMetaCompanion(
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
    return (StringBuffer('DeviceMetaCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$DeviceDatabase extends GeneratedDatabase {
  _$DeviceDatabase(QueryExecutor e) : super(e);
  $DeviceDatabaseManager get managers => $DeviceDatabaseManager(this);
  late final $DeviceBudgetsTable deviceBudgets = $DeviceBudgetsTable(this);
  late final $DeviceMetaTable deviceMeta = $DeviceMetaTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    deviceBudgets,
    deviceMeta,
  ];
}

typedef $$DeviceBudgetsTableCreateCompanionBuilder =
    DeviceBudgetsCompanion Function({
      required String id,
      required BudgetState state,
      Value<String?> name,
      Value<DateTime?> lastOpen,
      Value<List<String>> peers,
      Value<int> rowid,
    });
typedef $$DeviceBudgetsTableUpdateCompanionBuilder =
    DeviceBudgetsCompanion Function({
      Value<String> id,
      Value<BudgetState> state,
      Value<String?> name,
      Value<DateTime?> lastOpen,
      Value<List<String>> peers,
      Value<int> rowid,
    });

class $$DeviceBudgetsTableFilterComposer
    extends Composer<_$DeviceDatabase, $DeviceBudgetsTable> {
  $$DeviceBudgetsTableFilterComposer({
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

  ColumnWithTypeConverterFilters<BudgetState, BudgetState, String> get state =>
      $composableBuilder(
        column: $table.state,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastOpen => $composableBuilder(
    column: $table.lastOpen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<String>, List<String>, String>
  get peers => $composableBuilder(
    column: $table.peers,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );
}

class $$DeviceBudgetsTableOrderingComposer
    extends Composer<_$DeviceDatabase, $DeviceBudgetsTable> {
  $$DeviceBudgetsTableOrderingComposer({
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

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastOpen => $composableBuilder(
    column: $table.lastOpen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get peers => $composableBuilder(
    column: $table.peers,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DeviceBudgetsTableAnnotationComposer
    extends Composer<_$DeviceDatabase, $DeviceBudgetsTable> {
  $$DeviceBudgetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<BudgetState, String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<DateTime> get lastOpen =>
      $composableBuilder(column: $table.lastOpen, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get peers =>
      $composableBuilder(column: $table.peers, builder: (column) => column);
}

class $$DeviceBudgetsTableTableManager
    extends
        RootTableManager<
          _$DeviceDatabase,
          $DeviceBudgetsTable,
          DeviceBudget,
          $$DeviceBudgetsTableFilterComposer,
          $$DeviceBudgetsTableOrderingComposer,
          $$DeviceBudgetsTableAnnotationComposer,
          $$DeviceBudgetsTableCreateCompanionBuilder,
          $$DeviceBudgetsTableUpdateCompanionBuilder,
          (
            DeviceBudget,
            BaseReferences<_$DeviceDatabase, $DeviceBudgetsTable, DeviceBudget>,
          ),
          DeviceBudget,
          PrefetchHooks Function()
        > {
  $$DeviceBudgetsTableTableManager(
    _$DeviceDatabase db,
    $DeviceBudgetsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DeviceBudgetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DeviceBudgetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DeviceBudgetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<BudgetState> state = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<DateTime?> lastOpen = const Value.absent(),
                Value<List<String>> peers = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DeviceBudgetsCompanion(
                id: id,
                state: state,
                name: name,
                lastOpen: lastOpen,
                peers: peers,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required BudgetState state,
                Value<String?> name = const Value.absent(),
                Value<DateTime?> lastOpen = const Value.absent(),
                Value<List<String>> peers = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DeviceBudgetsCompanion.insert(
                id: id,
                state: state,
                name: name,
                lastOpen: lastOpen,
                peers: peers,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DeviceBudgetsTable, DeviceBudget>(table),
                  BaseReferences<
                    _$DeviceDatabase,
                    $DeviceBudgetsTable,
                    DeviceBudget
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DeviceBudgetsTableProcessedTableManager =
    ProcessedTableManager<
      _$DeviceDatabase,
      $DeviceBudgetsTable,
      DeviceBudget,
      $$DeviceBudgetsTableFilterComposer,
      $$DeviceBudgetsTableOrderingComposer,
      $$DeviceBudgetsTableAnnotationComposer,
      $$DeviceBudgetsTableCreateCompanionBuilder,
      $$DeviceBudgetsTableUpdateCompanionBuilder,
      (
        DeviceBudget,
        BaseReferences<_$DeviceDatabase, $DeviceBudgetsTable, DeviceBudget>,
      ),
      DeviceBudget,
      PrefetchHooks Function()
    >;
typedef $$DeviceMetaTableCreateCompanionBuilder = DeviceMetaCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$DeviceMetaTableUpdateCompanionBuilder = DeviceMetaCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$DeviceMetaTableFilterComposer
    extends Composer<_$DeviceDatabase, $DeviceMetaTable> {
  $$DeviceMetaTableFilterComposer({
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

class $$DeviceMetaTableOrderingComposer
    extends Composer<_$DeviceDatabase, $DeviceMetaTable> {
  $$DeviceMetaTableOrderingComposer({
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

class $$DeviceMetaTableAnnotationComposer
    extends Composer<_$DeviceDatabase, $DeviceMetaTable> {
  $$DeviceMetaTableAnnotationComposer({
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

class $$DeviceMetaTableTableManager
    extends
        RootTableManager<
          _$DeviceDatabase,
          $DeviceMetaTable,
          DeviceMetaData,
          $$DeviceMetaTableFilterComposer,
          $$DeviceMetaTableOrderingComposer,
          $$DeviceMetaTableAnnotationComposer,
          $$DeviceMetaTableCreateCompanionBuilder,
          $$DeviceMetaTableUpdateCompanionBuilder,
          (
            DeviceMetaData,
            BaseReferences<_$DeviceDatabase, $DeviceMetaTable, DeviceMetaData>,
          ),
          DeviceMetaData,
          PrefetchHooks Function()
        > {
  $$DeviceMetaTableTableManager(_$DeviceDatabase db, $DeviceMetaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DeviceMetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DeviceMetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DeviceMetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => DeviceMetaCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => DeviceMetaCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DeviceMetaTable, DeviceMetaData>(table),
                  BaseReferences<
                    _$DeviceDatabase,
                    $DeviceMetaTable,
                    DeviceMetaData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DeviceMetaTableProcessedTableManager =
    ProcessedTableManager<
      _$DeviceDatabase,
      $DeviceMetaTable,
      DeviceMetaData,
      $$DeviceMetaTableFilterComposer,
      $$DeviceMetaTableOrderingComposer,
      $$DeviceMetaTableAnnotationComposer,
      $$DeviceMetaTableCreateCompanionBuilder,
      $$DeviceMetaTableUpdateCompanionBuilder,
      (
        DeviceMetaData,
        BaseReferences<_$DeviceDatabase, $DeviceMetaTable, DeviceMetaData>,
      ),
      DeviceMetaData,
      PrefetchHooks Function()
    >;

class $DeviceDatabaseManager {
  final _$DeviceDatabase _db;
  $DeviceDatabaseManager(this._db);
  $$DeviceBudgetsTableTableManager get deviceBudgets =>
      $$DeviceBudgetsTableTableManager(_db, _db.deviceBudgets);
  $$DeviceMetaTableTableManager get deviceMeta =>
      $$DeviceMetaTableTableManager(_db, _db.deviceMeta);
}
