import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/sync/address.dart';
import 'package:pecule/sync/dialler.dart';
import 'package:pecule/sync/endpoint.dart';
import 'package:pecule/sync/exchange.dart';
import 'package:pecule/sync/hello.dart';
import 'package:pecule/sync/invite.dart';
import 'package:pecule/sync/pairing.dart';
import 'package:pecule/sync/problem.dart';
import 'package:pecule/sync/wire.dart';

import 'support.dart';

typedef _WayIn = Future<PairingJoin> Function(
  TestDevice host,
  PairingOffer offer,
  SyncEndpoint joiner,
);

final _waysIn = <String, _WayIn>{
  'the QR code': (host, offer, joiner) async => PairingJoin.scanned(
    joiner,
    PairingInvite.parse('${await offer.invite([host.address])}'),
  ),
  'the typed code': (host, offer, joiner) async =>
      PairingJoin.typed(joiner, host.address, offer.codeText),
  'discovery': (host, offer, joiner) async =>
      PairingJoin.found(joiner, host.address),
};

/// A host with a budget and a new device, about to pair.
Future<(TestDevice, PairingOffer, TestDevice)> _setting({
  int attempts = 5,
  Duration? lifetime,
}) async {
  final host = TestDevice('host');
  host.store.write(3);
  final offer = await host.offer(attempts: attempts, lifetime: lifetime);
  return (host, offer, TestDevice('joiner'));
}

Matcher _failed(SyncProblem problem) =>
    isA<PairingFailed>().having((s) => s.problem, 'problem', problem);

Matcher _waitingAfter(SyncProblem problem) =>
    isA<PairingWaiting>().having((s) => s.lastProblem, 'lastProblem', problem);

/// The user finds the codes alike, and says so on both devices.
Future<void> _agree(PairingOffer offer, PairingJoin join) async {
  offer.accept(await reaches<PairingCompare>(offer));
  await reaches<PairingCompare>(join);
  join.confirm();
}

Future<PairingState> _end(Pairing pairing) =>
    pairing.finished.timeout(const Duration(seconds: 10));

