import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show QueryExecutor, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/app/backup.dart';
import 'package:pecule/app/bank_sync.dart';
import 'package:pecule/app/budgets.dart';
import 'package:pecule/app/device_sync.dart';
import 'package:pecule/app/preferences.dart';
import 'package:pecule/app/providers.dart';
import 'package:pecule/budget/settings.dart';
import 'package:pecule/data/budget_files.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/data/device_database.dart';
import 'package:pecule/data/journal.dart';
import 'package:pecule/import/bank_api.dart';
import 'package:pecule/import/bank_sync.dart';
import 'package:pecule/import/statement.dart';

import '../bank_fake.dart';
import 'budget_files.dart';

/// A file that is not a database, or that the disk does not give back.
class _BrokenFiles extends MemoryBudgetFiles {
  final broken = <String>{};

  @override
  QueryExecutor open(String id) => broken.contains(id)
      ? NativeDatabase.memory(setup: (_) => throw StateError('unreadable'))
      : super.open(id);
}

/// The disk refuses to delete, as when the app is killed at that point.
class _KeptFiles extends MemoryBudgetFiles {
  var keeps = true;

  @override
  Future<void> delete(String id) async =>
      keeps ? throw const FileSystemException('busy') : super.delete(id);
}

/// The app is killed as it is about to note which budget it opens.
class _StoppedDevice extends DeviceDatabase {
  _StoppedDevice() : super(NativeDatabase.memory());

  var stops = true;

  @override
  Future<void> setHome(String id) async =>
      stops ? throw StateError('killed') : super.setHome(id);
}

/// Answers once told to.
class _LateBankApi extends FakeBankApi {
  final asked = Completer<void>();
  final answer = Completer<void>();

