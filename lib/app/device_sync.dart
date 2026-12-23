import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/budget_sync_store.dart';
import '../data/journal.dart';
import '../sync/address.dart';
import '../sync/discovery.dart';
import '../sync/endpoint.dart';
import '../sync/exchange.dart';
import '../sync/invite.dart';
import '../sync/listener.dart';
import '../sync/pairing.dart';
import '../sync/platform_discovery.dart';
import '../sync/problem.dart';
import '../sync/sync_store.dart';
import 'budgets.dart';
import 'device_name.dart';
import 'preferences.dart';
import 'providers.dart';

/// How device sync opens its sockets.
class SyncSockets {
  const SyncSockets({
    this.preferredPort = SyncAddress.defaultPort,
    this.bindTo,
    this.addresses = localAddresses,
    this.timeouts = const SyncTimeouts(),
  });

  final int preferredPort;

  /// Every interface when null.
  final InternetAddress? bindTo;

  /// Where the others can reach this device, given its port.
  final Future<List<SyncAddress>> Function(int port) addresses;
  final SyncTimeouts timeouts;
}

/// Null keeps this device off the network, discovery included. Overridden in
/// tests: widget tests run on a fake clock, which sockets do not follow.
final syncSocketsProvider = Provider<SyncSockets?>(
  (ref) => const SyncSockets(),
);

/// Overridden in tests.
final discoveryProvider = Provider<Discovery>((ref) => platformDiscovery());

/// When the app syncs by itself.
class SyncPace {
  const SyncPace({
    this.write = const Duration(seconds: 3),
    this.sight = const Duration(seconds: 1),
    this.tick = const Duration(minutes: 1),
    this.stale = const Duration(minutes: 3),
    this.fresh = const Duration(minutes: 1),
    this.launch = const Duration(seconds: 4),
  });

  /// From the last of a run of writes to the sync that sends them.
  final Duration write;

  /// From a device coming in sight to the sync with it.
  final Duration sight;

  /// Between two looks at which devices are due a sync.
  final Duration tick;

  /// After how long a device is called even with nothing to send it: it may
  /// be unable to call this one.
  final Duration stale;

  /// How recent an exchange makes another one pointless when a device comes
  /// in sight, or the app back to the front without having closed.
  final Duration fresh;

  /// The longest [DeviceSync.catchUp] waits.
  final Duration launch;
}

/// Overridden in tests.
final syncPaceProvider = Provider<SyncPace>((ref) => const SyncPace());

/// A single one for the app: it remembers which devices were unpaired since
/// it started.
final syncStoreProvider = FutureProvider<BudgetSyncStore>((ref) async {
  final db = ref.watch(databaseProvider);
  final repo = await ref.watch(repositoryProvider.future);
  final (:name, :kind) = await ref.read(systemDeviceProvider)();
  return BudgetSyncStore(
    db,
    await Journal.open(db),
    repo,
    ref.watch(deviceDatabaseProvider),
    budget: ref.watch(openBudgetProvider).id,
    name: name,
    kind: kind,
  );
});

/// A paired device, and where it stands with this one.
class DeviceStatus {
  const DeviceStatus({
    required this.device,
    required this.inSight,
    required this.syncing,
    required this.waiting,
    this.problem,
  });

  final PairedDevice device;

  /// Discovery sees it, or it was in touch not long ago.
  final bool inSight;

  /// An exchange with it is under way, or the user asked for one. Looking on
  /// its own for a device that is not there does not count.
  final bool syncing;

  /// How many changes, as the user counts them, it does not have as far as
  /// the last exchange tells.
  final int waiting;

  /// Why the last exchange failed; null once one went through. A device that
  /// is just not there is no problem.
  final SyncProblem? problem;

  /// It is there, with another budget open. Not a failure: the two sync again
  /// once it opens this one.
  bool get elsewhere => problem == SyncProblem.otherBudget;

  /// One that just left stays in sight for a while without answering.
  bool get inReach =>
      inSight && !elsewhere && problem != SyncProblem.unreachable;

  DeviceInfo get info => device.info;
  DateTime? get lastSync => device.lastSync;
}

