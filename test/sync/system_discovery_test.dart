import 'dart:async';

import 'package:bonsoir/bonsoir.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/sync/discovery.dart';
import 'package:pecule/sync/sync_store.dart';
import 'package:pecule/sync/system_discovery.dart';

const _self = DeviceInfo(
  id: 'aaaa-1',
  name: 'Tablette du salon',
  kind: DeviceKind.tablet,
);

void main() {
  late _FakeSystem system;
  late SystemDiscovery discovery;
  late List<List<NearbyDevice>> seen;

  setUp(() {
    final before = BonsoirPlatformInterface.instance;
    BonsoirPlatformInterface.instance = system = _FakeSystem();
    addTearDown(() => BonsoirPlatformInterface.instance = before);
    discovery = SystemDiscovery();
    seen = [];
    discovery.nearby.listen(seen.add);
  });

  tearDown(() => discovery.stop());

  Future<void> start({
    int port = 47800,
    bool visible = true,
    bool pairing = false,
  }) => discovery.start(_self, port: port, visible: visible, pairing: pairing);

  // Listing the network interfaces is real work, outside of the microtasks.
  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 50));

  test('shows this device, and only what changes', () async {
    await start();
    final first = system.broadcasts.single;
    expect(first.service.type, '_pecule._tcp');
    expect(first.service.port, 47800);
    expect(first.service.attributes, {
      'id': 'aaaa-1',
      'name': 'Tablette du salon',
      'kind': 'tablet',
      'pair': '0',
    });

    await start();
    expect(system.broadcasts, hasLength(1));
    expect(system.discoveries, hasLength(1));

    await start(pairing: true);
    expect(first.isStopped, isTrue);
    expect(system.broadcasts.last.service.attributes['pair'], '1');

    await start(visible: false);
    expect(system.broadcasts, hasLength(2));
    expect(system.broadcasts.last.isStopped, isTrue);
    expect(system.discoveries.single.isStopped, isFalse);

    await discovery.stop();
    expect(system.discoveries.single.isStopped, isTrue);
  });

  test('resolves what the system finds, and leaves this device out', () async {
    await start();
    final browser = system.discoveries.single;
    browser
      ..answers['x'] = _service('x', id: 'bbbb-2', port: 5000)
      ..answers['me'] = _service('me', id: _self.id, port: 47800)
      ..answers['odd'] = _service('odd', id: '', port: 1)
      ..find('me')
      ..find('odd')
      ..find('x');
    await settle();
    final device = seen.last.single;
    expect((device.info.id, device.host), ('bbbb-2', '192.168.1.30'));
    expect((device.port, device.pairing), (5000, false));

    browser.emit(
      BonsoirDiscoveryServiceLostEvent(service: _service('x', id: 'bbbb-2')),
    );
    await settle();
    expect(seen.last, isEmpty);
  });

  test('resolves again when the attributes change, not otherwise', () async {
    await start();
    final browser = system.discoveries.single
      ..answers['x'] = _service('x', id: 'bbbb-2', port: 5000)
      ..find('x');
    await settle();
    expect(browser.resolved, ['x']);

    // Android follows each resolution with an update that says the same.
    browser.emit(
      BonsoirDiscoveryServiceUpdatedEvent(service: browser.answers['x']!),
    );
    await settle();
    expect(browser.resolved, ['x']);

    // Bonjour gives the new attributes with the port it had resolved.
    browser.answers['x'] = _service('x', id: 'bbbb-2', port: 6000, pair: true);
    browser.emit(
      BonsoirDiscoveryServiceUpdatedEvent(
        service: _service('x', id: 'bbbb-2', port: 5000, pair: true),
      ),
    );
    await settle();
    expect(browser.resolved, ['x', 'x']);
    expect((seen.last.single.port, seen.last.single.pairing), (6000, true));
  });

  test('keeps the attributes a resolution leaves out', () async {
    await start();
    system.discoveries.single
      ..answers['x'] = const BonsoirService.ignoreNorms(
        name: 'x',
        type: '_pecule._tcp',
        port: 5000,
        hostAddresses: ['192.168.1.30'],
        attributes: {},
      )
      ..emit(
        BonsoirDiscoveryServiceFoundEvent(service: _service('x', id: 'bbbb-2')),
      );
    await settle();
    expect(seen.last.single.info.id, 'bbbb-2');
  });

  test('never throws, and starts again after a failure', () async {
    system.broken = true;
    await start();
    expect(seen.last, isEmpty);

    system.broken = false;
    await start();
    expect(system.discoveries.where((d) => d.isRunning), hasLength(1));
    expect(system.broadcasts.where((b) => b.isRunning), hasLength(1));

    system.discoveries.last.fail();
    await settle();
    expect(system.discoveries.where((d) => d.isRunning), isEmpty);
    await start();
    expect(system.discoveries.where((d) => d.isRunning), hasLength(1));
  });

  test('what is withdrawn before the system started it stops too', () async {
    system.slow = true;
    await start();
    await start(pairing: true);
    await discovery.stop();
    await start(visible: false);
    final all = <_FakeAction>[...system.broadcasts, ...system.discoveries];
    expect(all, hasLength(4));
    for (final action in all) {
      action.confirm();
    }
    await settle();
    expect(system.broadcasts.where((b) => b.isRunning), isEmpty);
    expect(system.discoveries.where((d) => d.isRunning), [
      system.discoveries.last,
    ]);
  });

  test('neither is one that the system ends up refusing left behind', () async {
    system.slow = true;
    await start();
    await discovery.stop();
    system.broadcasts.single.fail();
    system.discoveries.single.fail();
    await settle();
    expect(system.broadcasts.single.isStopped, isTrue);
    expect(system.discoveries.single.isStopped, isTrue);
  });
}

