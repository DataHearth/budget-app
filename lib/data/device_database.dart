import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'budget_repository.dart';

part 'device_database.g.dart';

/// What this device remembers whatever the budget, never synced: its
/// preferences by key, under `pref.`.
class DeviceMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [DeviceMeta])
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

  static const _pref = 'pref.';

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
  /// win.
  Future<void> takePreferences(BudgetRepository budget) async {
    final progress = await _read(_taken);
    if (progress == 'done') return;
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
  }
}