/// The pairing this device offers.
class HostedPairing {
  const HostedPairing({
    required this.code,
    required this.state,
    required this.attemptsLeft,
    this.addresses,
    this.invite,
  });

  /// `4827-9153`.
  final String code;
  final PairingState state;
  final int attemptsLeft;

  /// Where to join it. Null until known, empty without a network.
  final List<SyncAddress>? addresses;

  /// The content of the QR code. Null while there is no address to give.
  final String? invite;
}

/// Where this device stands with the ones it is paired with, taken together.
enum SyncStanding {
  /// It is paired with none.
  alone,
  running,

  /// Something other than distance stopped the last exchange with one.
  failing,

  /// None is within reach.
  away,

  /// None is within reach, and one has another budget open.
  elsewhere,

  /// One within reach lacks changes of this one.
  behind,
  upToDate,
}

class DeviceSyncState {
  const DeviceSyncState({
    this.self,
    this.devices = const [],
    this.nearby = const [],
    this.problem,
    this.hosting,
    this.joining,
  });

  /// Null until read.
  final DeviceInfo? self;

  /// The paired devices.
  final List<DeviceStatus> devices;

  /// Everything discovery sees, paired or not. Empty while it is off.
  final List<NearbyDevice> nearby;

  /// Why the last exchange failed, whatever the device; null once one went
  /// through. [SyncProblem.unreachable] after a manual sync that reached
  /// nobody, [SyncProblem.cannotListen] when the others cannot call.
  final SyncProblem? problem;

  /// Set from [DeviceSync.host] to [DeviceSync.stopHosting].
  final HostedPairing? hosting;

  /// Set from the start of a join to [DeviceSync.cancelJoin] or
  /// [DeviceSync.stopLooking].
  final PairingState? joining;

  bool get running => devices.any((d) => d.syncing);

  SyncStanding get standing {
    if (devices.isEmpty) return SyncStanding.alone;
    if (running) return SyncStanding.running;
    if (devices.any(
      (d) =>
          d.problem != null &&
          d.problem != SyncProblem.unreachable &&
          !d.elsewhere,
    )) {
      return SyncStanding.failing;
    }
    final near = devices.where((d) => d.inReach);
    if (near.isEmpty) {
      return devices.any((d) => d.elsewhere)
          ? SyncStanding.elsewhere
          : SyncStanding.away;
    }
    return near.any((d) => d.waiting > 0)
        ? SyncStanding.behind
        : SyncStanding.upToDate;
  }

  /// The devices this one could join: they show their code.
  List<NearbyDevice> get joinable => [
    for (final device in nearby)
      if (device.pairing) device,
  ];

  /// The latest exchange that went through, whatever the device.
  DateTime? get lastSync {
    DateTime? last;
    for (final DeviceStatus(:lastSync) in devices) {
      if (last == null || (lastSync?.isAfter(last) ?? false)) last = lastSync;
    }
    return last;
  }
}

/// Exchanges the budget with the paired devices while the app is in the
/// foreground, and pairs new ones. Nothing touches the network until there is
/// a device to sync with, or the user pairs one: on some systems that asks
/// for a permission.
class DeviceSync extends Notifier<DeviceSyncState> with WidgetsBindingObserver {
  final _ready = Completer<void>();
  late BudgetSyncStore _store;
  late SyncPace _pace;
  SyncSockets? _sockets;
  SyncEndpoint? _endpoint;
  SyncListener? _listener;
  Discovery? _discovery;

  var _foreground = true;

  /// Whether this device was closed to the others since the last [catchUp]:
  /// they may have written anything meanwhile.
  var _away = true;
  var _halted = false;
  var _looking = false;

  DeviceInfo? _self;
  var _devices = const <PairedDevice>[];
  var _waiting = const <String, int>{};
  var _nearby = const <NearbyDevice>[];
  final _problems = <String, SyncProblem>{};
  SyncProblem? _problem;

  /// When each of the devices that answered, or called, the last time did.
  final _reached = <String, DateTime>{};

