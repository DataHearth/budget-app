import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/data/hlc.dart';
import 'package:pecule/sync/address.dart';
import 'package:pecule/sync/dialler.dart';
import 'package:pecule/sync/endpoint.dart';
import 'package:pecule/sync/exchange.dart';
import 'package:pecule/sync/hello.dart';
import 'package:pecule/sync/listener.dart';
import 'package:pecule/sync/problem.dart';
import 'package:pecule/sync/wire.dart';

import 'support.dart';

/// 4 of magic, 1 of mode, 1 of length and the id `a`.
const _preludeLength = 7;

Future<SyncReport> _sync(TestDevice from, TestDevice to) =>
    syncWith(from.endpoint, from.store.paired[to.store.id]!);

/// Has [from] reach [to] through [onFrame], see [proxy].
Future<SyncReport> _syncThrough(
  TestDevice from,
  TestDevice to,
  List<List<int>>? Function(int, List<int>) onFrame,
) async {
  final address = await proxy(to.address, _preludeLength, onFrame);
  return syncWith(
    from.endpoint,
    from.store.paired[to.store.id]!.copyWith(addresses: ['$address']),
  );
}

/// A peer that holds the key of `a` but follows its own rules.
Future<SecureChannel> _rogue(TestDevice a, TestDevice b) async {
  final dialled = await dial(
    [b.address],
    prelude: const Prelude(PreludeMode.session, 'a'),
    psk: a.store.paired['b']!.key,
    timeouts: quick,
  );
  return dialled.channel;
}

