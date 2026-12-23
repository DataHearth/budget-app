import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/app/device_name.dart';
import 'package:pecule/app/device_sync.dart';
import 'package:pecule/app/providers.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/data/device_database.dart';
import 'package:pecule/sync/address.dart';
import 'package:pecule/sync/discovery.dart';
import 'package:pecule/sync/pairing.dart';
import 'package:pecule/sync/sync_store.dart';

import '../sync/support.dart' show quick;

/// The network the devices of a test share: those that show themselves are
/// seen by all those that look.
class LocalNetwork {
  final _present = <FakeDiscovery>{};

  void _tell() {
    for (final looking in _present) {
      looking._show([
        for (final other in _present)
          if (other != looking && other.shown != null) other.shown!,
      ]);
    }
  }
}

class FakeDiscovery implements Discovery {
  FakeDiscovery(this.network);

  final LocalNetwork network;
  final _changes = StreamController<List<NearbyDevice>>.broadcast();

  /// What the others see; null while hidden.
  NearbyDevice? shown;
  var starts = 0;

  bool get isLooking => network._present.contains(this);

  void _show(List<NearbyDevice> devices) => _changes.add(devices);

  @override
  Stream<List<NearbyDevice>> get nearby => _changes.stream;

  @override
  Future<void> start(
    DeviceInfo self, {
    required int port,
    required bool visible,
    bool pairing = false,
  }) async {
    starts++;
    shown = visible
        ? NearbyDevice(
            info: self,
            host: '127.0.0.1',
            port: port,
            pairing: pairing,
          )
        : null;
    network._present.add(this);
    network._tell();
  }

  @override
  Future<void> stop() async {
    if (!network._present.remove(this)) return;
    shown = null;
    _show(const []);
    network._tell();
  }
}

/// Quick to react, but leaves the rest to the tests: nothing comes from the
/// passing of time.
const testPace = SyncPace(
  write: Duration(milliseconds: 60),
  sight: Duration(milliseconds: 30),
  tick: Duration(minutes: 10),
  launch: Duration(seconds: 2),
);

/// The whole app of one device, its screens left out.
class TestApp {
  TestApp._(
    this.db,
    this.device,
    this.network,
    this.discovery,
    this.container,
  ) {
    container.listen(deviceSyncProvider.select((s) => s.running), (_, now) {
      if (now) exchanges++;
    });
  }

  /// Behind a [firewall], it can call the others but they cannot call it: it
  /// listens elsewhere than where they know it from.
  static Future<TestApp> open(
    LocalNetwork network,
    String name, {
    SyncPace pace = testPace,
    TestApp? again,
    bool firewall = false,
  }) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final db = again?.db ?? AppDatabase(NativeDatabase.memory());
    final device = again?.device ?? DeviceDatabase(NativeDatabase.memory());
    final discovery = FakeDiscovery(network);
    final app = TestApp._(
      db,
      device,
      network,
      discovery,
      ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          deviceDatabaseProvider.overrideWithValue(device),
          discoveryProvider.overrideWithValue(discovery),
          syncPaceProvider.overrideWithValue(pace),
          systemDeviceProvider.overrideWithValue(
            () async => (name: name, kind: DeviceKind.phone),
          ),
          syncSocketsProvider.overrideWithValue(
            SyncSockets(
              preferredPort: 0,
              bindTo: InternetAddress(firewall ? '127.0.0.2' : '127.0.0.1'),
              addresses: (port) async => [SyncAddress('127.0.0.1', port)],
              timeouts: quick,
            ),
          ),
        ],
      ),
    );
    addTearDown(app.close);
    await app.until((s) => s.self != null);
    return app;
  }

  final AppDatabase db;
  final DeviceDatabase device;
  final LocalNetwork network;
  final FakeDiscovery discovery;
  final ProviderContainer container;
  var _closed = false;

  /// How many times this device went from idle to syncing.
  var exchanges = 0;

  DeviceSync get sync => container.read(deviceSyncProvider.notifier);
  DeviceSyncState get state => container.read(deviceSyncProvider);
  Future<BudgetRepository> get repo =>
      container.read(repositoryProvider.future);

  /// Closes the app; its databases with it unless [keep], to open it again.
  Future<void> close({bool keep = false}) async {
    if (_closed) return;
    _closed = true;
    await sync.pause();
    container.dispose();
    if (keep) return;
    await db.close();
    await device.close();
  }

  /// The first state that passes [test].
  Future<DeviceSyncState> until(bool Function(DeviceSyncState) test) async {
    final done = Completer<DeviceSyncState>();
    final subscription = container.listen(deviceSyncProvider, (_, state) {
      if (!done.isCompleted && test(state)) done.complete(state);
    }, fireImmediately: true);
    try {
      return await done.future.timeout(const Duration(seconds: 8));
    } finally {
      subscription.close();
    }
  }

  Future<void> spend(String payee) async {
    final account = (await db.select(db.accounts).get()).first;
    await (await repo).saveTransaction(
      TransactionInput(
        accountId: account.id,
        date: '2026-12-10',
        amount: -1000,
        payee: payee,
      ),
    );
  }

  Future<List<TransactionRow>> transactions() =>
      (db.select(db.transactions)..where((t) => t.deleted.equals(false))).get();

  Future<void> edit(String payee, {required int amount}) async {
    final row = (await transactions()).singleWhere((t) => t.payee == payee);
    await (await repo).saveTransaction(
      TransactionInput(
        accountId: row.accountId!,
        date: row.date!,
        amount: amount,
        payee: payee,
      ),
      existing: row,
    );
  }

  /// Every synced table, whatever the order its rows came in.
  Future<Object?> tables() async => {
    for (final MapEntry(:key, :value)
        in ((await (await repo).snapshot())['tables']! as Map).entries)
      key: {for (final row in value as List) (row as Map)['id']: row},
  };

  /// Waits until this device holds an operation of [payee].
  Future<void> receives(String payee) => db
      .select(db.transactions)
      .watch()
      .firstWhere((rows) => rows.any((t) => t.payee == payee))
      .timeout(const Duration(seconds: 8));
}

/// Has [joiner] join the budget of [host] through its QR code, and waits for
/// the first exchange to end on both.
Future<void> pairDevices(TestApp host, TestApp joiner) async {
  await host.sync.host();
  final offer = await host.until((s) => s.hosting?.invite != null);
  await joiner.sync.look();
  await joiner.sync.joinScanned(offer.hosting!.invite!);
  final asked = await host.until((s) => s.hosting?.state is PairingCompare);
  final shown = await joiner.until((s) => s.joining is PairingCompare);
  expect(
    (asked.hosting!.state as PairingCompare).code,
    (shown.joining! as PairingCompare).code,
  );
  host.sync.acceptPairing(asked.hosting!.state as PairingCompare);
  await host.until((s) => s.hosting?.state is PairingDone);
  await joiner.until((s) => s.joining is PairingDone);
  await host.sync.stopHosting();
  await joiner.sync.stopLooking();
  await settled([host, joiner]);
}

/// Waits until no device has anything left to send nor an exchange under way.
Future<void> settled(List<TestApp> apps) async {
  for (final app in apps) {
    await app.until(
      (s) => s.devices.every((d) => d.waiting == 0 && !d.syncing),
    );
  }
}

Future<void> expectSameBudget(List<TestApp> apps) async {
  final expected = await apps.first.tables();
  for (final app in apps.skip(1)) {
    expect(await app.tables(), expected);
  }
}