  /// The devices that did not answer. Writes no longer call them, until they
  /// come in sight or the next tick.
  final _absent = <String>{};

  final _calls = <String, _Call>{};
  final _served = <String, _Served>{};

  PairingOffer? _offer;
  Object? _offerOwner;
  var _offers = 0;
  List<SyncAddress>? _addresses;
  String? _invite;
  PairingJoin? _join;
  PairingState? _joining;

  /// Grows with every join started or given up: one still on its way to
  /// start when that happens never does.
  var _joins = 0;

  /// The devices just paired, whose first exchange is under way.
  final _first = <String>{};

  Timer? _writeTimer;
  Timer? _tickTimer;
  final _sightTimers = <String, Timer>{};
  final _signals = <String, Completer<void>>{};
  final _subscriptions = <StreamSubscription<void>>[];
  Future<void> _turn = Future.value();
  var _refreshing = false;
  var _refreshAgain = false;

  @override
  DeviceSyncState build() {
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(_dispose);
    _open().then(_ready.complete, onError: _ready.completeError);
    unawaited(_settle());
    return const DeviceSyncState();
  }

  Future<void> _open() async {
    _pace = ref.read(syncPaceProvider);
    _sockets = ref.read(syncSocketsProvider);
    final db = ref.read(databaseProvider);
    await ref.read(preferencesProvider.future);
    _store = await ref.read(syncStoreProvider.future);
    if (!ref.mounted) return;
    if (_sockets case final sockets?) {
      final endpoint = _endpoint = SyncEndpoint(
        store: _store,
        now: ref.read(clockProvider),
        timeouts: sockets.timeouts,
      );
      final listener = _listener = SyncListener(
        endpoint,
        preferredPort: sockets.preferredPort,
        bindTo: sockets.bindTo,
      );
      _subscriptions.add(listener.incoming.listen(_onIncoming));
    }
    _devices = await _store.devices();
    if (!ref.mounted) return;
    _subscriptions
      ..add(_store.watchDevices().listen((_) => _reload()))
      ..add(
        db
            .tableUpdates(TableUpdateQuery.onTable(db.ops))
            .listen((_) => _onWrite()),
      );
  }

