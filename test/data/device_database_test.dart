import 'dart:convert';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/app/preferences.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/data/device_database.dart';
import 'package:pecule/data/journal.dart';
import 'package:pecule/import/bank_sync.dart';

import '../bank_fake.dart';

/// The app is killed before the preferences leave the budget.
class _KilledBeforeDrop extends BudgetRepository {
  _KilledBeforeDrop(super.db, super.journal);

  @override
  Future<void> dropFormerPreferences() => throw StateError('killed');
}

/// The app is killed before what it copied is written for good.
class _KilledBeforeCommit extends QueryInterceptor {
  var armed = false;

  @override
  Future<void> commitTransaction(TransactionExecutor inner) =>
      armed ? throw StateError('killed') : inner.send();
}

const _former = {
  'theme': 'dark',
  'lock_salt': 'sel',
  'lock_hash': 'empreinte',
  'backup_key': '{}',
};

void main() {
  late AppDatabase db;
  late Journal journal;
  late BudgetRepository repo;
  late DeviceDatabase device;
  final killer = _KilledBeforeCommit();

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    journal = await Journal.open(db);
    repo = BudgetRepository(db, journal);
    device = DeviceDatabase(NativeDatabase.memory().interceptWith(killer));
    for (final MapEntry(:key, :value) in {
      ..._former,
      'last_backup': '2026-12-19T04:00:00.000',
    }.entries) {
      await db
          .into(db.meta)
          .insert(MetaCompanion.insert(key: 'pref.$key', value: value));
    }
  });
  tearDown(() async {
    killer.armed = false;
    await db.close();
    await device.close();
  });

  test('a preference is set, changed, and put back to its default', () async {
    await device.setPreference('theme', 'dark');
    await device.setPreference('theme', 'light');
    await device.setPreference('lock_after', 'five');
    final prefs = Preferences(await device.preferences());
    expect((prefs.theme, prefs.lockAfter), (ThemeChoice.light, LockAfter.five));
    await device.setPreference('theme', null);
    expect(await device.preferences(), {'lock_after': 'five'});
  });

  test('the preferences leave the budget, its last backup stays', () async {
    await device.takePreferences(repo);
    expect(await device.preferences(), _former);
    expect(await repo.formerPreferences(), isEmpty);
    expect(await repo.watchLastBackup().first, DateTime(2026, 12, 19, 4));
  });

  test('killed before they are safe, all of them are still there', () async {
    killer.armed = true;
    await expectLater(device.takePreferences(repo), throwsStateError);
    killer.armed = false;
    expect(await device.preferences(), isEmpty);
    expect(await repo.formerPreferences(), _former);

    await device.takePreferences(repo);
    expect(await device.preferences(), _former);
  });

  test(
    'killed before they leave the budget, they are not taken twice',
    () async {
      await expectLater(
        device.takePreferences(_KilledBeforeDrop(db, journal)),
        throwsStateError,
      );
      expect(await device.preferences(), _former);

      // The user turned the lock off since.
      await device.setPreference('lock_hash', null);
      await device.takePreferences(repo);
      expect(await device.preferences(), isNot(contains('lock_hash')));
      expect(await repo.formerPreferences(), isEmpty);
    },
  );

  test('what was chosen meanwhile wins', () async {
    await device.setPreference('theme', 'light');
    await device.takePreferences(repo);
    expect(await device.preferences(), {..._former, 'theme': 'light'});
  });

  group('the bank application kept by earlier versions', () {
    Future<void> inBudget(BankAppSettings app) => db
        .into(db.meta)
        .insertOnConflictUpdate(
          MetaCompanion.insert(
            key: 'bank.app',
            value: jsonEncode(app.toJson()),
          ),
        );

    test('leaves the budget for the device', () async {
      await inBudget(testBankApp);
      await device.takeBankApp(repo);
      expect((await device.bankApp()).toJson(), testBankApp.toJson());
      expect(await repo.formerBankApp(), isNull);
    });

    test('never takes the place of the one set, nor is it lost', () async {
      await device.saveBankApp(testBankApp);
      await inBudget(testBankApp.copyWith(id: 'autre'));
      await device.takeBankApp(repo);
      expect((await device.bankApp()).id, testBankApp.id);
      expect((await repo.formerBankApp())?.id, 'autre');
    });

    test('takes the place of one left unfinished', () async {
      await device.saveBankApp(const BankAppSettings(id: 'sans clé'));
      await inBudget(testBankApp);
      await device.takeBankApp(repo);
      expect((await device.bankApp()).id, testBankApp.id);
    });
  });
}
