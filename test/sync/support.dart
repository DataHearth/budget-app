import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/data/hlc.dart';
import 'package:pecule/sync/address.dart';
import 'package:pecule/sync/endpoint.dart';
import 'package:pecule/sync/listener.dart';
import 'package:pecule/sync/pairing.dart';
import 'package:pecule/sync/problem.dart';
import 'package:pecule/sync/sync_store.dart';

/// Short enough for the hostile peers, long enough for a busy machine.
const quick = SyncTimeouts(
  connect: Duration(seconds: 1),
  handshake: Duration(milliseconds: 600),
  step: Duration(milliseconds: 600),
  work: Duration(milliseconds: 800),
  decision: Duration(seconds: 5),
  linger: Duration(milliseconds: 300),
);

class FakeStore implements SyncStore {
  FakeStore(this.id, {this.schemaVersion = 13, String? name})
    : name = name ?? 'Device $id';

  final String id;
  final String name;
  @override
  int schemaVersion;

  final ops = SplayTreeMap<String, Op>();
  final paired = <String, PairedDevice>{};
  final merges = <int>[];
  var afterMerges = 0;

  /// Runs before each merge, to break or slow it.
  Future<void> Function()? onMerge;
  Future<void> Function(PairedDevice)? onSave;
  var _millis = 1000;

  /// Writes [count] operations of this device, or of [node].
  void write(int count, {String? node, String value = '1'}) {
    for (var i = 0; i < count; i++) {
      final id = Hlc(_millis++, 0, node ?? this.id).pack();
      ops[id] = Op(
        id: id,
        batch: 'batch',
        entity: 'accounts',
        row: 'row-$i',
        field: 'name',
        value: value,
        prev: '"local"',
      );
    }
  }

  @override
  Future<DeviceInfo> self() async =>
      DeviceInfo(id: id, name: name, kind: DeviceKind.phone);

  @override
  Future<bool> isEmpty() async => ops.isEmpty;

  @override
  Future<VersionVector> vector() async => {
    for (final id in ops.keys) id.substring(18): id,
  };

  Iterable<Op> _after(VersionVector known) => ops.values.where(
    (op) => op.id.compareTo(known[op.id.substring(18)] ?? '') > 0,
  );

  @override
  Future<List<Op>> opsAfter(VersionVector known, {required int limit}) async =>
      _after(known).take(limit).toList();

  @override
  Future<int> countAfter(VersionVector known) async => _after(known).length;

  @override
  Future<void> merge(List<Op> received) async {
    await onMerge?.call();
    merges.add(received.length);
    for (final op in received) {
      expect(op.prev, isNull, reason: 'prev never travels');
      ops.putIfAbsent(op.id, () => op);
    }
  }

  @override
  Future<void> afterMerge() async => afterMerges++;

  @override
  Future<List<PairedDevice>> devices() async => paired.values.toList();

  /// The devices paired with a budget that is closed.
  final elsewhere = <String>{};

  @override
  Future<bool> pairedElsewhere(String id) async => elsewhere.contains(id);

  @override
  Future<void> saveDevice(PairedDevice device) async {
    await onSave?.call(device);
    paired[device.info.id] = device;
  }

  @override
  Future<void> removeDevice(String id) async => paired.remove(id);
}

/// A device with its listener on the loopback, closed when the test ends.
class TestDevice {
  TestDevice(
    String id, {
    SyncTimeouts timeouts = quick,
    int schema = 13,
    DateTime Function()? now,
    int maxConnections = 16,
    String? name,
  }) : store = FakeStore(id, schemaVersion: schema, name: name) {
    endpoint = SyncEndpoint(store: store, timeouts: timeouts, now: now);
    listener = SyncListener(
      endpoint,
      preferredPort: 0,
      maxConnections: maxConnections,
      bindTo: InternetAddress.loopbackIPv4,
    );
    addTearDown(() async {
      await listener.offer?.close();
      await listener.stop();
    });
  }

  final FakeStore store;
  late final SyncEndpoint endpoint;
  late final SyncListener listener;

  SyncAddress get address => SyncAddress('127.0.0.1', listener.port!);

  Future<PairingOffer> offer({int attempts = 5, Duration? lifetime}) async {
    await listener.start();
    return listener.offer = PairingOffer(
      endpoint,
      attempts: attempts,
      lifetime: lifetime ?? const Duration(minutes: 1),
    );
  }

