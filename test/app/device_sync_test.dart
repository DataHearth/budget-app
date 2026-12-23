import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/app/device_sync.dart';
import 'package:pecule/budget/schedule.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/sync/address.dart';
import 'package:pecule/sync/pairing.dart';
import 'package:pecule/sync/problem.dart';

import 'devices.dart';

Future<TestApp> _withBudget(LocalNetwork network, {SyncPace? pace}) async {
  final app = await TestApp.open(network, 'Ordinateur', pace: pace ?? testPace);
  await (await app.repo).createAccount(
    'Courant',
    kind: 'checking',
    balance: 50000,
  );
  return app;
}

Future<void> _agree(TestApp host, TestApp joiner) async {
  final asked = await host.until((s) => s.hosting?.state is PairingCompare);
  host.sync.acceptPairing(asked.hosting!.state as PairingCompare);
  await joiner.until((s) => s.joining is PairingCompare);
  joiner.sync.confirmJoin();
}

void main() {
  late LocalNetwork network;
  late TestApp a, b;

  setUp(() async {
    network = LocalNetwork();
    a = await _withBudget(network);
    b = await TestApp.open(network, 'Téléphone');
  });

  test('a device on its own stays off the network', () async {
    await a.sync.catchUp();
    await a.spend('Marché');
    await a.sync.syncNow();
    expect(a.discovery.starts, 0);
    expect(a.state.devices, isEmpty);
    expect(a.state.running, isFalse);
  });

  group('pairing', () {
    test('brings the budget over, and the setup counts as done', () async {
      await a.spend('Marché');
      expect(await (await b.repo).needsSetup(), isTrue);
      await pairDevices(a, b);

      await expectSameBudget([a, b]);
      expect(await (await b.repo).needsSetup(), isFalse);
      final phone = a.state.devices.single, computer = b.state.devices.single;
      expect(
        (phone.info.name, computer.info.name),
        ('Téléphone', 'Ordinateur'),
      );
      for (final other in [phone, computer]) {
        expect(other.inSight, isTrue);
        expect(other.lastSync, isNotNull);
        expect(other.device.addresses, hasLength(1));
        expect(other.problem, isNull);
      }
    });

    test('works from the list of the devices in sight', () async {
      await b.sync.look();
      expect(b.discovery.shown, isNull, reason: 'it has nothing to offer');
      await a.sync.host();
      final found = await b.until((s) => s.joinable.isNotEmpty);
      expect(found.joinable.single.info.name, 'Ordinateur');
      await b.sync.joinFound(found.joinable.single);
      await _agree(a, b);
      await b.until((s) => s.joining is PairingDone);
      await b.until((s) => s.joinable.isEmpty);
      await expectSameBudget([a, b]);
    });

    test('works from the address and the code', () async {
      await a.sync.host();
      final hosting = a.state.hosting!;
      await b.sync.joinTyped(
        SyncAddress.tryParse('${hosting.addresses!.single}')!,
        hosting.code,
      );
      await _agree(a, b);
      await b.until((s) => s.joining is PairingDone);
      await expectSameBudget([a, b]);
    });

    test('closes the network again when it comes to nothing', () async {
      await a.sync.host();
      final hosting = a.state.hosting!;
      await b.sync.joinScanned(hosting.invite!);
      await a.until((s) => s.hosting?.state is PairingCompare);
      a.sync.refusePairing();
      await b.until((s) => s.joining is PairingRefused);
      final waiting = await a.until((s) => s.hosting?.state is PairingWaiting);
      expect(waiting.hosting!.attemptsLeft, 4);
      await b.sync.stopLooking();
      await a.sync.stopHosting();
      expect((a.state.hosting, b.state.joining), (null, null));
      expect((a.discovery.isLooking, b.discovery.isLooking), (false, false));
      await expectLater(
        Socket.connect('127.0.0.1', hosting.addresses!.single.port),
        throwsA(isA<SocketException>()),
      );
      expect(await (await b.repo).needsSetup(), isTrue);
    });

    test('a join given up before it starts never does', () async {
      await a.sync.host();
      final offer = await a.until((s) => s.hosting?.invite != null);
      await b.sync.look();
      final joining = b.sync.joinScanned(offer.hosting!.invite!);
      expect(b.state.joining, isA<PairingWaiting>());
      await b.sync.stopLooking();
      await joining;
      expect(b.state.joining, isNull);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(b.state.joining, isNull);
      expect(a.state.hosting!.state, isA<PairingWaiting>());
      expect(b.discovery.isLooking, isFalse);
    });

    test('says that what was scanned is no pairing code', () async {
      await b.sync.joinScanned('https://example.org');
      expect(
        (b.state.joining! as PairingFailed).problem,
        SyncProblem.badInvite,
      );
      expect(b.discovery.starts, 0);
    });
  });

  group('paired devices', () {
    setUp(() => pairDevices(a, b));

    test('send what is written, both ways, then stay quiet', () async {
      await a.spend('Marché');
      await b.receives('Marché');
      await b.spend('Boulanger');
      await a.receives('Boulanger');
      await settled([a, b]);
      await expectSameBudget([a, b]);

      final before = (a.exchanges, b.exchanges);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect((a.exchanges, b.exchanges), before);
    });

    test('agree after edits made on both at once', () async {
      await a.spend('Marché');
      await b.receives('Marché');
      await settled([a, b]);
      await a.sync.setAuto(false);
      await b.sync.setAuto(false);
      await a.edit('Marché', amount: -1111);
      await a.spend('Tabac');
      await b.edit('Marché', amount: -2222);
      await b.spend('Fleuriste');
      await a.until((s) => s.devices.single.waiting > 0);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(await b.transactions(), hasLength(3), reason: 'auto sync is off');

      await b.sync.syncNow();
      await settled([a, b]);
      await expectSameBudget([a, b]);
      final rows = await a.transactions();
      expect(rows, hasLength(4));
      expect(rows.singleWhere((t) => t.payee == 'Marché').amount, -2222);
    });

    test('catch up when one comes back', () async {
      await b.sync.pause();
      await a.until((s) => !s.devices.single.inSight || s.nearby.isEmpty);
      await a.spend('Marché');
      await b.spend('Boulanger');
      final alone = await a.until(
        (s) => s.devices.single.waiting > 0 && !s.running,
      );
      expect(alone.devices.single.problem, isNull);
      await a.sync.syncNow();
      expect(a.state.problem, SyncProblem.unreachable);
      expect(a.state.devices.single.inSight, isFalse);

      await b.sync.catchUp();
      await settled([a, b]);
      await expectSameBudget([a, b]);
      await a.until((s) => s.problem == null && s.devices.single.inSight);
    });

    test('are waited for before what fell due is entered', () async {
      final account = (await a.transactions()).first.accountId!;
      await (await a.repo).saveScheduled(
        TransactionInput(
          accountId: account,
          date: '2026-12-05',
          amount: -700,
          payee: 'Loyer',
        ),
        every: Repeat.month,
        today: DateTime(2026, 12, 1),
      );
      await b.until((s) => s.devices.single.lastSync != null);
      await b.db
          .select(b.db.scheduledTransactions)
          .watch()
          .firstWhere((rows) => rows.isNotEmpty);
      await settled([a, b]);
      final before = b;
      await b.close(keep: true);

      await (await a.repo).enterDue(DateTime(2026, 12, 6));
      await a.edit('Loyer', amount: -750);
      b = await TestApp.open(network, 'Téléphone', again: before);
      await b.sync.catchUp();
      expect(await (await b.repo).enterDue(DateTime(2026, 12, 6)), 0);
      final rent = (await b.transactions()).where((t) => t.payee == 'Loyer');
      expect(rent.single.amount, -750);
    });

    test('are left alone when the app was never away', () async {
      await b.sync.catchUp();
      final before = b.exchanges;
      await b.sync.catchUp();
      expect(b.exchanges, before);
      await b.sync.pause();
      await b.sync.catchUp();
      expect(b.exchanges, before + 1);
    });

    test('are not waited for long', () async {
      await a.sync.pause();
      await b.spend('Marché');
      final watch = Stopwatch()..start();
      await b.sync.catchUp();
      expect(watch.elapsed, lessThan(testPace.launch * 2));
      expect(b.state.devices.single.problem, isNull);
    });

    test('stop when one is removed', () async {
      await a.sync.remove(a.state.devices.single.info.id);
      expect(a.state.devices, isEmpty);
      expect(a.discovery.isLooking, isFalse);
      await a.spend('Marché');

      await b.sync.syncNow();
      expect(b.state.problem, SyncProblem.unreachable);
      // Listening again for another device, it turns the removed one away.
      await a.sync.host();
      await b.until((s) => s.joinable.isNotEmpty);
      await b.sync.syncNow();
      expect(b.state.devices.single.problem, SyncProblem.unknownDevice);
      expect(await b.transactions(), hasLength(1));
      await b.sync.remove(b.state.devices.single.info.id);
      expect(b.state.devices, isEmpty);
      expect(b.discovery.isLooking, isFalse);
    });

    test('pair again after one erased its budget', () async {
      await a.spend('Marché');
      await b.receives('Marché');
      final old = b.state.self!.id;
      await b.sync.erase();
      expect(b.state.devices, isEmpty);
      expect(b.discovery.isLooking, isFalse);
      expect(b.state.self!.id, isNot(old));
      expect(await (await b.repo).needsSetup(), isTrue);
      expect(await a.transactions(), hasLength(2));

      await a.sync.remove(old);
      await pairDevices(a, b);
      await expectSameBudget([a, b]);
      expect(await b.transactions(), hasLength(2));
      await b.spend('Boulanger');
      await a.receives('Boulanger');
    });

    test('learn a new name, and hide on demand', () async {
      await b.sync.rename('  Ma tablette ');
      expect(b.state.self!.name, 'Ma tablette');
      expect(b.discovery.shown!.info.name, 'Ma tablette');
      await b.sync.syncNow();
      await a.until((s) => s.devices.single.info.name == 'Ma tablette');
      await b.sync.setVisible(false);
      expect(b.discovery.shown, isNull);
      await a.spend('Marché');
      await b.receives('Marché');
      await b.sync.rename(' ');
      expect(b.state.self!.name, 'Téléphone');
    });

    test('pass on what a third one wrote, without end', () async {
      final c = await TestApp.open(network, 'Tablette');
      await pairDevices(b, c);
      await c.spend('Marché');
      await a.receives('Marché');
      await a.spend('Boulanger');
      await c.receives('Boulanger');
      await settled([a, b, c]);
      await expectSameBudget([a, b, c]);
      final before = [a.exchanges, b.exchanges, c.exchanges];
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect([a.exchanges, b.exchanges, c.exchanges], before);
    });
  });

  for (final (how, hidden) in [
    ('calls it there at once', false),
    ('or is called by it, and gives its own call up', true),
  ]) {
    test('one found while its old addresses are tried: $how', () async {
      const pace = SyncPace(
        write: Duration(milliseconds: 60),
        sight: Duration(milliseconds: 60),
        tick: Duration(minutes: 10),
        launch: Duration(seconds: 6),
      );
      final host = await _withBudget(network, pace: pace);
      var c = await TestApp.open(network, 'Tablette', pace: pace);
      await pairDevices(host, c);
      // Something answers there, and never says a word.
      final silent = [
        for (var i = 0; i < 4; i++)
          await ServerSocket.bind(InternetAddress.loopbackIPv4, 0),
      ];
      for (final server in silent) {
        addTearDown(server.close);
        server.listen((socket) => addTearDown(socket.destroy));
      }
      final store = await c.container.read(syncStoreProvider.future);
      await store.saveDevice(
        (await store.devices()).single.copyWith(
          addresses: [for (final s in silent) '127.0.0.1:${s.port}'],
        ),
      );
      final before = c;
      await c.close(keep: true);
      await host.sync.setVisible(false);
      await host.spend('Marché');

      c = await TestApp.open(network, 'Tablette', pace: pace, again: before);
      final watch = Stopwatch()..start();
      final caught = c.sync.catchUp();
      await Future<void>.delayed(const Duration(milliseconds: 200));
      // Hidden, the host sees the other one, and calls.
      if (!hidden) await host.sync.setVisible(true);
      await caught;
      // The four of them take 2.4 seconds.
      expect(watch.elapsed, lessThan(const Duration(milliseconds: 1500)));
      expect(await c.transactions(), hasLength(2));
      final other = c.state.devices.single;
      expect((other.inSight, other.problem), (true, null));
    });
  }

  test('calling a device that is away does not count as syncing', () async {
    const pace = SyncPace(
      write: Duration(milliseconds: 60),
      sight: Duration(milliseconds: 30),
      tick: Duration(milliseconds: 100),
      stale: Duration(milliseconds: 150),
    );
    final host = await _withBudget(network, pace: pace);
    await pairDevices(host, b);
    await b.sync.pause();
    await host.until((s) => s.standing == SyncStanding.away);
    final seen = <SyncStanding>{};
    host.container.listen(
      deviceSyncProvider.select((s) => s.standing),
      (_, now) => seen.add(now),
    );
    await Future<void>.delayed(const Duration(milliseconds: 700));
    expect(seen, isEmpty);
    // Asked by the user, it shows that it tries.
    await host.sync.syncNow();
    expect(seen, contains(SyncStanding.running));
  });

  test('one not heard of for long is out of reach', () async {
    const pace = SyncPace(
      write: Duration(milliseconds: 60),
      sight: Duration(milliseconds: 30),
      tick: Duration(milliseconds: 100),
      stale: Duration(milliseconds: 600),
    );
    final host = await _withBudget(network, pace: pace);
    await pairDevices(host, b);
    await b.sync.setVisible(false);
    await host.sync.setAuto(false);
    await host.sync.syncNow();
    expect(host.state.standing, SyncStanding.upToDate);
    await b.sync.pause();
    await host.until((s) => s.standing == SyncStanding.away);
  });

  test('devices need only one of them to be reachable', () async {
    final c = await TestApp.open(network, 'Tablette', firewall: true);
    await pairDevices(a, c);
    await c.spend('Boulanger');
    await a.receives('Boulanger');
    await settled([a, c]);
    await a.spend('Marché');
    final blocked = await a.until(
      (s) => s.devices.single.problem == SyncProblem.unreachable,
    );
    expect(blocked.devices.single.waiting, greaterThan(0));
    expect(await c.transactions(), hasLength(2));
    await c.sync.syncNow();
    expect(await c.transactions(), hasLength(3));
    await a.until((s) => s.devices.single.problem == null);
  });

  test('a device is called now and then with nothing to send', () async {
    const pace = SyncPace(
      write: Duration(milliseconds: 60),
      sight: Duration(milliseconds: 30),
      tick: Duration(milliseconds: 200),
      stale: Duration(milliseconds: 300),
    );
    final c = await TestApp.open(
      network,
      'Tablette',
      pace: pace,
      firewall: true,
    );
    await pairDevices(a, c);
    await a.spend('Marché');
    await c.receives('Marché');
  });

  group('with another budget open on one of them', () {
    late TestApp c;
    late String shared, other;

    setUp(() async {
      await pairDevices(a, b);
      await b.budgets.keep();
      shared = b.budgets.open!.id;
      await b.openBudget();
      other = b.budgets.open!.id;
      c = await TestApp.open(network, 'Tablette');
      await pairDevices(b, c);
    });

    test('the other says so, and changes nothing', () async {
      final paired = a.state.devices.single;
      await a.spend('Marché');
      await a.sync.syncNow();
      final device = a.state.devices.single;
      expect(device.problem, SyncProblem.otherBudget);
      expect(device.waiting, 1);
      expect(device.device.key, paired.device.key);
      expect(a.state.standing, SyncStanding.elsewhere);
      expect(a.state.problem, isNull);
      expect(await b.transactions(), isEmpty);
      expect(b.state.devices.single.info.id, c.state.self!.id);
      expect(b.state.devices.single.problem, isNull);
    });

    test('they sync again once it opens theirs', () async {
      await a.spend('Marché');
      await a.until((s) => s.standing == SyncStanding.elsewhere);
      await b.openBudget(shared);
      await b.receives('Marché');
      await settled([a, b]);
      expect(a.state.standing, SyncStanding.upToDate);
      await expectSameBudget([a, b]);

      await b.openBudget(other);
      expect(await b.transactions(), isEmpty);
      expect(await c.transactions(), isEmpty);
    });

    test('it shows as back even with nothing to send', () async {
      await a.sync.syncNow();
      expect(a.state.standing, SyncStanding.elsewhere);
      await b.openBudget(shared);
      await a.until((s) => s.standing == SyncStanding.upToDate);
    });

    test('one removed from theirs is not told', () async {
      await b.openBudget(shared);
      await b.sync.remove(a.state.self!.id);
      // With no other device left there, only an offer has it listen.
      await b.sync.host();
      await a.sync.syncNow();
      expect(a.state.devices.single.problem, SyncProblem.unknownDevice);
      await b.openBudget(other);
      await a.sync.syncNow();
      expect(a.state.devices.single.problem, SyncProblem.unknownDevice);
    });

    test('nor once theirs is deleted', () async {
      await b.openBudget(shared);
      await b.budgets.delete();
      expect(b.budgets.open!.id, other);
      await b.until((s) => s.self != null);
      await a.sync.syncNow();
      expect(a.state.devices.single.problem, SyncProblem.unknownDevice);
    });
  });
}
