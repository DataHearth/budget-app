import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../import/bank_sync.dart';
import 'budget_repository.dart';

part 'device_database.g.dart';

enum BudgetState {
  /// Its setup is not over.
  draft,
  ready,

  /// By the user, its file still to go.
  deleted,
}

/// A budget of this device. What it holds is in a database of its own, whose
/// file bears its id.
@DataClassName('DeviceBudget')
class DeviceBudgets extends Table {
  TextColumn get id => text()();
  TextColumn get state => textEnum<BudgetState>()();

  /// As of the last time it closed, like the columns below.
  TextColumn get name => text().nullable()();
  DateTimeColumn get lastOpen => dateTime().nullable()();

  /// The ids of the devices paired with it.
  TextColumn get peers => text()
      .map(
        TypeConverter.json2(fromJson: (ids) => (ids! as List).cast<String>()),
      )
      .withDefault(const Constant('[]'))();

  @override
  Set<Column> get primaryKey => {id};
}

/// What this device remembers whatever the budget, never synced: its
/// preferences by key, under `pref.`, which budget it opens, and what it
/// reaches the banks with.
class DeviceMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [DeviceBudgets, DeviceMeta])
class DeviceDatabase extends _$DeviceDatabase {
  DeviceDatabase(super.e);

  DeviceDatabase.defaults()
    : super(
        driftDatabase(
          name: 'device',
          native: const DriftNativeOptions(
            databaseDirectory: getApplicationSupportDirectory,
          ),
        ),
      );

  /// Puts the file of [DeviceDatabase.defaults], once closed, out of the way
  /// of a new one.
  static Future<void> setAside() async {
    final path =
        '${(await getApplicationSupportDirectory()).path}'
        '${Platform.pathSeparator}device.sqlite';
    for (final suffix in const ['', '-wal', '-shm', '-journal']) {
      final file = File('$path$suffix');
      if (await file.exists()) await file.rename('$path.unreadable$suffix');
    }
  }

  static const _pref = 'pref.';
  static const _home = 'home';
  static const _bankApp = 'bank.app';
  static const _bankConsents = 'bank.consents';

  /// How far [takePreferences] got.
  static const _taken = 'preferences_taken';

  @override
  int get schemaVersion => 1;

  Future<String?> _read(String key) async => (await (select(
    deviceMeta,
  )..where((m) => m.key.equals(key))).getSingleOrNull())?.value;

  Future<void> _write(String key, String value) => into(
    deviceMeta,
  ).insertOnConflictUpdate(DeviceMetaCompanion.insert(key: key, value: value));

  Future<Map<String, String>> preferences() async => {
    for (final m in await (select(
      deviceMeta,
    )..where((m) => m.key.like('$_pref%'))).get())
      m.key.substring(_pref.length): m.value,
  };

  /// Sets [key] to [value], or back to its default when null.
  Future<void> setPreference(String key, String? value) => value == null
      ? (delete(deviceMeta)..where((m) => m.key.equals('$_pref$key'))).go()
      : _write('$_pref$key', value);

  /// Takes over, once, the preferences that earlier versions kept in [budget].
  /// They leave it only once they are all safe here, and those set here since
  /// win. Returns whether there may be new ones here.
  Future<bool> takePreferences(BudgetRepository budget) async {
    final progress = await _read(_taken);
    if (progress == 'done') return false;
    if (progress == null) {
      final old = await budget.formerPreferences();
      await transaction(() async {
        for (final MapEntry(:key, :value) in old.entries) {
          await into(deviceMeta).insert(
            DeviceMetaCompanion.insert(key: '$_pref$key', value: value),
            mode: InsertMode.insertOrIgnore,
          );
        }
        await _write(_taken, 'copied');
      });
    }
    await budget.dropFormerPreferences();
    await _write(_taken, 'done');
    return progress == null;
  }

  // The banks.

  static BankAppSettings _appOf(String? text) => text == null
      ? const BankAppSettings()
      : BankAppSettings.fromJson(jsonDecode(text) as Map<String, Object?>);