  void _dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopTimers();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    // A call that stops takes itself out, sometimes at once.
    for (final call in _calls.values.toList()) {
      call.stop();
    }
    unawaited(_offer?.close());
    unawaited(_join?.cancel());
    unawaited(_discovery?.stop());
    unawaited(_listener?.stop());
  }

  DateTime get _now => ref.read(clockProvider)();

  bool get _auto => ref.read(prefsProvider).syncAuto;

  bool get _online => ref.mounted && _foreground && _sockets != null;

  bool _within(DateTime? at, Duration age) {
    if (at == null) return false;
    final elapsed = _now.difference(at);
    // A date to come says the clock was changed: no reason to trust it.
    return !elapsed.isNegative && elapsed < age;
  }

  // The life cycle.

  // Only phones go through paused: a minimised window keeps syncing.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(resume());
    if (state == AppLifecycleState.paused) unawaited(pause());
  }

  /// The app comes back to the front.
  Future<void> resume() {
    _foreground = true;
    return _settle();
  }

  /// The app leaves the front: this device closes to the others. What it was
  /// about to send still goes, for as long as the system lets the app run.
  Future<void> pause() async {
    final pending = _writeTimer?.isActive ?? false;
    _foreground = false;
    _away = true;
    _stopTimers();
    if (pending) unawaited(_callDue(skipAbsent: true));
    await _settle();
  }

  void _stopTimers() {
    _writeTimer?.cancel();
    _tickTimer?.cancel();
    _tickTimer = null;
    for (final timer in _sightTimers.values) {
      timer.cancel();
    }
    _sightTimers.clear();
  }

  /// Opens or closes the listener and discovery, as what this device is up to
  /// asks for.
  Future<void> _settle() => _turn = _turn.then((_) async {
    try {
      await _ready.future;
      if (!ref.mounted) return;
      _self = await _store.self();
      if (ref.mounted) await _applyNetwork();
    } catch (error) {
      debugPrint('Device sync: $error');
    }
    _publish();
  });

  Future<void> _applyNetwork() async {
    final listener = _listener;
    if (listener == null) {
      if (_offer != null) _addresses = const [];
      return;
    }
    final paired = _devices.isNotEmpty;
    final wanted =
        _foreground &&
        !_halted &&
        (paired || _offer != null || _looking || _join != null);
    if (!wanted) {
      _stopTimers();
      await _discovery?.stop();
      await listener.stop();
      return;
    }
    try {
      await listener.start();
      if (_problem == SyncProblem.cannotListen) _problem = null;
    } on SyncException catch (error) {
      _problem = error.problem;
    }
    if (!ref.mounted) return listener.stop();
    final port = listener.port;
    final offer = _offer;
    if (offer != null) await _findAddresses(offer, port);
    if (!ref.mounted) return;

    final discovery = ref.read(discoveryProvider);
    if (_discovery == null) {
      _discovery = discovery;
      _subscriptions.add(discovery.nearby.listen(_onNearby));
    }
    await discovery.start(
      _self!,
      port: port ?? 0,
      // Not while only looking for a device to join: there is nothing here
      // that the others could sync with.
      visible:
          port != null &&
          ref.read(prefsProvider).syncVisible &&
          (paired || offer != null),
      pairing: offer?.isOpen ?? false,
    );
    if (!ref.mounted) return discovery.stop();
    // The app may have left the front meanwhile: the next turn closes.
    if (paired && _foreground) {
      _tickTimer ??= Timer.periodic(_pace.tick, (_) => _tick());
    }
  }

  Future<void> _findAddresses(PairingOffer offer, int? port) async {
    var addresses = const <SyncAddress>[];
    try {
      if (port != null) addresses = await _sockets!.addresses(port);
    } on SocketException {
      // As without a network.
    }
    final invite = addresses.isEmpty ? null : await offer.invite(addresses);
    if (_offer != offer) return;
    _addresses = addresses;
    _invite = invite?.toString();
  }

  // The state.

  void _publish() {
    if (!ref.mounted) return;
    final offer = _offer;
    state = DeviceSyncState(
      self: _self,
      devices: [
        for (final device in _devices)
          DeviceStatus(
            device: device,
            inSight:
                _heardOf(device.info.id) || _sighting(device.info.id) != null,
            syncing: _isSyncing(device.info.id),
            waiting: _waiting[device.info.id] ?? 0,
            problem: _problems[device.info.id],
          ),
      ],
      nearby: _nearby,
      problem: _problem,
      hosting: offer == null
          ? null
          : HostedPairing(
              code: offer.codeText,
              state: offer.state,
              attemptsLeft: offer.attemptsLeft,
              addresses: _addresses,
              invite: _invite,
            ),
      joining: _joining,
    );
  }

  /// Counts again what each device lacks.
  Future<void> _refresh() async {
    if (_refreshing) {
      _refreshAgain = true;
      return;
    }
    _refreshing = true;
    try {
      do {
        _refreshAgain = false;
        _waiting = {
          for (final device in _devices)
            device.info.id: await _store.changesAfter(device.known),
        };
      } while (_refreshAgain && ref.mounted);
    } catch (error) {
      debugPrint('Device sync: $error');
    } finally {
      _refreshing = false;
    }
    _publish();
  }

  /// Reads the paired devices again. Never throws.
  Future<void> _reload() async {
    if (!ref.mounted) return;
    try {
      final before = _devices.isNotEmpty;
      _devices = await _store.devices();
      final ids = {for (final device in _devices) device.info.id};
      _problems.removeWhere((id, _) => !ids.contains(id));
      _reached.removeWhere((id, _) => !ids.contains(id));
      _absent.retainAll(ids);
      if (before != _devices.isNotEmpty) await _settle();
    } catch (error) {
      debugPrint('Device sync: $error');
    }
    await _refresh();
  }

  // What syncs on its own.

  void _onWrite() {
    if (_devices.isEmpty) return;
    unawaited(_refresh());
    _armWrite();
  }

  void _armWrite() {
    if (!_online || !_auto || _devices.isEmpty) return;
    _writeTimer?.cancel();
    _writeTimer = Timer(_pace.write, () async {
      // What is written during an exchange may have missed it.
      if (await _callDue(skipAbsent: true)) _armWrite();
    });
  }

  void _tick() {
    _absent.clear();
    // Only time tells that a device is gone when nothing calls it.
    if (!_auto) _publish();
    unawaited(_callDue(stale: _pace.stale));
  }

  NearbyDevice? _sighting(String id) =>
      _nearby.where((n) => n.info.id == id).firstOrNull;

  bool _heardOf(String id) =>
      _reached.containsKey(id) && (_auto || _within(_reached[id], _pace.stale));

  void _onNearby(List<NearbyDevice> nearby) {
    final before = {for (final n in _nearby) n.info.id: (n.host, n.port)};
    _nearby = nearby;
    final now = {for (final n in nearby) n.info.id: (n.host, n.port)};
    _reached.removeWhere((id, _) => before.containsKey(id) && now[id] == null);
    for (final device in _devices) {
      final id = device.info.id;
      if (now[id] == null || now[id] == before[id]) continue;
      _absent.remove(id);
      // It only shows itself under this id with their budget open.
      if (_problems[id] == SyncProblem.otherBudget) _problems.remove(id);
      _signal(id);
      _calls[id]?.redial();
      if (!_online || !_auto) continue;
      // Both see each other at the same time: one of them lets the other
      // call.
      final first = (_self?.id ?? '').compareTo(id) < 0;
      _sightTimers[id]?.cancel();
      _sightTimers[id] = Timer(
        first ? _pace.sight : _pace.sight * 3,
        () => _callDue(stale: _pace.fresh, only: id),
      );
    }
    _publish();
  }

  /// Whether [device] lacks something, or was not heard of for [stale].
  Future<bool> _isDue(PairedDevice device, Duration? stale) async =>
      stale != null && !_within(device.lastSync, stale) ||
      await _store.countAfter(device.known) > 0;

  /// Calls the devices that are due a sync, one of them when [only] is given.
  /// Returns whether one was left out for being in an exchange already.
  Future<bool> _callDue({
    Duration? stale,
    String? only,
    bool skipAbsent = false,
  }) async {
    var busy = false;
    try {
      if (!ref.mounted || _sockets == null || _halted || !_auto) return false;
      for (final device in await _store.devices()) {
        final id = device.info.id;
        if (only != null && id != only) continue;
        if (_isBusy(id)) {
          busy = true;
        } else if (!(skipAbsent && _absent.contains(id)) &&
            await _isDue(device, stale)) {
          unawaited(_sync(id));
        }
      }
    } catch (error) {
      debugPrint('Device sync: $error');
    }
    return busy;
  }

  /// Syncs at launch and when the app comes back to the front, before it
  /// writes anything on its own: with every device, or only those that are
  /// due when the app never closed to them, as when its window is merely
  /// clicked again. Returns once they are done, or after [SyncPace.launch].
  /// Never throws.
  Future<void> catchUp() async {
    try {
      final resumed = resume();
      await _ready.future;
      if (!_online || !_auto || _devices.isEmpty) return;
      final over = Completer<void>();
      final limit = Timer(_pace.launch, over.complete);
      final began = _now;

      Future<void> reach(String id) async {
        bool settled() {
          final device = _devices.where((d) => d.info.id == id).firstOrNull;
          final last = device?.lastSync;
          return device == null || last != null && !last.isBefore(began);
        }

        while (!over.isCompleted) {
          // From before the call: it may take a while to give up.
          final sign = _signals[id] ??= Completer();
          final problem = await _sync(id);
          if (problem != SyncProblem.unreachable || !ref.mounted) return;
          // It may just not have been found yet, or be the one to call.
          if (settled()) return;
          await sign.future;
          if (settled()) return;
        }
      }

      final away = _away;
      _away = false;
      Future<void> reachAll() async {
        await resumed;
        final due = [
          for (final device in _devices)
            if (away || await _isDue(device, _pace.fresh)) device.info.id,
        ];
        await Future.wait(due.map(reach));
      }

      try {
        await Future.any([over.future, reachAll()]);
      } finally {
        limit.cancel();
      }
    } catch (error) {
      debugPrint('Device sync: $error');
    }
  }

  // The exchanges.

  /// Syncs with every paired device now, whatever the preferences.
  Future<void> syncNow() async {
    await resume();
    final devices = await _store.devices();
    if (devices.isEmpty || !_online) return;
    final problems = await Future.wait([
      for (final device in devices) _sync(device.info.id, asked: true),
    ]);
    if (problems.every((p) => p == SyncProblem.unreachable)) {
      _problem = SyncProblem.unreachable;
      _publish();
    }
  }

  bool _isBusy(String id) =>
      _calls.containsKey(id) || _served.containsKey(id) || _first.contains(id);

  bool _isSyncing(String id) {
    final call = _calls[id];
    return _served.containsKey(id) ||
        _first.contains(id) ||
        call != null && (call.connected || call.asked);
  }

  /// Exchanges with a device, or waits for the exchange under way. Returns
  /// what stopped it. [asked] by the user, it shows from the start.
  Future<SyncProblem?> _sync(String id, {bool asked = false}) {
    if (_served[id] case final served?) return served.done.future;
    final call = _calls[id] ??= _start(id);
    call.asked |= asked;
    _publish();
    return call.done;
  }

  _Call _start(String id) {
    final call = _Call();
    call.done = _callDevice(id, call).then((problem) async {
      _calls.remove(id);
      // The exchange it left its place to settled already.
      if (call.leftTo == null) await _settled(id, problem);
      _publish();
      return problem;
    });
    return call;
  }

  Future<SyncProblem?> _callDevice(String id, _Call call) async {
    while (true) {
      final cancel = call.dial();
      try {
        final device = (await _store.devices())
            .where((d) => d.info.id == id)
            .firstOrNull;
        if (device == null) return SyncProblem.cancelled;
        final seen = _sighting(id);
        await syncWith(
          _endpoint!,
          device,
          found: [if (seen != null) SyncAddress(seen.host, seen.port)],
          cancel: cancel,
          onConnected: () {
            call.connected = true;
            _publish();
          },
        );
        return null;
      } on SyncException catch (error) {
        if (call.leftTo case final served?) return served.done.future;
        if (!call.redialling) return error.problem;
      } catch (error) {
        debugPrint('Device sync: $error');
        return SyncProblem.storeFailed;
      }
    }
  }

  Future<void> _onIncoming(IncomingSync event) async {
    final id = event.device.info.id;
    if (event is IncomingStarted) {
      final served = _served[id] ??= _Served();
      served.count++;
      _calls[id]?.leaveTo(served);
      _publish();
      return;
    }
    final problem = event is IncomingFailed ? event.problem : null;
    // One that failed before it started was never counted.
    final served = _served[id];
    final last = served != null && --served.count == 0;
    if (last) _served.remove(id);
    await _settled(id, problem);
    if (last) served.done.complete(problem);
  }

  /// Notes how an exchange ended, and returns once the state says so.
  Future<void> _settled(String id, SyncProblem? problem) async {
    if (!ref.mounted) return;
    switch (problem) {
      case null:
        _reached[id] = _now;
        _absent.remove(id);
        _problems.remove(id);
        if (_problem != SyncProblem.cannotListen) _problem = null;
      case SyncProblem.cancelled || SyncProblem.peerCancelled:
        break;
      case SyncProblem.otherBudget:
        // Anyone on the path can say so: it only shows.
        _problems[id] = SyncProblem.otherBudget;
      case SyncProblem.unreachable when _sighting(id) == null:
        _reached.remove(id);
        _absent.add(id);
        _problems.remove(id);
      default:
        if (problem == SyncProblem.unreachable) {
          _reached.remove(id);
          _absent.add(id);
        }
        _problems[id] = _problem = problem;
    }
    // The exchange saved the device.
    await _reload();
    if (problem != SyncProblem.unreachable) _signal(id);
  }

  /// Wakes [catchUp] up when it waits for a device.
  void _signal(String id) => _signals.remove(id)?.complete();

  // Pairing.

  /// Shows this device to one that wants to join its budget, with a new code,
  /// until [owner] stops it: the screen that asks.
  Future<void> host([Object? owner]) async {
    final turn = ++_offers;
    _offerOwner = owner;
    await _ready.future;
    final before = _offer;
    if (!ref.mounted || turn != _offers) return;
    final offer = _offer = PairingOffer(
      _endpoint ?? SyncEndpoint(store: _store),
    );
    _addresses = null;
    _invite = null;
    _listener?.offer = offer;
    unawaited(before?.close());
    var open = true;
    _follow(offer, (_) {
      if (_offer != offer) return;
      _publish();
      // The others no longer see it as one to join.
      if (open && !offer.isOpen) unawaited(_settle());
      open = offer.isOpen;
    });
    await _settle();
  }

  /// The user says that the other device shows the code of [asked] too.
  void acceptPairing(PairingCompare asked) => _offer?.accept(asked);

  void refusePairing() => _offer?.refuse();

  /// Lets another device ask after [PairingWaiting.held].
  void reopenOffer() => _offer?.reopen();

  /// Withdraws the offer, unless another than [owner] made it since: one
  /// screen may still be closing when the next one opens. A device already
  /// accepted stays paired, and the first exchange goes on.
  Future<void> stopHosting([Object? owner]) async {
    if (owner != null && owner != _offerOwner) return;
    _offers++;
    final offer = _offer;
    if (offer == null) return;
    _offer = null;
    _addresses = null;
    _invite = null;
    if (_listener?.offer == offer) _listener?.offer = null;
    _publish();
    await offer.close();
    await _reload();
    await _settle();
  }

  /// Looks for devices to join, see [DeviceSyncState.joinable].
  Future<void> look() {
    _looking = true;
    return _settle();
  }

  /// Leaves the join: a device already accepted stays paired.
  Future<void> stopLooking() async {
    _looking = false;
    await cancelJoin();
  }

  /// Joins the device whose QR code reads [text].
  Future<void> joinScanned(String text) async {
    final PairingInvite invite;
    try {
      invite = PairingInvite.parse(text);
    } on SyncException catch (error) {
      final cancelled = cancelJoin();
      final turn = _joins;
      await cancelled;
      if (turn != _joins) return;
      _joining = PairingFailed(error.problem);
      return _publish();
    }
    await _startJoin((endpoint) => PairingJoin.scanned(endpoint, invite));
  }

  /// Joins the device at [address] with the eight digits it shows.
  Future<void> joinTyped(SyncAddress address, String code) =>
      _startJoin((endpoint) => PairingJoin.typed(endpoint, address, code));

  /// Joins one of [DeviceSyncState.joinable].
  Future<void> joinFound(NearbyDevice device) => _startJoin(
    (endpoint) =>
        PairingJoin.found(endpoint, SyncAddress(device.host, device.port)),
  );

  Future<void> _startJoin(PairingJoin Function(SyncEndpoint) start) async {
    final cancelled = cancelJoin();
    final turn = _joins;
    _joining = const PairingWaiting();
    _publish();
    await cancelled;
    if (turn != _joins || !ref.mounted) return;
    // The listener first: the other device notes where to call this one.
    final looking = _looking;
    _looking = true;
    await _settle();
    if (turn != _joins || !ref.mounted) return;
    final endpoint = _endpoint;
    if (endpoint == null) {
      _looking = looking;
      _joining = null;
      return _publish();
    }
    final join = _join = start(endpoint);
    _looking = looking;
    _joining = join.state;
    _follow(join, (state) {
      if (_join != join) return;
      _joining = state;
      _publish();
    });
  }

  /// The user says that the device being joined shows the same code.
  void confirmJoin() => _join?.confirm();

  /// Gives up the join. Once the devices are paired this only cuts the first
  /// exchange, which the next sync goes on with.
  Future<void> cancelJoin() async {
    _joins++;
    final join = _join;
    _join = null;
    _joining = null;
    _publish();
    if (join != null && join.state is! PairingDone) await join.cancel();
    await _settle();
  }

  void _follow(Pairing pairing, void Function(PairingState) onState) {
    late final StreamSubscription<PairingState> subscription;
    subscription = pairing.states.listen((state) {
      if (!ref.mounted) return;
      if (state is PairingAccepted) _first.add(state.device.info.id);
      if (state is PairingDone) _first.remove(state.device.info.id);
      onState(state);
      if (state is PairingDone) {
        unawaited(_settled(state.device.info.id, state.syncProblem));
      }
    }, onDone: () => _subscriptions.remove(subscription));
    _subscriptions.add(subscription);
  }

  // The settings.

  Future<void> _set(String key, String? value) =>
      ref.read(preferencesProvider.notifier).set(key, value);

  /// Names this device, or gives it back the name of the system when [name]
  /// is blank. The others learn it at the next exchange.
  Future<void> rename(String name) async {
    final trimmed = name.trim();
    await _set('device_name', trimmed.isEmpty ? null : trimmed);
    await _settle();
  }

  /// Whether the other devices can find this one on the network. Hidden, it
  /// still syncs with those that know its address.
  Future<void> setVisible(bool visible) async {
    await _set('sync_visible', '$visible');
    await _settle();
  }

  /// Whether this device syncs on its own. It always answers the others.
  Future<void> setAuto(bool auto) async {
    await _set('sync_auto', '$auto');
    if (auto) unawaited(_callDue(stale: _pace.fresh));
  }

  /// Unpairs a device. It keeps the budget it has, and still lists this one.
  Future<void> remove(String id) async {
    await _ready.future;
    final first = _first.contains(id);
    // Out of the store first: cut before, it could call back at once.
    await _store.removeDevice(id);
    _calls[id]?.stop();
    _sightTimers.remove(id)?.cancel();
    _listener?.drop(id);
    if (first) {
      // The first exchange runs on the connection of the pairing, which only
      // closing the listener cuts.
      await _join?.cancel();
      await _listener?.stop();
    }
    await _reload();
    await _settle();
  }

  /// Leaves the network, and returns once no exchange is under way.
  Future<void> halt() async {
    await _ready.future;
    _halted = true;
    await stopHosting();
    await stopLooking();
    final calls = _calls.values.toList();
    for (final call in calls) {
      call.stop();
    }
    await Future.wait([for (final call in calls) call.done]);
  }

  /// Erases the budget of this device, which takes a new identity and forgets
  /// the paired devices. Any exchange stops first.
  Future<void> erase() async {
    final repo = await ref.read(repositoryProvider.future);
    try {
      await halt();
      await repo.eraseBudget();
      _problem = null;
    } finally {
      _halted = false;
    }
    await _reload();
    await _settle();
  }
}

/// An exchange this device started.
class _Call {
  late final Future<SyncProblem?> done;

  /// The user asked for it.
  var asked = false;

  /// The device answered.
  var connected = false;

  /// The exchange the device itself started, while this one still looked for
  /// it.
  _Served? leftTo;

  var redialling = false;
  var _stopped = false;
  var _cancel = SyncCancel();

  SyncCancel dial() {
    redialling = connected = false;
    if (!_stopped) _cancel = SyncCancel();
    return _cancel;
  }

  /// Starts over, the device being found elsewhere than where it is looked
  /// for.
  void redial() {
    if (connected || _stopped || leftTo != null) return;
    redialling = true;
    _cancel.cancel();
  }

  void leaveTo(_Served served) {
    if (connected || _stopped) return;
    leftTo ??= served;
    _cancel.cancel();
  }

  void stop() {
    _stopped = true;
    redialling = false;
    _cancel.cancel();
  }
}

/// The exchanges a device started with this one.
class _Served {
  var count = 0;
  final done = Completer<SyncProblem?>();
}

final deviceSyncProvider = NotifierProvider<DeviceSync, DeviceSyncState>(
  DeviceSync.new,
);
