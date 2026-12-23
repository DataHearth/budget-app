import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:pecule/app/device_sync.dart';
import 'package:pecule/app/preferences.dart';
import 'package:pecule/sync/address.dart';
import 'package:pecule/sync/discovery.dart';
import 'package:pecule/sync/pairing.dart';
import 'package:pecule/sync/problem.dart';
import 'package:pecule/sync/sync_store.dart';

const phone = DeviceInfo(
  id: 'tel',
  name: 'Téléphone de Camille',
  kind: DeviceKind.phone,
);
const tablet = DeviceInfo(
  id: 'tab',
  name: 'Tablette du salon',
  kind: DeviceKind.tablet,
);

/// Device sync without a network: it shows the states the tests give it, and
/// writes down what the screens ask of it.
class FakeSync extends DeviceSync {
  FakeSync(this.first);

  final DeviceSyncState first;
  final asked = <String>[];

  @override
  DeviceSyncState build() => first;

  DeviceSyncState get now => state;

  void show(DeviceSyncState next) => state = next;

  void showHosting(HostedPairing? hosting, {SyncProblem? problem}) => state =
      syncState(devices: state.devices, hosting: hosting, problem: problem);

  void showJoining(PairingState? joining) => state = syncState(
    devices: state.devices,
    nearby: state.nearby,
    joining: joining,
  );

  Future<void> _note(String what) async => asked.add(what);

  @override
  Future<void> catchUp() async {}
  @override
  Future<void> host([Object? owner]) => _note('host');
  @override
  void acceptPairing(PairingCompare of) => asked.add('accept ${of.code}');
  @override
  void refusePairing() => asked.add('refuse');
  @override
  void reopenOffer() => asked.add('reopen');
  @override
  Future<void> stopHosting([Object? owner]) => _note('stopHosting');
  @override
  Future<void> look() => _note('look');
  @override
  Future<void> stopLooking() => _note('stopLooking');
  @override
  Future<void> joinScanned(String text) => _note('scanned $text');
  @override
  Future<void> joinTyped(SyncAddress address, String code) =>
      _note('typed $address $code');
  @override
  Future<void> joinFound(NearbyDevice device) =>
      _note('found ${device.info.id}');
  @override
  void confirmJoin() => asked.add('confirm');
  @override
  Future<void> cancelJoin() async {
    asked.add('cancelJoin');
    showJoining(null);
  }

  @override
  Future<void> rename(String name) => _note('rename $name');
  @override
  Future<void> setVisible(bool visible) =>
      ref.read(preferencesProvider.notifier).set('sync_visible', '$visible');
  @override
  Future<void> setAuto(bool auto) =>
      ref.read(preferencesProvider.notifier).set('sync_auto', '$auto');
  @override
  Future<void> syncNow() => _note('syncNow');
  @override
  Future<void> remove(String id) => _note('remove $id');
  @override
  Future<void> erase() async {
    asked.add('erase');
    showJoining(null);
  }
}

DeviceSyncState syncState({
  List<DeviceStatus> devices = const [],
  List<NearbyDevice> nearby = const [],
  SyncProblem? problem,
  HostedPairing? hosting,
  PairingState? joining,
}) => DeviceSyncState(
  self: const DeviceInfo(
    id: 'ici',
    name: 'Portable du bureau',
    kind: DeviceKind.computer,
  ),
  devices: devices,
  nearby: nearby,
  problem: problem,
  hosting: hosting,
  joining: joining,
);

PairedDevice pairedWith(DeviceInfo info, {DateTime? lastSync}) =>
    PairedDevice(info: info, key: const [], lastSync: lastSync);

DeviceStatus deviceStatus(
  DeviceInfo info, {
  DateTime? lastSync,
  bool near = true,
  bool syncing = false,
  int waiting = 0,
  SyncProblem? problem,
}) => DeviceStatus(
  device: pairedWith(info, lastSync: lastSync),
  inSight: near,
  syncing: syncing,
  waiting: waiting,
  problem: problem,
);

HostedPairing offer(
  PairingState state, {
  int attemptsLeft = 5,
  List<SyncAddress>? addresses = const [SyncAddress('192.168.1.24')],
}) => HostedPairing(
  code: '4827-9153',
  state: state,
  attemptsLeft: attemptsLeft,
  addresses: addresses,
  invite: addresses == null || addresses.isEmpty
      ? null
      : 'pecule://pair?v=1&a=192.168.1.24:47800'
            '&s=AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8&n=Portable',
);

/// The app with [sync] in place of the network.
Override fakeSync(FakeSync Function() sync) =>
    deviceSyncProvider.overrideWith(sync);
