import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/sync/endpoint.dart';
import 'package:pecule/sync/exchange.dart';
import 'package:pecule/sync/listener.dart';
import 'package:pecule/sync/problem.dart';

import 'support.dart';

const _soon = Duration(milliseconds: 300);
const _patience = Duration(seconds: 2);

void main() {
  test('garbage is dropped, and others are still served', () async {
    final (a, b) = await pairedDevices();
    a.store.write(1);
    final garbage = await RawPeer.connect(b.address);
    garbage.socket.add(List.filled(5000, 0x47));
    expect(await garbage.closesWithin(_soon), isTrue);

    await syncWith(a.endpoint, a.store.paired['b']!);
    expect(b.store.ops, hasLength(1));
  });

  test('a frame longer than a handshake is dropped', () async {
    final (_, b) = await pairedDevices();
    final peer = await RawPeer.connect(b.address);
    peer.socket.add([...'PCL1'.codeUnits, 0, 1, ...'a'.codeUnits]);
    peer.sendFrame(List.filled(65535, 1));
    expect(await peer.closesWithin(_soon), isTrue);
  });

  test('a peer that stalls is dropped after a while', () async {
    final (a, b) = await pairedDevices();
    a.store.write(1);
    const prelude = [0x50, 0x43, 0x4c, 0x31, 0, 1, 0x61];
    final stalled = [
      for (final bytes in [
        <int>[],
        prelude.sublist(0, 3),
        prelude,
        // Announces the longest frame, and sends three bytes of it.
        [...prelude, 0xff, 0xff, 1, 2, 3],
      ])
        (await RawPeer.connect(b.address))..socket.add(bytes),
    ];
    // They hold up nobody meanwhile.
    await syncWith(a.endpoint, a.store.paired['b']!);
    for (final peer in stalled) {
      expect(await peer.closesWithin(_patience), isTrue);
    }
  });

  test('a peer that trickles is held to the same limit', () async {
    final (_, b) = await pairedDevices();
    final peer = await RawPeer.connect(b.address);
    peer.socket.add([...'PCL1'.codeUnits, 0, 1, ...'a'.codeUnits, 0, 48]);
    final watch = Stopwatch()..start();
    var closed = false;
    peer.closesWithin(const Duration(seconds: 5)).then((_) => closed = true);
    while (!closed && watch.elapsed < const Duration(seconds: 4)) {
      peer.socket.add([1]);
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect(closed, isTrue);
    expect(watch.elapsed, lessThan(_patience));
  });

  test('a device removed before it proved itself is cut too', () async {
    final (_, b) = await pairedDevices();
    final peer = await RawPeer.connect(b.address);
    peer.socket.add([...'PCL1'.codeUnits, 0, 1, ...'a'.codeUnits]);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await b.store.removeDevice('a');
    b.listener.drop('a');
    expect(await peer.closesWithin(_soon), isTrue);
  });

  test('another version of the protocol is told so', () async {
    final (_, b) = await pairedDevices();
    for (final prelude in [
      [...'PCL2'.codeUnits, 0],
      [...'PCL1'.codeUnits, 9],
    ]) {
      final peer = await RawPeer.connect(b.address);
      peer.socket.add(prelude);
      expect(await peer.readFrame(), [7]);
      expect(await peer.closesWithin(_soon), isTrue);
    }
  });

  test('replaying a recorded call shows nothing and writes nothing', () async {
    final (a, b) = await pairedDevices();
    a.store.write(1);
    final recorded = <List<int>>[];
    final address = await proxy(b.address, 7, (_, frame) {
      recorded.add(frame);
      return [frame];
    });
    final done = b.listener.incoming.firstWhere((e) => e is IncomingDone);
    await syncWith(
      a.endpoint,
      a.store.paired['b']!.copyWith(addresses: ['$address']),
    );
    await done;
    b.store.ops.clear();
    final incoming = <IncomingSync>[];
    b.listener.incoming.listen(incoming.add);

    final peer = await RawPeer.connect(b.address);
    peer.socket.add([...'PCL1'.codeUnits, 0, 1, ...'a'.codeUnits]);
    recorded.forEach(peer.sendFrame);
    expect(await peer.closesWithin(_patience), isTrue);
    await b.listener.stop();
    expect(b.store.ops, isEmpty);
    expect(incoming, isEmpty);
  });

  test('past the most connections, callers are dropped', () async {
    final device = TestDevice('a', maxConnections: 2);
    await device.listener.start();
    final kept = [
      await RawPeer.connect(device.address),
      await RawPeer.connect(device.address),
    ];
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final extra = await RawPeer.connect(device.address);
    expect(await extra.closesWithin(_soon), isTrue);
    for (final peer in kept) {
      expect(await peer.closesWithin(_patience), isTrue);
    }
    // The places are free again.
    final late = await RawPeer.connect(device.address);
    expect(await late.closesWithin(_soon), isFalse);
  });

  test('stopping leaves no socket behind', () async {
    final (a, b) = await pairedDevices(
      callerTimeouts: const SyncTimeouts(),
      listenerTimeouts: const SyncTimeouts(),
    );
    a.store.write(1);
    final idle = [for (var i = 0; i < 3; i++) await RawPeer.connect(b.address)];
    // The first call to stop comes in the middle of a merge.
    Future<void>? stopped;
    b.store.onMerge = () async {
      stopped = b.listener.stop();
    };
    final port = b.listener.port!;
    await expectLater(
      syncWith(a.endpoint, a.store.paired['b']!),
      failsWith(SyncProblem.connectionLost),
    );
    await stopped!.timeout(const Duration(seconds: 1));
    for (final peer in idle) {
      expect(await peer.closesWithin(_soon), isTrue);
    }
    expect(b.listener.port, isNull);
    expect(b.endpoint.port, isNull);
    expect(_openSockets(port), isEmpty);
    await expectLater(
      Socket.connect('127.0.0.1', port),
      throwsA(isA<SocketException>()),
    );
  });

  test('starts, stops and starts again, whatever the order', () async {
    final device = TestDevice('a');
    final listener = device.listener;
    final port = await listener.start();
    expect(await listener.start(), port);
    await listener.stop();
    await listener.stop();
    final (_, _, last) = await (
      listener.start(),
      listener.stop(),
      listener.start(),
    ).wait;
    expect(listener.port, last);
    expect(device.endpoint.port, last);
    final peer = await RawPeer.connect(device.address);
    expect(await peer.closesWithin(_soon), isFalse);
  });

  test('takes another port when its own is taken', () async {
    final taken = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(taken.close);
    final listener = SyncListener(
      SyncEndpoint(store: FakeStore('a')),
      preferredPort: taken.port,
      bindTo: InternetAddress.loopbackIPv4,
    );
    addTearDown(listener.stop);
    expect(await listener.start(), isNot(taken.port));
  });
}

/// The sockets of this machine still open on the local [port].
List<String> _openSockets(int port) {
  final table = File('/proc/net/tcp');
  if (!table.existsSync()) return const [];
  final suffix = ':${port.toRadixString(16).toUpperCase().padLeft(4, '0')}';
  const lingering = {'06', '04', '05', '0B'};
  return [
    for (final line in table.readAsLinesSync().skip(1))
      if (line.trim().split(RegExp(r'\s+'))
          case [_, final local, _, final state, ...]
          when local.endsWith(suffix) && !lingering.contains(state))
        line,
  ];
}