BonsoirService _service(
  String name, {
  required String id,
  int port = 0,
  bool pair = false,
}) => BonsoirService(
  name: name,
  type: '_pecule._tcp',
  port: port,
  hostAddresses: [
    if (port != 0) ...['fe80::1', '192.168.1.30'],
  ],
  attributes: {
    'id': id,
    'name': 'Téléphone de Camille',
    'kind': 'phone',
    'pair': pair ? '1' : '0',
  },
);

class _FakeSystem extends BonsoirPlatformInterface {
  final broadcasts = <_FakeBroadcast>[];
  final discoveries = <_FakeDiscovery>[];
  bool broken = false;

  /// Leaves it to the test to say when an action is under way.
  bool slow = false;

  @override
  BonsoirAction<BonsoirBroadcastEvent> createBroadcastAction(
    BonsoirService service, {
    bool printLogs = true,
  }) {
    final broadcast = _FakeBroadcast(service, broken: broken, slow: slow);
    broadcasts.add(broadcast);
    return broadcast;
  }

  @override
  BonsoirAction<BonsoirDiscoveryEvent> createDiscoveryAction(
    String type, {
    bool printLogs = true,
  }) {
    final discovery = _FakeDiscovery(broken: broken, slow: slow);
    discoveries.add(discovery);
    return discovery;
  }
}

/// As on Android, stopping one that is not under way yet does nothing: it
/// runs on.
abstract class _FakeAction<T extends BonsoirEvent> implements BonsoirAction<T> {
  _FakeAction({required this.broken, required this.slow});

  final bool broken;
  final bool slow;
  var _confirmed = false;

  T get started;

  void confirm() {
    _confirmed = true;
    emit(started);
  }

  void fail() {
    isRunning = false;
    events.addError(Exception('refused'));
  }

  final events = StreamController<T>.broadcast();
  bool isRunning = false;

  @override
  bool isStopped = false;

  @override
  bool get isReady => !isStopped;

  @override
  Stream<T>? get eventStream => events.stream;

  @override
  Future<void> initialize() async {
    if (broken) throw Exception('No such service');
  }

  @override
  Future<void> start() async {
    isRunning = true;
    if (!slow) confirm();
  }

  @override
  Future<void> stop() async {
    if (_confirmed) isRunning = false;
    isStopped = true;
  }

  void emit(T event) => events.add(event);
}

class _FakeBroadcast extends _FakeAction<BonsoirBroadcastEvent> {
  _FakeBroadcast(this.service, {required super.broken, required super.slow});

  final BonsoirService service;

  @override
  BonsoirBroadcastEvent get started =>
      BonsoirBroadcastStartedEvent(service: service);
}

class _FakeDiscovery extends _FakeAction<BonsoirDiscoveryEvent>
    with ServiceResolver {
  _FakeDiscovery({required super.broken, required super.slow});

  @override
  BonsoirDiscoveryEvent get started => const BonsoirDiscoveryStartedEvent();

  final answers = <String, BonsoirService>{};
  final resolved = <String>[];

  void find(String name) => emit(
    BonsoirDiscoveryServiceFoundEvent(
      service: BonsoirService.ignoreNorms(
        name: name,
        type: '_pecule._tcp',
        port: 0,
        attributes: const {},
      ),
    ),
  );

  @override
  Future<void> resolveService(BonsoirService service) async {
    resolved.add(service.name);
    if (answers[service.name] case final answer?) {
      emit(BonsoirDiscoveryServiceResolvedEvent(service: answer));
    }
  }

  @override
  bool supportsMdnsHostname() => false;
}