  static List<BankConsent> _consentsOf(String? text) => [
    if (text != null)
      for (final c in jsonDecode(text) as List)
        BankConsent.fromJson(c as Map<String, Object?>),
  ];

  Stream<String?> _watch(String key) => (select(
    deviceMeta,
  )..where((m) => m.key.equals(key))).watchSingleOrNull().map((m) => m?.value);

  /// The application that signs the requests to the aggregator, whatever the
  /// budget.
  Future<BankAppSettings> bankApp() async => _appOf(await _read(_bankApp));

  Stream<BankAppSettings> watchBankApp() => _watch(_bankApp).map(_appOf);

  Future<void> saveBankApp(BankAppSettings app) =>
      _write(_bankApp, jsonEncode(app.toJson()));

  /// Takes over the application that earlier versions kept in each [budget].
  /// The first complete one becomes that of the device. Another one stays
  /// where it is: its private key may be nowhere else.
  Future<void> takeBankApp(BudgetRepository budget) async {
    final former = await budget.formerBankApp();
    if (former == null) return;
    var app = await bankApp();
    final unset = app.id.isEmpty && app.pem.isEmpty;
    if (unset || !app.complete && former.complete) {
      await saveBankApp(app = former);
    }
    if (former.id == app.id && former.pem == app.pem) {
      await budget.dropFormerBankApp();
    }
  }

  /// The consents of the budgets deleted, for another one to take up. Some may
  /// have run out since.
  Stream<List<BankConsent>> watchBankConsents() =>
      _watch(_bankConsents).map(_consentsOf);

  Future<void> keepBankConsents(List<BankConsent> consents) =>
      _changeBankConsents(
        (held) => [
          for (final c in held)
            if (!consents.any((n) => n.sessionId == c.sessionId)) c,
          ...consents,
        ],
      );

  Future<void> forgetBankConsent(String sessionId) => _changeBankConsents(
    (held) => [
      for (final c in held)
        if (c.sessionId != sessionId) c,
    ],
  );

  Future<void> _changeBankConsents(
    List<BankConsent> Function(List<BankConsent> held) change,
  ) => transaction(() async {
    final consents = change(_consentsOf(await _read(_bankConsents)));
    await _write(
      _bankConsents,
      jsonEncode([for (final c in consents) c.toJson()]),
    );
  });

  // The budgets.

  /// The id of the budget the app opens; null before the first one.
  Future<String?> home() => _read(_home);

  Future<List<DeviceBudget>> budgets() => _budgets.get();

  Stream<List<DeviceBudget>> watchBudgets() => _budgets.watch();

  /// In the order they were created.
  Selectable<DeviceBudget> get _budgets =>
      select(deviceBudgets)..orderBy([(b) => OrderingTerm.asc(b.rowId)]);

  Future<void> addBudget(String id, BudgetState state) =>
      into(deviceBudgets)
          .insert(DeviceBudgetsCompanion.insert(id: id, state: state));

  Future<void> updateBudget(String id, DeviceBudgetsCompanion changes) =>
      (update(deviceBudgets)..where((b) => b.id.equals(id))).write(changes);

  Future<void> forgetBudget(String id) =>
      (delete(deviceBudgets)..where((b) => b.id.equals(id))).go();

  /// Makes [id] the budget the app opens.
  Future<void> setHome(String id) => _write(_home, id);

  /// Marks [id] as deleted and makes the budget opened last the one the app
  /// opens. Returns it; null when none is left.
  Future<String?> deleteBudget(String id) => transaction(() async {
    await updateBudget(
      id,
      const DeviceBudgetsCompanion(state: Value(BudgetState.deleted)),
    );
    final next =
        await (select(deviceBudgets)
              ..where((b) => b.state.equalsValue(BudgetState.ready))
              ..orderBy([(b) => OrderingTerm.desc(b.lastOpen)])
              ..limit(1))
            .getSingleOrNull();
    if (next == null) {
      await (delete(deviceMeta)..where((m) => m.key.equals(_home))).go();
    } else {
      await setHome(next.id);
    }
    return next?.id;
  });
}