  @override
  Future<List<StatementLine>> transactions(
    String accountUid, {
    required String from,
  }) async {
    asked.complete();
    await answer.future;
    return const [StatementLine(date: '2026-12-15', amount: -500, label: 'X')];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late DeviceDatabase device;
  late MemoryBudgetFiles files;
  late Budgets budgets;
  var now = DateTime(2026, 12, 20);

  List<Override> overrides() => [
    clockProvider.overrideWithValue(() => now),
    syncSocketsProvider.overrideWithValue(null),
    backupRootProvider.overrideWithValue(() async => null),
  ];

  /// The app starts, whatever became of it before.
  Future<Budgets> launch([List<Override> more = const []]) async {
    budgets = TestBudgets(device, files, () => [...overrides(), ...more]);
    await budgets.load();
    return budgets;
  }

  Future<BudgetRepository> repo() =>
      budgets.open!.container.read(repositoryProvider.future);

  Future<void> setUpAs(String name) async {
    await (await repo()).finishSetup(
      const ['Quotidien'],
      settings: {SettingKey.name: name},
    );
    await budgets.keep();
  }

  Future<List<String?>> ready() async => [
    for (final b in await device.budgets())
      if (b.state == BudgetState.ready) b.name,
  ];

  setUp(() {
    now = DateTime(2026, 12, 20);
    device = DeviceDatabase(NativeDatabase.memory());
    files = MemoryBudgetFiles();
  });
  tearDown(() async {
    budgets.open?.container.dispose();
    await device.close();
  });

  /// Two budgets, « Foyer » being the first and « Asso » the one open.
  Future<String> twoBudgets([List<Override> more = const []]) async {
    await launch(more);
    await setUpAs('Foyer');
    await budgets.create();
    await setUpAs('Asso');
    return budgets.open!.id;
  }

  test('the budget and the preferences of a device are found again', () async {
    final db = AppDatabase(files.open(firstBudget));
    final old = BudgetRepository(db, await Journal.open(db));
    await old.finishSetup(const [], settings: {SettingKey.name: 'Foyer'});
    await db.customStatement(
      "INSERT INTO meta VALUES ('pref.lock_hash', 'empreinte')",
    );

    await launch();
    expect(budgets.open!.id, firstBudget);
    expect(budgets.open!.needsSetup, isFalse);
    expect(await (await repo()).name(), 'Foyer');
    expect(budgets.open!.container.read(prefsProvider).lockHash, 'empreinte');
    expect(await ready(), hasLength(1));
  });

  test('a new device waits for its setup', () async {
    await launch();
    expect(budgets.open!.id, firstBudget);
    expect(budgets.open!.needsSetup, isTrue);
    expect(budgets.canLeave, isFalse);
    await setUpAs('Foyer');
    expect((await launch()).open!.needsSetup, isFalse);
  });

  test('a new budget given up leaves nothing behind', () async {
    await launch();
    await setUpAs('Foyer');
    await budgets.create();
    expect(budgets.open!.needsSetup, isTrue);
    expect(budgets.canLeave, isTrue);
    await (await repo()).createAccount('Compte', kind: 'cash');
    await budgets.leave();
    expect(await (await repo()).name(), 'Foyer');
    expect(files.held.keys, [firstBudget]);
    expect(await device.budgets(), hasLength(1));
  });

  test('asked for twice in a row, a new budget is created once', () async {
    await launch();
    await setUpAs('Foyer');
    await Future.wait([budgets.create(), budgets.create()]);
    expect(files.held, hasLength(2));
    await Future.wait([budgets.leave(), budgets.leave()]);
    expect(files.held.keys, [firstBudget]);
  });

  test('a new budget the app is killed in goes at the next launch', () async {
    await launch();
    await setUpAs('Foyer');
    await budgets.create();
    expect(files.held, hasLength(2));

    await launch();
    expect(budgets.open!.id, firstBudget);
    expect(files.held.keys, [firstBudget]);
    expect(await device.budgets(), hasLength(1));
  });

  test('one killed on the last step of its setup is kept', () async {
    await launch();
    await setUpAs('Foyer');
    await budgets.create();
    await (await repo()).finishSetup(const []);

    await launch();
    expect(budgets.open!.id, firstBudget);
    expect(await ready(), hasLength(2));
  });

  test('each budget keeps its data, and the app opens the last one', () async {
    final asso = await twoBudgets();
    await (await repo()).createAccount('Caisse', kind: 'cash');
    now = DateTime(2026, 12, 21);
    await budgets.switchTo(firstBudget);
    expect((await (await repo()).load()).accounts, isEmpty);
    await (await repo()).createAccount('Courant', kind: 'cash');

    final closed = (await device.budgets()).singleWhere((b) => b.id == asso);
    expect((closed.name, closed.lastOpen), ('Asso', now));

    await launch();
    expect(budgets.open!.id, firstBudget);
    await budgets.switchTo(asso);
    final accounts = (await (await repo()).load()).accounts;
    expect(accounts.map((a) => a.name), ['Caisse']);
  });

  test('what a bank answers after a switch goes nowhere', () async {
    final api = _LateBankApi();
    final asso = await twoBudgets([
      bankApiProvider.overrideWithValue((_) => api),
    ]);
    final before = await repo();
    await device.saveBankApp(testBankApp);
    final account = await before.createAccount('Caisse', kind: 'cash');
    await before.connectBank(
      bank: api.bankList.first,
      session: await api.openSession(api.goodCode),
      today: now,
      plans: [
        BankLinkPlan(
          account: testAccounts.first,
          target: IntoAccount(account),
          since: '2026-12-01',
        ),
      ],
    );
    final sync = budgets.open!.container.read(bankSyncProvider).ifDue();
    unawaited(expectLater(sync, throwsA(anything)));
    await api.asked.future;
    await budgets.switchTo(firstBudget);
    api.answer.complete();
    await pumpEventQueue();
    expect((await (await repo()).load()).transactions, isEmpty);
    await budgets.switchTo(asso);
    expect((await (await repo()).load()).transactions, isEmpty);
  });

  Future<void> connectBank() async => (await repo()).connectBank(
    bank: FakeBankApi().bankList.first,
    session: BankSession(
      id: 'session-0',
      validUntil: DateTime.utc(2027, 6, 18),
      accounts: testAccounts,
    ),
    plans: const [],
    today: now,
  );

  Future<List<String>> consents() async => [
    for (final c in await device.watchBankConsents().first) c.sessionId,
  ];

  test('what reaches the banks outlasts the only budget', () async {
    await launch();
    await setUpAs('Foyer');
    await device.saveBankApp(testBankApp);
    await connectBank();
    expect(await consents(), isEmpty);
    await budgets.delete();
    expect(budgets.open!.needsSetup, isTrue);
    expect((await device.bankApp()).complete, isTrue);
    expect(await consents(), ['session-0']);
  });

  test('the bank application of an earlier version is the device\'s', () async {
    await launch();
    await setUpAs('Foyer');
    await budgets.open!.db
        .into(budgets.open!.db.meta)
        .insert(
          MetaCompanion.insert(
            key: 'bank.app',
            value: jsonEncode(testBankApp.toJson()),
          ),
        );
    await launch();
    expect((await device.bankApp()).id, testBankApp.id);
    expect(await (await repo()).formerBankApp(), isNull);
  });

  test('a budget deleted while closed leaves its consents too', () async {
    await launch();
    await setUpAs('Foyer');
    await connectBank();
    await budgets.create();
    await setUpAs('Asso');
    await budgets.deleteClosed(firstBudget);
    expect(await consents(), ['session-0']);
  });

  test('a bank disconnected leaves no consent', () async {
    await launch();
    await setUpAs('Foyer');
    await connectBank();
    final own = await repo();
    await own.disconnectBank((await own.load()).bankConnections.single);
    await budgets.delete();
    expect(await consents(), isEmpty);
  });

  test('deleting a budget opens the one that was open last', () async {
    final asso = await twoBudgets();
    await budgets.create();
    await setUpAs('Vacances');
    now = DateTime(2026, 12, 22);
    await budgets.switchTo(asso);
    now = DateTime(2026, 12, 23);
    await budgets.switchTo(firstBudget);

    await budgets.delete();
    expect(await (await repo()).name(), 'Asso');
    expect(files.held, isNot(contains(firstBudget)));
    expect(await ready(), ['Asso', 'Vacances']);
    expect((await launch()).open!.id, asso);
  });

  test('a budget is renamed whether it is open or not', () async {
    final asso = await twoBudgets();
    expect(await budgets.rename(asso, ' Club '), isTrue);
    expect(await (await repo()).name(), 'Club');
    expect(await budgets.rename(firstBudget, 'Maison'), isTrue);
    expect(budgets.open!.id, asso);
    expect(await ready(), contains('Maison'));

    await budgets.switchTo(firstBudget);
    expect(await (await repo()).name(), 'Maison');
    expect(await ready(), ['Maison', 'Club']);
    expect(await budgets.rename(firstBudget, ' '), isTrue);
    expect(await (await repo()).name(), isNull);
  });

  test('a budget that cannot be read keeps its name, and can go', () async {
    final asso = await twoBudgets();
    files.held.remove(firstBudget);
    expect(await budgets.rename(firstBudget, 'Maison'), isFalse);
    expect(await ready(), contains('Foyer'));
    expect(files.held.keys, [asso]);

    await budgets.deleteClosed(firstBudget);
    expect((await device.budgets()).single.id, asso);
  });

  test('deleting a closed budget leaves the one open where it is', () async {
    final asso = await twoBudgets();
    final open = budgets.open;
    await budgets.deleteClosed(firstBudget);
    expect(budgets.open, same(open));
    expect(files.held.keys, [asso]);
    expect((await launch()).open!.id, asso);

    // Opened since it was confirmed.
    await budgets.deleteClosed(asso);
    expect(files.held.keys, [asso]);
    expect((await device.budgets()).single.state, BudgetState.ready);
  });

  test('deleting the only budget leads to a new setup', () async {
    await launch();
    await setUpAs('Foyer');
    await budgets.delete();
    expect(budgets.open!.needsSetup, isTrue);
    expect(budgets.canLeave, isFalse);
    // Where its backups are.
    expect(budgets.open!.id, firstBudget);
  });

  test('a deletion cut short ends at the next launch', () async {
    final kept = _KeptFiles();
    files = kept;
    final asso = await twoBudgets();
    await budgets.switchTo(firstBudget);
    await budgets.delete();
    expect(budgets.open!.id, asso);
    expect(files.held, contains(firstBudget));
    expect(await ready(), ['Asso']);

    // The only one left, whose file stays too, is not found again either.
    await budgets.delete();
    expect(budgets.open!.needsSetup, isTrue);
    expect(budgets.open!.id, isNot(anyOf(firstBudget, asso)));

    kept.keeps = false;
    await launch();
    expect(files.held.keys, [budgets.open!.id]);
  });

  test('a budget that cannot be read leaves the others within reach', () async {
    final broken = _BrokenFiles();
    files = broken;
    final asso = await twoBudgets();
    broken.broken.add(asso);
    await launch();
    expect(budgets.open!.id, asso);
    expect(budgets.open!.problem, isNotNull);
    await budgets.switchTo(firstBudget);
    expect(await (await repo()).name(), 'Foyer');
    // Its name is known from the last time it closed.
    expect(await ready(), hasLength(2));
  });

  test('a code read later than at launch locks the app', () async {
    final broken = _BrokenFiles();
    files = broken;
    final db = AppDatabase(files.open(firstBudget));
    await Journal.open(db);
    await db.customStatement(
      "INSERT INTO meta VALUES ('pref.lock_hash', 'empreinte')",
    );
    broken.broken.add(firstBudget);
    await launch();
    await budgets.create();
    await setUpAs('Asso');
    AppLock lock() => budgets.open!.container.read(appLockProvider);
    lock().locked = false;
    broken.broken.clear();
    await budgets.switchTo(firstBudget);
    expect(lock().locked, isTrue);
  });

  test('a budget whose file is gone is not replaced by an empty one', () async {
    final asso = await twoBudgets();
    files.held.remove(asso);
    await launch();
    expect(budgets.open!.problem, isNotNull);
    expect(files.held.keys, [firstBudget]);
  });

  test('the lock and hidden amounts outlast a switch', () async {
    await twoBudgets();
    ProviderContainer container() => budgets.open!.container;
    container().read(appLockProvider).locked = false;
    container().read(hideAmountsProvider.notifier).toggle();
    await container().read(preferencesProvider.notifier).set('theme', 'dark');
    await budgets.switchTo(firstBudget);
    expect(container().read(appLockProvider).locked, isFalse);
    expect(container().read(hideAmountsProvider), isTrue);
    expect(container().read(prefsProvider).theme, ThemeChoice.dark);
  });

  test('a budget damaged past its opening does not hold the others', () async {
    final asso = await twoBudgets();
    files.held[firstBudget]!.execute('DROP TABLE accounts');
    await budgets.switchTo(firstBudget);
    expect(budgets.open!.problem, isNull);
    final failed = Completer<void>();
    budgets.open!.container.listen(budgetDataProvider, (_, data) {
      if (data.hasError && !failed.isCompleted) failed.complete();
    });
    const soon = Duration(seconds: 2);
    await failed.future.timeout(soon);
    await budgets.switchTo(asso).timeout(soon);
    expect(await (await repo()).name(), 'Asso');
    expect((await launch()).open!.id, asso);
  });

  test('stopped while it notes the first budget, it opens that one', () async {
    final db = AppDatabase(files.open(firstBudget));
    final old = BudgetRepository(db, await Journal.open(db));
    await old.finishSetup(const [], settings: {SettingKey.name: 'Foyer'});

    final stopped = _StoppedDevice();
    device = stopped;
    await expectLater(launch(), throwsStateError);
    stopped.stops = false;
    await launch();
    expect(budgets.open!.id, firstBudget);
    expect(budgets.open!.needsSetup, isFalse);
    expect(await device.budgets(), hasLength(1));
  });

  test('a new budget left on its last step is known by its name', () async {
    await launch();
    await setUpAs('Foyer');
    await budgets.create();
    await (await repo()).finishSetup(
      const [],
      settings: {SettingKey.name: 'Asso'},
    );
    await budgets.open!.db.customStatement(
      "INSERT INTO meta VALUES ('sync.peer.portable', '{}')",
    );

    await launch();
    expect(budgets.open!.id, firstBudget);
    final asso = (await device.budgets()).last;
    expect(asso.state, BudgetState.ready);
    expect(asso.name, 'Asso');
    expect(asso.peers, ['portable']);
  });

  test('a deletion confirmed during a switch deletes nothing else', () async {
    final asso = await twoBudgets();
    final switched = budgets.switchTo(firstBudget);
    await Future.wait([switched, budgets.delete()]);
    expect(files.held.keys, [firstBudget, asso]);
    expect(await ready(), ['Foyer', 'Asso']);
  });

  group('on a disk', () {
    late Directory dir;
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('pecule-test-budgets');
      messenger.setMockMethodCallHandler(channel, (_) async => dir.path);
    });
    tearDown(() async {
      messenger.setMockMethodCallHandler(channel, null);
      await dir.delete(recursive: true);
    });

    Future<List<String>> names() async =>
        [await for (final f in dir.list()) f.uri.pathSegments.last]..sort();

    test('a budget is a file, deleted with those next to it', () async {
      const disk = BudgetFiles();
      expect(await disk.exists('pecule-1'), isFalse);
      final db = AppDatabase(disk.open('pecule-1'));
      await Journal.open(db);
      expect(await disk.exists('pecule-1'), isTrue);
      await db.closeWhenIdle();
      for (final suffix in ['-wal', '-shm', '-journal']) {
        await File('${dir.path}/pecule-1.sqlite$suffix').create();
      }
      await File('${dir.path}/pecule-10.sqlite').create();
      await disk.delete('pecule-1');
      expect(await names(), ['pecule-10.sqlite']);
    });

    test('a run of writes ends in the budget it began in', () async {
      budgets = TestBudgets(device, const BudgetFiles(), overrides);
      await budgets.load();
      await setUpAs('Foyer');
      await budgets.create();
      await setUpAs('Asso');
      final asso = budgets.open!.id;
      final before = await repo();
      final writes = () async {
        for (var i = 0; i < 20; i++) {
          await before.createAccount('Compte $i', kind: 'cash');
        }
      }();
      await budgets.switchTo(firstBudget);
      await writes;
      expect((await (await repo()).load()).accounts, isEmpty);
      await budgets.switchTo(asso);
      expect((await (await repo()).load()).accounts, hasLength(20));
    });

    test('a file that is no database is left as it is', () async {
      await File('${dir.path}/pecule.sqlite').writeAsString('illisible' * 200);
      budgets = Budgets(device, const BudgetFiles());
      await budgets.load();
      expect(budgets.open!.problem, isNotNull);
      expect(
        await File('${dir.path}/pecule.sqlite').readAsString(),
        'illisible' * 200,
      );
    });

    test('budgets outlive the file of the device', () async {
      device = DeviceDatabase.defaults();
      budgets = Budgets(device, const BudgetFiles());
      await budgets.load();
      await setUpAs('Foyer');
      await budgets.create();
      await setUpAs('Asso');
      final asso = budgets.open!.id;
      await budgets.switchTo(firstBudget);
      budgets.open!.container.dispose();
      await budgets.open!.db.closeWhenIdle();
      await device.close();
      await File('${dir.path}/pecule-notes.sqlite').create();
      final file = File('${dir.path}/device.sqlite');
      await file.writeAsString('illisible' * 200);

      device = DeviceDatabase.defaults();
      final unread = Budgets(device, const BudgetFiles());
      await expectLater(unread.load(), throwsA(anything));
      await device.close();
      await DeviceDatabase.setAside();
      expect(
        await File('${file.path}.unreadable').readAsString(),
        'illisible' * 200,
      );

      device = DeviceDatabase.defaults();
      budgets = Budgets(device, const BudgetFiles());
      await budgets.load();
      expect(budgets.open!.id, firstBudget);
      expect(budgets.open!.needsSetup, isFalse);
      expect(
        {for (final b in await device.budgets()) b.id: b.state},
        {firstBudget: BudgetState.ready, asso: BudgetState.ready},
      );
      expect((await device.budgets()).last.name, 'Asso');
    });

    test('the copies of a deleted budget are still there', () async {
      budgets = Budgets(device, const BudgetFiles());
      await budgets.load();
      await setUpAs('Foyer');
      Backups backups() => budgets.open!.container.read(backupsProvider);
      final first = await backups().now();
      expect(await backups().others(), isEmpty);
      await budgets.create();
      await setUpAs('Asso');
      final second = await backups().now();
      Future<Map<String?, List<String>>> others() async => {
        for (final o in await backups().others())
          o.budget: [for (final f in o.files) f.path],
      };
      expect(await others(), {
        'Foyer': [first!.path],
      });
      await budgets.delete();
      expect(await others(), {
        null: [second!.path],
      });
    });

    test('each budget has its own folder for backups', () async {
      budgets = Budgets(device, const BudgetFiles());
      await budgets.load();
      Future<Directory?> folder() =>
          budgets.open!.container.read(backupsProvider).directory();
      expect((await folder())!.path, '${dir.path}/backups');
      await setUpAs('Foyer');
      await budgets.create();
      expect((await folder())!.path, '${dir.path}/backups/${budgets.open!.id}');
    });
  });
}