void main() {
  test('each side gets what it lacks, third devices included', () async {
    final (a, b) = await pairedDevices();
    a.store.write(3);
    a.store.write(2, node: 'c');
    b.store.write(4);

    final report = await _sync(a, b);

    expect((report.sent, report.received), (5, 4));
    expect(a.store.ops.keys, b.store.ops.keys);
    expect(a.store.ops, hasLength(9));
    expect((a.store.afterMerges, b.store.afterMerges), (1, 1));
  });

  test('both remember the exchange', () async {
    final (a, b) = await pairedDevices();
    a.store.write(1);
    b.store.paired['a'] = b.store.paired['a']!.copyWith(
      addresses: ['10.0.0.9:1'],
    );
    final incoming = b.listener.incoming.toList();

    final report = await _sync(a, b);
    await b.listener.stop();

    final ofB = a.store.paired['b']!;
    expect(report.device, same(ofB));
    expect(ofB.known, await b.store.vector());
    expect(ofB.lastSync, isNotNull);
    expect(ofB.info.name, 'Device b', reason: 'renamed since');
    final ofA = b.store.paired['a']!;
    expect(ofA.known, await a.store.vector());
    expect(ofA.addresses, ['${a.address}', '10.0.0.9:1']);
    unawaited(incoming);
  });

  test('two devices that agree have nothing to exchange', () async {
    final (a, b) = await pairedDevices();
    a.store.write(3);
    await _sync(a, b);
    final again = await _sync(b, a);
    expect((again.sent, again.received), (0, 0));
    expect((a.store.afterMerges, b.store.afterMerges), (0, 1));
  });

  test('a large budget goes in chunks, and tells how far it is', () async {
    final (a, b) = await pairedDevices();
    a.store.write(1200);
    final progress = <SyncProgress>[];
    await syncWith(a.endpoint, a.store.paired['b']!, onProgress: progress.add);
    expect(b.store.ops, hasLength(1200));
    expect(b.store.merges, [500, 500, 200]);
    expect([for (final p in progress) p.sent], [0, 500, 1000, 1200]);
    expect(progress.every((p) => p.toSend == 1200), isTrue);
  });

  test('a long operation spans several frames', () async {
    final (a, b) = await pairedDevices();
    final random = Random(1);
    final value = jsonEncode(
      base64.encode(List.generate(300000, (_) => random.nextInt(256))),
    );
    a.store.write(4, value: value);
    var frames = 0;
    await _syncThrough(a, b, (_, frame) {
      frames++;
      return [frame];
    });
    expect(b.store.ops.values.map((op) => op.value), everyElement(value));
    expect(b.store.merges, [1, 1, 1, 1], reason: 'cut by size too');
    expect(frames, greaterThan(16));
  });

  test('a device that called is told apart from one never paired', () async {
    final (a, b) = await pairedDevices();
    a.store.write(1);
    b.store.paired.clear();
    await expectLater(_sync(a, b), failsWith(SyncProblem.unknownDevice));
    expect(b.store.ops, isEmpty);
  });

  test(
    'one paired with a closed budget is told that another is open',
    () async {
      final (a, b) = await pairedDevices();
      a.store.write(1);
      b.store.paired.clear();
      b.store.elsewhere.add('a');
      await expectLater(_sync(a, b), failsWith(SyncProblem.otherBudget));
      expect(b.store.ops, isEmpty);
    },
  );

  test('a wrong key opens nothing', () async {
    final (a, b) = await pairedDevices();
    a.store.write(1);
    b.pair(a, List.filled(32, 9));
    final incoming = <IncomingSync>[];
    b.listener.incoming.listen(incoming.add);
    await expectLater(_sync(a, b), failsWith(SyncProblem.wrongKey));
    expect(b.store.ops, isEmpty);
    expect(incoming, isEmpty);
  });

  test('a device cannot pass for another with its own key', () async {
    final (a, b) = await pairedDevices();
    final key = a.store.paired['b']!.key;
    final liar = TestDevice('liar');
    final dialled = await dial(
      [b.address],
      prelude: const Prelude(PreludeMode.session, 'a'),
      psk: key,
      timeouts: quick,
    );
    liar.store.write(1);
    await expectLater(
      exchange(
        liar.endpoint,
        dialled.channel,
        a.store.paired['b']!,
        dialled: true,
      ),
      failsWith(SyncProblem.unknownDevice),
    );
    expect(b.store.ops, isEmpty);
  });

  test(
    'schemas that differ stop both sides, each told which is behind',
    () async {
      final (a, b) = await pairedDevices();
      a.store
        ..schemaVersion = 14
        ..write(1);
      final failed = b.listener.incoming.first;
      await expectLater(_sync(a, b), failsWith(SyncProblem.peerOutdated));
      expect(
        await failed,
        isA<IncomingFailed>().having(
          (e) => e.problem,
          'problem',
          SyncProblem.localOutdated,
        ),
      );
      expect(b.store.ops, isEmpty);
    },
  );

  test('clocks more than a day apart stop the exchange', () async {
    for (final (hours, stops) in [(25, true), (-25, true), (23, false)]) {
      final (a, _) = await pairedDevices();
      final b = TestDevice(
        'b',
        now: () => DateTime.now().add(Duration(hours: hours)),
      );
      await b.listener.start();
      a.pair(b, List.filled(32, 1));
      b.pair(a, List.filled(32, 1));
      final result = _sync(a, b);
      await (stops
          ? expectLater(result, failsWith(SyncProblem.clockSkew))
          : result);
    }
  });

  test('two copies of one device do not sync', () async {
    final a = TestDevice('a');
    final copy = TestDevice('a');
    await a.listener.start();
    await copy.listener.start();
    final key = List.filled(32, 1);
    a.pair(copy, key);
    copy.pair(a, key);
    await expectLater(_sync(a, copy), failsWith(SyncProblem.sameDevice));
  });

  group('a hostile network', () {
    // Frame 0 is the handshake, 1 the hello, then the chunks.
    final attacks = <String, List<List<int>>? Function(int, List<int>)>{
      'altering a byte': (index, frame) => [
        if (index == 2) [...frame]..[frame.length ~/ 2] ^= 1 else frame,
      ],
      'replaying a frame': (index, frame) => [frame, if (index == 1) frame],
      'shortening a frame': (index, frame) => [
        if (index == 2) frame.sublist(0, frame.length - 1) else frame,
      ],
      'emptying a frame': (index, frame) => [if (index == 2) [] else frame],
    };
    attacks.forEach((name, attack) {
      test('$name is noticed', () async {
        final (a, b) = await pairedDevices();
        a.store.write(3);
        final problem = b.listener.incoming
            .where((e) => e is IncomingFailed)
            .cast<IncomingFailed>()
            .first;
        await expectLater(_syncThrough(a, b, attack), throwsA(anything));
        expect((await problem).problem, SyncProblem.tampered);
        expect(b.store.ops, isEmpty);
      });
    });

    test('swapping two frames is noticed', () async {
      final (a, b) = await pairedDevices();
      final random = Random(2);
      a.store.write(
        1,
        value: jsonEncode(
          base64.encode(List.generate(200000, (_) => random.nextInt(256))),
        ),
      );
      List<int>? held;
      final result = _syncThrough(a, b, (index, frame) {
        if (index == 2) {
          held = frame;
          return [];
        }
        return index == 3 ? [frame, held!] : [frame];
      });
      final problem = b.listener.incoming.firstWhere(
        (e) => e is IncomingFailed,
      );
      await expectLater(result, throwsA(anything));
      expect((await problem as IncomingFailed).problem, SyncProblem.tampered);
      expect(b.store.ops, isEmpty);
    });

    test('altering the prelude breaks the handshake', () async {
      final (a, b) = await pairedDevices();
      b.store.paired['x'] = b.store.paired['a']!;
      final address = await proxy(
        b.address,
        _preludeLength,
        (_, frame) => [frame],
        onPrelude: (prelude) => [...prelude]..last = 'x'.codeUnitAt(0),
      );
      await expectLater(
        syncWith(
          a.endpoint,
          a.store.paired['b']!.copyWith(addresses: ['$address']),
        ),
        throwsA(isA<SyncException>()),
      );
    });

    test('a cut in the middle of a chunk loses nothing', () async {
      final (a, b) = await pairedDevices();
      a.store.write(1200);
      // Frame 3 is the second chunk.
      await expectLater(
        _syncThrough(a, b, (index, frame) => index == 3 ? null : [frame]),
        failsWith(SyncProblem.connectionLost),
      );
      await b.listener.stop();
      expect(b.store.ops, hasLength(500), reason: 'whole chunks only');
      expect(b.store.afterMerges, 0, reason: 'more is to come');

      await b.listener.start();
      final report = await syncWith(
        a.endpoint,
        a.store.paired['b']!,
        found: [b.address],
      );
      expect(report.sent, 700);
      expect(b.store.ops, hasLength(1200));
      expect(b.store.afterMerges, 1);
    });

    test('a silent caller costs the listener a timeout', () async {
      final (a, b) = await pairedDevices(callerTimeouts: const SyncTimeouts());
      a.store.write(1);
      final problem = b.listener.incoming.firstWhere(
        (e) => e is IncomingFailed,
      );
      await expectLater(
        _syncThrough(a, b, (index, frame) => [if (index < 2) frame]),
        failsWith(SyncProblem.connectionLost),
      );
      expect((await problem as IncomingFailed).problem, SyncProblem.timeout);
    });

    test('a silent listener costs the caller a timeout', () async {
      final (a, b) = await pairedDevices(
        listenerTimeouts: const SyncTimeouts(),
      );
      a.store.write(1);
      final release = Completer<void>();
      b.store.onMerge = () => release.future;
      await expectLater(_sync(a, b), failsWith(SyncProblem.timeout));
      release.complete();
    });
  });

  group('a paired device that breaks the rules', () {
    Future<void> check(
      Future<void> Function(SecureChannel) misbehave,
      SyncProblem expected,
    ) async {
      final (a, b) = await pairedDevices();
      final problem = b.listener.incoming.firstWhere(
        (e) => e is IncomingFailed,
      );
      final channel = await _rogue(a, b);
      await greet(a.endpoint, channel, vector: const {});
      await misbehave(channel);
      expect((await problem as IncomingFailed).problem, expected);
      expect(b.store.ops, isEmpty);
      channel.wire.abort(const SyncException(SyncProblem.cancelled));
    }

    List<Object?> op(int millis) => [
      Hlc(millis, 0, 'a').pack(),
      ...['batch', 'accounts', 'row', 'name', '1'],
    ];

    test('operations out of order are refused', () async {
      await check(
        (channel) => channel.send({
          't': 'ops',
          'ops': [op(2), op(1)],
          'left': 0,
        }),
        SyncProblem.protocol,
      );
    });

    test('a malformed operation is refused', () async {
      await check(
        (channel) => channel.send({
          't': 'ops',
          'ops': [
            ['not-a-clock', ...op(1).skip(1)],
          ],
          'left': 0,
        }),
        SyncProblem.protocol,
      );
    });

    test('chunks that bring nothing do not keep it connected', () async {
      await check(
        (channel) =>
            channel.send({'t': 'ops', 'ops': const <Object>[], 'left': 0}),
        SyncProblem.protocol,
      );
    });

    test('a clock that leaves this device no room is refused', () async {
      for (final millis in [0x800000000000, 0xffffffffffff]) {
        await check(
          (channel) => channel.send({
            't': 'ops',
            'ops': [op(millis)],
            'left': 0,
          }),
          SyncProblem.protocol,
        );
      }
    });

    test('a message that inflates without end is refused', () async {
      await check((channel) async {
        await channel.send({
          't': 'ops',
          'ops': const <Object>[],
          'left': 0,
          'pad': '0' * (20 * 1024 * 1024),
        }, compress: true);
      }, SyncProblem.protocol);
    });
  });

  test('a budget that cannot be written stops both sides', () async {
    final (a, b) = await pairedDevices();
    a.store.write(1);
    b.store.onMerge = () async => throw const FileSystemException('disk full');
    final problem = b.listener.incoming.firstWhere((e) => e is IncomingFailed);
    await expectLater(_sync(a, b), failsWith(SyncProblem.peerFailed));
    expect((await problem as IncomingFailed).problem, SyncProblem.storeFailed);
  });

  test('a cancelled exchange stops at once', () async {
    final (a, b) = await pairedDevices();
    a.store.write(1);
    final merging = Completer<void>();
    final release = Completer<void>();
    b.store.onMerge = () {
      merging.complete();
      return release.future;
    };
    final cancel = SyncCancel();
    final result = syncWith(a.endpoint, a.store.paired['b']!, cancel: cancel);
    final check = expectLater(result, failsWith(SyncProblem.cancelled));
    await merging.future;
    cancel.cancel();
    await check;
    release.complete();
    await expectLater(
      syncWith(a.endpoint, a.store.paired['b']!, cancel: cancel),
      failsWith(SyncProblem.cancelled),
    );
  });

  test('a device removed during an exchange stays removed', () async {
    final (a, b) = await pairedDevices();
    a.store.write(1);
    b.store.onMerge = () => b.store.removeDevice('a');
    await _sync(a, b);
    await b.listener.stop();
    expect(b.store.paired, isEmpty);
  });

  test('dropping a device cuts its exchange', () async {
    final (a, b) = await pairedDevices();
    a.store.write(1);
    b.store.onMerge = () async => b.listener.drop('a');
    await expectLater(_sync(a, b), failsWith(SyncProblem.connectionLost));
  });

  test('both devices may call each other at the same time', () async {
    final (a, b) = await pairedDevices();
    a.store.write(700);
    b.store.write(700);
    await Future.wait([_sync(a, b), _sync(b, a)]);
    expect(a.store.ops, hasLength(1400));
    expect(b.store.ops, hasLength(1400));
  });

  group('the dialler', () {
    test('goes on to the next address', () async {
      final (a, b) = await pairedDevices();
      final closed = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final closedPort = closed.port;
      await closed.close();
      final silent = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(silent.close);
      silent.listen((socket) => addTearDown(socket.destroy));

      final report = await syncWith(
        a.endpoint,
        a.store.paired['b']!,
        found: [
          SyncAddress('127.0.0.1', closedPort),
          SyncAddress('127.0.0.1', silent.port),
          // This very device, which does not know itself.
          a.address,
        ],
      );
      expect(report.device.addresses.first, '${b.address}');
    });

    test('says when nobody answers', () async {
      final (a, b) = await pairedDevices();
      await b.listener.stop();
      await expectLater(_sync(a, b), failsWith(SyncProblem.unreachable));
      await expectLater(
        syncWith(
          a.endpoint,
          a.store.paired['b']!.copyWith(addresses: const []),
        ),
        failsWith(SyncProblem.unreachable),
      );
    });

    test('can be cancelled while it waits', () async {
      final (a, _) = await pairedDevices();
      final silent = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(silent.close);
      final reached = Completer<Socket>();
      silent.listen(reached.complete);
      final cancel = SyncCancel();
      final check = expectLater(
        syncWith(
          a.endpoint,
          a.store.paired['b']!,
          found: [SyncAddress('127.0.0.1', silent.port)],
          cancel: cancel,
        ),
        failsWith(SyncProblem.cancelled),
      );
      final socket = await reached.future;
      cancel.cancel();
      await check;
      expect(
        await RawPeer(socket).closesWithin(const Duration(seconds: 1)),
        isTrue,
      );
    });
  });
}