  /// What this device saved of [other], once paired by hand.
  void pair(TestDevice other, List<int> key, {bool reachable = true}) {
    store.paired[other.store.id] = PairedDevice(
      info: DeviceInfo(
        id: other.store.id,
        name: 'old name',
        kind: DeviceKind.computer,
      ),
      key: key,
      addresses: [if (reachable) '${other.address}'],
    );
  }
}

/// Two devices that share a key, both listening. The tests have the first one
/// call the second.
Future<(TestDevice, TestDevice)> pairedDevices({
  SyncTimeouts callerTimeouts = quick,
  SyncTimeouts listenerTimeouts = quick,
}) async {
  final a = TestDevice('a', timeouts: callerTimeouts);
  final b = TestDevice('b', timeouts: listenerTimeouts);
  await a.listener.start();
  await b.listener.start();
  final key = List.generate(32, (i) => i);
  a.pair(b, key);
  b.pair(a, key);
  return (a, b);
}

Matcher failsWith(SyncProblem problem) =>
    throwsA(isA<SyncException>().having((e) => e.problem, 'problem', problem));

/// The first state of type [T] a pairing reaches.
Future<T> reaches<T extends PairingState>(Pairing pairing) => pairing.states
    .where((state) => state is T)
    .cast<T>()
    .first
    .timeout(const Duration(seconds: 10));

/// Reads exact amounts off a socket, with none of the code under test.
class RawPeer {
  RawPeer(this.socket) : _input = StreamIterator(socket) {
    socket.done.ignore();
    addTearDown(socket.destroy);
  }

  static Future<RawPeer> connect(SyncAddress address) async =>
      RawPeer(await Socket.connect(address.host, address.port));

  final Socket socket;
  final StreamIterator<Uint8List> _input;
  final _buffer = <int>[];

  /// Null once the other end closed.
  Future<List<int>?> read(int length) async {
    while (_buffer.length < length) {
      try {
        if (!await _input.moveNext()) return null;
      } on SocketException {
        return null;
      }
      _buffer.addAll(_input.current);
    }
    final result = _buffer.sublist(0, length);
    _buffer.removeRange(0, length);
    return result;
  }

  Future<List<int>?> readFrame() async {
    final head = await read(2);
    return head == null ? null : read(head[0] << 8 | head[1]);
  }

  void sendFrame(List<int> content) =>
      socket.add([content.length >> 8, content.length & 0xff, ...content]);

  /// Whether the other end closes within [limit].
  Future<bool> closesWithin(Duration limit) async {
    try {
      while (await _input.moveNext().timeout(limit)) {}
      return true;
    } on SocketException {
      return true;
    } on TimeoutException {
      return false;
    }
  }
}

/// Sits between a caller and [target], and hands every frame of the caller to
/// [onFrame], numbered from 0, the handshake message. What it returns goes on
/// to the target; null cuts both connections.
Future<SyncAddress> proxy(
  SyncAddress target,
  int preludeLength,
  List<List<int>>? Function(int index, List<int> frame) onFrame, {
  List<int> Function(List<int> prelude)? onPrelude,
}) async {
  final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(server.close);
  server.listen((socket) async {
    final caller = RawPeer(socket);
    final called = await Socket.connect(target.host, target.port);
    called.done.ignore();
    addTearDown(called.destroy);
    called.listen(
      socket.add,
      onDone: () => socket.close().ignore(),
      onError: (_) {},
    );
    final prelude = await caller.read(preludeLength);
    if (prelude == null) return called.destroy();
    called.add(onPrelude?.call(prelude) ?? prelude);
    for (var index = 0; ; index++) {
      final frame = await caller.readFrame();
      if (frame == null) return called.destroy();
      final forwarded = onFrame(index, frame);
      if (forwarded == null) {
        // Half a frame, then nothing: a cable pulled in the middle.
        called.add([frame.length >> 8, frame.length & 0xff]);
        called.add(frame.sublist(0, frame.length ~/ 2));
        await called.flush();
        called.destroy();
        socket.destroy();
        return;
      }
      for (final frame in forwarded) {
        called.add([frame.length >> 8, frame.length & 0xff, ...frame]);
      }
    }
  });
  return SyncAddress('127.0.0.1', server.port);
}