void main() {
  _waysIn.forEach((name, wayIn) {
    test('pairs by $name, and hands the budget over', () async {
      final (host, offer, joiner) = await _setting();
      await joiner.listener.start();
      final hostStates = offer.states.toList();
      final join = await wayIn(host, offer, joiner.endpoint);
      final joinStates = join.states.toList();

      final shown = await reaches<PairingCompare>(offer);
      final mirrored = await reaches<PairingCompare>(join);
      expect(shown.code, matches(r'^\d{6}$'));
      expect(mirrored.code, shown.code);
      expect((shown.device.id, mirrored.device.id), ('joiner', 'host'));
      expect(host.store.paired, isEmpty);
      expect(joiner.store.paired, isEmpty);

      expect(shown.asked, isTrue);
      expect(mirrored.asked, name != 'the QR code');
      if (mirrored.asked) {
        offer.accept(shown);
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(offer.state, isA<PairingCompare>());
        expect(joiner.store.paired, isEmpty, reason: 'its user has a say');
        join.confirm();
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(joiner.store.paired, isEmpty, reason: 'the host has one too');
        offer.accept(shown);
      }
      final hostEnd = await _end(offer) as PairingDone;
      final joinEnd = await _end(join) as PairingDone;

      expect((hostEnd.syncProblem, joinEnd.syncProblem), (null, null));
      expect(joinEnd.report!.received, 3);
      expect(joiner.store.ops.keys, host.store.ops.keys);
      final ofJoiner = host.store.paired['joiner']!;
      final ofHost = joiner.store.paired['host']!;
      expect(hostEnd.device, same(ofJoiner));
      expect(joinEnd.device, same(ofHost));
      expect(ofJoiner.key, ofHost.key);
      expect(ofJoiner.key, hasLength(32));
      expect(ofHost.addresses, ['${host.address}']);
      expect(ofJoiner.addresses, ['${joiner.address}']);
      expect(offer.isOpen, isFalse);

      Type kind(PairingState state) => state.runtimeType;
      for (final states in [await hostStates, await joinStates]) {
        expect(states.map(kind).toSet().toList(), [
          PairingWaiting,
          PairingCompare,
          PairingAccepted,
          PairingDone,
        ]);
      }

      // And the key they share works.
      host.store.write(1);
      await syncWith(joiner.endpoint, ofHost);
      expect(joiner.store.ops, hasLength(4));
    });
  });

  test('the user refuses, and the offer waits for another device', () async {
    final (host, offer, joiner) = await _setting();
    final join = PairingJoin.found(joiner.endpoint, host.address);
    final first = await reaches<PairingCompare>(offer);
    offer.refuse();
    expect(await _end(join), isA<PairingRefused>());
    await offer.states.firstWhere((s) => s is PairingWaiting);
    expect(offer.state, _waitingAfter(SyncProblem.refused));
    expect(offer.attemptsLeft, 4);
    expect(host.store.paired, isEmpty);
    expect(joiner.store.paired, isEmpty);

    final again = PairingJoin.found(joiner.endpoint, host.address);
    final second = await reaches<PairingCompare>(offer);
    expect(second.code, isNot(first.code));
    offer.accept(first);
    expect((offer.state as PairingCompare).asked, isTrue);
    await _agree(offer, again);
    expect(await _end(again), isA<PairingDone>());
  });

  test('five wrong codes close the offer', () async {
    final (host, offer, joiner) = await _setting();
    final wrong = offer.code == '00000000' ? '1' : '00000000';
    for (var left = 4; left >= 0; left--) {
      final join = PairingJoin.typed(joiner.endpoint, host.address, wrong);
      expect(
        await _end(join),
        _failed(left > 0 ? SyncProblem.wrongCode : SyncProblem.tooManyAttempts),
      );
      expect(offer.attemptsLeft, left);
      if (left > 0) {
        expect(offer.state, _waitingAfter(SyncProblem.wrongCode));
      }
    }
    expect(offer.state, _failed(SyncProblem.tooManyAttempts));

    final right = PairingJoin.typed(joiner.endpoint, host.address, offer.code);
    expect(await _end(right), _failed(SyncProblem.noOffer));
    expect(host.store.paired, isEmpty);
  });

  test('guessing in parallel gives no more attempts', () async {
    final (host, offer, _) = await _setting();
    final problems = await Future.wait([
      for (var i = 0; i < 12; i++)
        dial(
              [host.address],
              prelude: const Prelude(PreludeMode.qr),
              psk: List.filled(32, i),
              timeouts: quick,
            )
            .then<SyncProblem?>((_) => null)
            .onError<SyncException>((error, _) => error.problem),
    ]);
    int count(SyncProblem problem) =>
        problems.where((p) => p == problem).length;
    expect(count(SyncProblem.wrongCode), 4);
    expect(count(SyncProblem.tooManyAttempts), 1);
    expect(count(SyncProblem.noOffer), 7);
    expect(offer.isOpen, isFalse);
  });

  test('noise from the network is no attempt', () async {
    final (host, offer, _) = await _setting();
    for (final bytes in [
      [1, 2, 3, 4, 5],
      [...'PCL1'.codeUnits, 2, 0, 3, 1, 2, 3],
      [...'PCL1'.codeUnits, 1, 0xff, 0xff],
    ]) {
      final peer = await RawPeer.connect(host.address);
      peer.socket.add(bytes);
      expect(await peer.closesWithin(const Duration(seconds: 2)), isTrue);
    }
    expect(offer.attemptsLeft, 5);
    expect(offer.state, isA<PairingWaiting>());
  });

  test('without an open dialog every pairing is refused', () async {
    final host = TestDevice('host');
    final joiner = TestDevice('joiner');
    await host.listener.start();
    final early = PairingJoin.found(joiner.endpoint, host.address);
    expect(await _end(early), _failed(SyncProblem.noOffer));

    final offer = await host.offer();
    await offer.close();
    expect(offer.state, _failed(SyncProblem.cancelled));
    final late = PairingJoin.typed(joiner.endpoint, host.address, offer.code);
    expect(await _end(late), _failed(SyncProblem.noOffer));
  });

  test('one device at a time, and one in all', () async {
    final (host, offer, joiner) = await _setting();
    final third = TestDevice('third');
    final join = PairingJoin.found(joiner.endpoint, host.address);
    await reaches<PairingCompare>(offer);
    expect(
      await _end(PairingJoin.found(third.endpoint, host.address)),
      _failed(SyncProblem.busy),
    );
    expect(offer.state, isA<PairingCompare>());
    await _agree(offer, join);
    expect(await _end(join), isA<PairingDone>());
    expect(
      await _end(PairingJoin.typed(third.endpoint, host.address, offer.code)),
      _failed(SyncProblem.noOffer),
    );
  });

  test('the joining device gives up while the codes show', () async {
    final (host, offer, joiner) = await _setting();
    final join = PairingJoin.found(joiner.endpoint, host.address);
    await reaches<PairingCompare>(join);
    final shown = await reaches<PairingCompare>(offer);
    await join.cancel();
    expect(join.state, _failed(SyncProblem.cancelled));
    await offer.states.firstWhere((s) => s is PairingWaiting);
    expect(offer.state, _waitingAfter(SyncProblem.peerCancelled));
    // Too late: nobody is there to accept.
    offer.accept(shown);
    expect(host.store.paired, isEmpty);
  });

  test('another device cannot take the place of the one compared', () async {
    final (host, offer, joiner) = await _setting();
    // Carries the genuine connection, untouched, until it cuts it.
    final sockets = <Socket>[];
    final relay = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(relay.close);
    relay.listen((near) async {
      final far = await Socket.connect('127.0.0.1', host.listener.port!);
      sockets.addAll([near, far]);
      for (final (from, to) in [(near, far), (far, near)]) {
        from.done.ignore();
        from.listen(to.add, onError: (_) {});
      }
    });
    final join = PairingJoin.found(
      joiner.endpoint,
      SyncAddress('127.0.0.1', relay.port),
    );
    final shown = await reaches<PairingCompare>(offer);
    expect((await reaches<PairingCompare>(join)).code, shown.code);

    for (final socket in sockets) {
      socket.destroy();
    }
    await offer.states.firstWhere((s) => s is PairingWaiting);
    expect((offer.state as PairingWaiting).held, isTrue);
    final other = TestDevice('other', name: joiner.store.name);
    expect(
      await _end(PairingJoin.found(other.endpoint, host.address)),
      _failed(SyncProblem.busy),
    );
    offer.accept(shown);
    expect((offer.state as PairingWaiting).held, isTrue);

    // Neither do wrong codes let it in.
    expect(
      await _end(PairingJoin.typed(other.endpoint, host.address, '1')),
      _failed(SyncProblem.busy),
    );
    offer.reopen();
    final again = PairingJoin.found(joiner.endpoint, host.address);
    await _agree(offer, again);
    expect(await _end(again), isA<PairingDone>());
    expect(host.store.paired.keys, ['joiner']);
  });

  test('nor by claiming that it was refused', () async {
    final (host, offer, _) = await _setting();
    final dialled = await dial(
      [host.address],
      prelude: const Prelude(PreludeMode.discovery),
      psk: discoveryPsk,
      timeouts: quick,
    );
    final channel = dialled.channel;
    await greet(SyncEndpoint(store: FakeStore('rogue')), channel);
    await channel.receive('commit');
    await channel.send({
      't': 'nonce',
      'nonce': base64.encode(List.filled(32, 1)),
    });
    await reaches<PairingCompare>(offer);
    await channel.close(SyncProblem.refused);
    await offer.states.firstWhere((s) => s is PairingWaiting);
    expect((offer.state as PairingWaiting).held, isTrue);
  });

  test('the host closes its dialog while the codes show', () async {
    final (host, offer, joiner) = await _setting();
    final join = PairingJoin.found(joiner.endpoint, host.address);
    await reaches<PairingCompare>(join);
    await reaches<PairingCompare>(offer);
    await offer.close();
    expect(offer.state, _failed(SyncProblem.cancelled));
    expect(await _end(join), _failed(SyncProblem.peerCancelled));
  });

  test('a joining device can give up before anyone answers', () async {
    final silent = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(silent.close);
    final reached = Completer<Socket>();
    silent.listen(reached.complete);
    final joiner = TestDevice('joiner');
    final join = PairingJoin.found(
      joiner.endpoint,
      SyncAddress('127.0.0.1', silent.port),
    );
    final socket = await reached.future;
    await join.cancel();
    expect(join.state, _failed(SyncProblem.cancelled));
    expect(
      await RawPeer(socket).closesWithin(const Duration(milliseconds: 300)),
      isTrue,
    );
  });

  test('stopping the listener frees the offer, at no cost', () async {
    final (host, offer, joiner) = await _setting();
    final join = PairingJoin.found(joiner.endpoint, host.address);
    await reaches<PairingCompare>(offer);
    await host.listener.stop();
    expect(await _end(join), _failed(SyncProblem.connectionLost));
    expect(offer.state, isA<PairingWaiting>());
    expect(offer.attemptsLeft, 5);
  });

  test('a device that holds a budget does not join', () async {
    final (host, offer, joiner) = await _setting();
    joiner.store.write(1);
    final join = PairingJoin.found(joiner.endpoint, host.address);
    expect(await _end(join), _failed(SyncProblem.notEmpty));
    expect(offer.attemptsLeft, 5, reason: 'it never called');
  });

  test('nor one that starts a budget while the codes show', () async {
    final (host, offer, joiner) = await _setting();
    final join = PairingJoin.found(joiner.endpoint, host.address);
    await reaches<PairingCompare>(offer);
    joiner.store.write(1);
    await _agree(offer, join);
    expect(await _end(join), _failed(SyncProblem.notEmpty));
    await offer.states.firstWhere((s) => s is PairingWaiting);
    expect(offer.state, _waitingAfter(SyncProblem.peerNotEmpty));
    expect(host.store.paired, isEmpty);
    expect(joiner.store.paired, isEmpty);
    expect(joiner.store.ops, hasLength(1));
  });

  test('an older app is told apart on both sides', () async {
    final (host, offer, joiner) = await _setting();
    joiner.store.schemaVersion = 12;
    final join = PairingJoin.found(joiner.endpoint, host.address);
    expect(await _end(join), _failed(SyncProblem.localOutdated));
    await offer.states.firstWhere(
      (s) => s is PairingWaiting && s.lastProblem != null,
    );
    expect(offer.state, _waitingAfter(SyncProblem.peerOutdated));
  });

  test('an offer expires, but lets the pairing under way end', () async {
    final (_, forgotten, _) = await _setting(
      lifetime: const Duration(milliseconds: 50),
    );
    expect(await _end(forgotten), _failed(SyncProblem.offerExpired));

    final (host, offer, joiner) = await _setting(
      lifetime: const Duration(milliseconds: 500),
    );
    final join = PairingJoin.found(joiner.endpoint, host.address);
    await reaches<PairingCompare>(offer);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    expect(offer.isOpen, isTrue);
    await _agree(offer, join);
    expect(await _end(join), isA<PairingDone>());
  });

  test('a host that cannot save the device pairs with nobody', () async {
    final (host, offer, joiner) = await _setting();
    host.store.onSave = (_) async => throw const FileSystemException('full');
    final join = PairingJoin.found(joiner.endpoint, host.address);
    await _agree(offer, join);
    expect(await _end(offer), _failed(SyncProblem.storeFailed));
    expect(await _end(join), _failed(SyncProblem.peerFailed));
    expect(joiner.store.paired, isEmpty);
  });

  test('a failed first exchange leaves the devices paired', () async {
    final (host, offer, joiner) = await _setting();
    joiner.store.onMerge = () async => throw const FileSystemException('full');
    final join = PairingJoin.found(joiner.endpoint, host.address);
    await _agree(offer, join);
    final hostEnd = await _end(offer) as PairingDone;
    final joinEnd = await _end(join) as PairingDone;
    expect(hostEnd.syncProblem, SyncProblem.peerFailed);
    expect(joinEnd.syncProblem, SyncProblem.storeFailed);
    expect(host.store.paired, contains('joiner'));
    expect(joiner.store.paired, contains('host'));
  });

  test('the code depends on the handshake and on both nonces', () {
    List<int> filled(int byte) => List.filled(32, byte);
    final codes = {
      comparisonCode(filled(1), filled(2), filled(3)),
      comparisonCode(filled(4), filled(2), filled(3)),
      comparisonCode(filled(1), filled(4), filled(3)),
      comparisonCode(filled(1), filled(2), filled(4)),
      comparisonCode(filled(1), filled(3), filled(2)),
    };
    expect(codes, hasLength(5));
    expect(codes, everyElement(matches(r'^\d{6}$')));
  });

  group('someone in the middle on the discovery route', () {
    /// Answers the joining device in place of the host, and calls the host
    /// in place of the joining device.
    Future<SyncAddress> intercept(
      TestDevice host,
      Future<void> Function(SecureChannel toJoiner, SecureChannel toHost) run,
    ) async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(server.close);
      server.listen((socket) async {
        final wire = WireConnection(socket, quick);
        try {
          final prelude = await Prelude.read(wire, quick.handshake);
          final toJoiner = await acceptChannel(wire, prelude, discoveryPsk);
          final dialled = await dial(
            [host.address],
            prelude: prelude,
            psk: discoveryPsk,
            timeouts: quick,
          );
          final toHost = dialled.channel;
          await toHost.send(await toJoiner.receive('hello'));
          await toJoiner.send(await toHost.receive('hello'));
          await run(toJoiner, toHost);
        } on SyncException {
          // Found out.
        }
      });
      return SyncAddress('127.0.0.1', server.port);
    }

    test('gets two codes that differ', () async {
      final (host, offer, joiner) = await _setting();
      final address = await intercept(host, (toJoiner, toHost) async {
        final nonce = Uint8List.fromList(List.filled(32, 7));
        await toJoiner.send({
          't': 'commit',
          'hash': base64.encode(commitment(toJoiner.handshakeHash, nonce)),
        });
        await toHost.receive('commit');
        await toHost.send(await toJoiner.receive('nonce'));
        await toHost.receive('reveal');
        await toJoiner.send({'t': 'reveal', 'nonce': base64.encode(nonce)});
        await toHost.receive('accept', timeout: quick.decision);
      });
      final join = PairingJoin.found(joiner.endpoint, address);
      final onHost = await reaches<PairingCompare>(offer);
      final onJoiner = await reaches<PairingCompare>(join);
      expect(
        onHost.device.name,
        onJoiner.device.name.replaceAll('host', 'joiner'),
      );
      expect(onHost.code, isNot(onJoiner.code));
      offer.refuse();
      await join.cancel();
      expect(host.store.paired, isEmpty);
      expect(joiner.store.paired, isEmpty);
    });

    test('cannot pass the commitment of the host on', () async {
      final (host, _, joiner) = await _setting();
      final address = await intercept(host, (toJoiner, toHost) async {
        await toJoiner.send(await toHost.receive('commit'));
        await toHost.send(await toJoiner.receive('nonce'));
        await toJoiner.send(await toHost.receive('reveal'));
      });
      final join = PairingJoin.found(joiner.endpoint, address);
      expect(await _end(join), _failed(SyncProblem.tampered));
    });
  });

  group('a host that breaks the rules', () {
    Future<PairingState> joinWith(
      TestDevice joiner,
      Future<void> Function(SyncEndpoint endpoint, SecureChannel channel) run, {
      bool confirms = true,
    }) async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(server.close);
      server.listen((socket) async {
        final wire = WireConnection(socket, quick);
        try {
          final prelude = await Prelude.read(wire, quick.handshake);
          final channel = await acceptChannel(wire, prelude, discoveryPsk);
          final endpoint = SyncEndpoint(store: FakeStore('rogue'));
          await greet(endpoint, channel);
          await run(endpoint, channel);
        } on SyncException {
          // The joining device left.
        }
        wire.abort(const SyncException(SyncProblem.cancelled));
      });
      final join = PairingJoin.found(
        joiner.endpoint,
        SyncAddress('127.0.0.1', server.port),
      );
      if (confirms) {
        reaches<PairingCompare>(join).then((_) => join.confirm()).ignore();
      }
      return _end(join);
    }

    Future<void> agree(SecureChannel channel, {int reveals = 1}) async {
      await channel.send({
        't': 'commit',
        'hash': base64.encode(
          commitment(channel.handshakeHash, List.filled(32, 1)),
        ),
      });
      await channel.receive('nonce');
      await channel.send({
        't': 'reveal',
        'nonce': base64.encode(List.filled(32, reveals)),
      });
    }

    test('by revealing another nonce than it committed to', () async {
      final end = await joinWith(
        TestDevice('joiner'),
        (_, channel) => agree(channel, reveals: 2),
      );
      expect(end, _failed(SyncProblem.tampered));
    });

    test('by accepting before the user of the other said a word', () async {
      final joiner = TestDevice('joiner');
      final end = await joinWith(joiner, confirms: false, (_, channel) async {
        await agree(channel);
        await channel.send({
          't': 'accept',
          'key': base64.encode(List.filled(32, 3)),
        });
        await channel.receive('saved');
      });
      expect(end, _failed(SyncProblem.protocol));
      expect(joiner.store.paired, isEmpty);
    });

    test('by leaving before it confirms: nothing stays saved', () async {
      final joiner = TestDevice('joiner');
      var saves = 0;
      joiner.store.onSave = (_) async => saves++;
      final end = await joinWith(joiner, (_, channel) async {
        await agree(channel);
        await channel.receive('confirm');
        await channel.send({
          't': 'accept',
          'key': base64.encode(List.filled(32, 3)),
        });
        await channel.receive('saved');
      });
      expect(end, _failed(SyncProblem.connectionLost));
      expect(saves, 1);
      expect(joiner.store.paired, isEmpty);
    });

    test('by sending a key of the wrong size', () async {
      final joiner = TestDevice('joiner');
      final end = await joinWith(joiner, (_, channel) async {
        await agree(channel);
        await channel.receive('confirm');
        await channel.send({'t': 'accept', 'key': 'AAAA'});
        await channel.receive('saved');
      });
      expect(end, _failed(SyncProblem.protocol));
      expect(joiner.store.paired, isEmpty);
    });
  });

  test('a device that proves nothing cannot write', () async {
    final (host, _, _) = await _setting();
    final dialled = await dial(
      [host.address],
      prelude: const Prelude(PreludeMode.discovery),
      psk: discoveryPsk,
      timeouts: quick,
    );
    final rogue = SyncEndpoint(store: FakeStore('rogue')..write(1));
    await greet(rogue, dialled.channel);
    await dialled.channel.receive('commit');
    await dialled.channel.send({
      't': 'ops',
      'ops': [encodeOp((rogue.store as FakeStore).ops.values.first)],
      'left': 0,
    });
    await expectLater(
      dialled.channel.receive('merged'),
      failsWith(SyncProblem.protocol),
    );
    expect(host.store.merges, isEmpty);
    expect(host.store.paired, isEmpty);
  });
}
