import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/sync/device_discovery.dart';
import 'package:pecule/sync/discovery.dart';
import 'package:pecule/sync/mdns_discovery.dart';
import 'package:pecule/sync/sync_store.dart';

void main() {
  const laptop = DeviceInfo(
    id: 'aaaa-1',
    name: 'Portable du bureau',
    kind: DeviceKind.computer,
  );
  const phone = DeviceInfo(
    id: 'bbbb-2',
    name: 'Téléphone de Camille',
    kind: DeviceKind.phone,
  );

  group('two devices on a network', () {
    late _Network network;
    late DateTime Function() now;

    setUp(() => network = _Network());

    MdnsDiscovery device(String address) =>
        MdnsDiscovery(link: _FakeLink(network, address), now: now);

    void onNetwork(String name, Future<void> Function(WidgetTester) body) =>
        testWidgets(name, (tester) async {
          now = tester.binding.clock.now;
          await body(tester);
        });

    onNetwork('see each other, not themselves', (tester) async {
      final a = device('192.168.1.20');
      final b = device('192.168.1.30');
      final seenByA = _watch(a);
      final seenByB = _watch(b);
      await a.start(laptop, port: 47800, visible: true);
      await b.start(phone, port: 5000, visible: true);
      await tester.pump(const Duration(seconds: 2));

      final phoneSeen = seenByA.last.single;
      expect(phoneSeen.info.id, phone.id);
      expect(phoneSeen.info.name, phone.name);
      expect(phoneSeen.info.kind, DeviceKind.phone);
      expect(phoneSeen.host, '192.168.1.30');
      expect(phoneSeen.port, 5000);
      expect(phoneSeen.pairing, isFalse);
      expect(seenByB.last.single.info.id, laptop.id);
      expect(seenByB.last.single.port, 47800);

      await a.stop();
      await b.stop();
    });

    onNetwork('a pairing that opens shows, once', (tester) async {
      final a = device('192.168.1.20');
      final b = device('192.168.1.30');
      final seen = _watch(b);
      await a.start(laptop, port: 47800, visible: true);
      await b.start(phone, port: 5000, visible: true);
      await tester.pump(const Duration(seconds: 2));
      final before = seen.length;
      await a.start(laptop, port: 47800, visible: true, pairing: true);
      await tester.pump(const Duration(seconds: 90));
      expect(seen.last.single.pairing, isTrue);
      expect(seen.length, before + 1);
      await a.stop();
      await b.stop();
    });

    onNetwork('a device that hides or stops leaves at once', (tester) async {
      final a = device('192.168.1.20');
      final b = device('192.168.1.30');
      final seen = _watch(b);
      await a.start(laptop, port: 47800, visible: true);
      await b.start(phone, port: 5000, visible: false);
      await tester.pump(const Duration(seconds: 2));
      expect(seen.last, hasLength(1));

      await a.start(laptop, port: 47800, visible: false);
      await tester.pump(const Duration(seconds: 90));
      expect(seen.last, isEmpty);

      await a.start(laptop, port: 47800, visible: true);
      await tester.pump(const Duration(seconds: 2));
      expect(seen.last, hasLength(1));
      await a.stop();
      await tester.pump();
      expect(seen.last, isEmpty);
      await b.stop();
    });

    onNetwork('a device that is hidden still sees the others', (tester) async {
      final a = device('192.168.1.20');
      final b = device('192.168.1.30');
      final seenByA = _watch(a);
      final seenByB = _watch(b);
      await a.start(laptop, port: 47800, visible: true);
      await b.start(phone, port: 5000, visible: false);
      await tester.pump(const Duration(seconds: 5));
      expect(seenByA.last, isEmpty);
      expect(seenByB.last, hasLength(1));
      await a.stop();
      await b.stop();
    });

    onNetwork('a device that vanishes without a word leaves later', (
      tester,
    ) async {
      final a = device('192.168.1.20');
      final b = device('192.168.1.30');
      final seen = _watch(b);
      await a.start(laptop, port: 47800, visible: true);
      await b.start(phone, port: 5000, visible: true);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(minutes: 1));
        expect(seen.last, hasLength(1), reason: 'minute $i');
      }

      network.unplug('192.168.1.20');
      await tester.pump(const Duration(seconds: 30));
      expect(seen.last, hasLength(1));
      await tester.pump(const Duration(minutes: 2));
      expect(seen.last, isEmpty);
      await a.stop();
      await b.stop();
    });

    onNetwork('a device that changes network makes itself known there', (
      tester,
    ) async {
      final link = _FakeLink(network, '192.168.1.20');
      final a = MdnsDiscovery(link: link, now: now);
      final b = device('192.168.1.30');
      final seen = _watch(b);
      await a.start(laptop, port: 47800, visible: true);
      await b.start(phone, port: 5000, visible: true);
      await tester.pump(const Duration(minutes: 2));
      expect(seen.last.single.host, '192.168.1.20');
      link.address = '192.168.1.21';
      await tester.pump(const Duration(seconds: 61));
      expect(seen.last.single.host, '192.168.1.21');
      await a.stop();
      await b.stop();
    });

    onNetwork('a storm of questions gets one answer a second', (tester) async {
      final a = device('192.168.1.20');
      await a.start(laptop, port: 47800, visible: true);
      await tester.pump(const Duration(seconds: 5));
      final question = const DnsMessage(
        questions: [DnsQuestion('_pecule._tcp.local', DnsType.ptr)],
      ).encode();
      var answers = 0;
      network.onPacket = (packet) {
        if (DnsMessage.parse(packet)!.isResponse) answers++;
      };
      for (var i = 0; i < 100; i++) {
        network.deliver(question);
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(answers, inInclusiveRange(1, 3));
      await a.stop();
    });

    onNetwork('what is missing from an answer is asked for', (tester) async {
      final b = device('192.168.1.30');
      final seen = _watch(b);
      const name = 'some phone._pecule._tcp.local';
      network.onPacket = (packet) {
        final message = DnsMessage.parse(packet)!;
        for (final question in message.questions) {
          final record = switch ((question.name, question.type)) {
            ('_pecule._tcp.local', DnsType.ptr) => const DnsRecord(
              '_pecule._tcp.local',
              DnsType.ptr,
              4500,
              target: name,
            ),
            (name, DnsType.srv) => const DnsRecord(
              name,
              DnsType.srv,
              120,
              target: 'android.local',
              port: 47800,
            ),
            (name, DnsType.txt) => DnsRecord(
              name,
              DnsType.txt,
              120,
              txt: describeDevice(laptop, pairing: true),
            ),
            ('android.local', DnsType.a) => DnsRecord(
              'android.local',
              DnsType.a,
              120,
              address: InternetAddress('192.168.1.77'),
            ),
            _ => null,
          };
          if (record != null) {
            network.deliver(
              DnsMessage(isResponse: true, records: [record]).encode(),
            );
          }
        }
      };
      await b.start(phone, port: 5000, visible: false);
      await tester.pump(const Duration(seconds: 10));
      expect(seen.last.single.host, '192.168.1.77');
      expect(seen.last.single.pairing, isTrue);
      await b.stop();
    });

    onNetwork('a link that fails leaves nobody in sight', (tester) async {
      final link = _FakeLink(network, '192.168.1.20')..broken = true;
      final a = MdnsDiscovery(link: link, now: now);
      final seen = _watch(a);
      await a.start(laptop, port: 47800, visible: true);
      await tester.pump(const Duration(seconds: 5));
      expect(seen.last, isEmpty);
      await a.stop();

      link.broken = false;
      final b = device('192.168.1.30');
      await b.start(phone, port: 5000, visible: true);
      await a.start(laptop, port: 47800, visible: true);
      await tester.pump(const Duration(seconds: 2));
      expect(seen.last, hasLength(1));
      await a.stop();
      await b.stop();
    });
  });

  group('DNS messages', () {
    test('come back as they were written', () {
      final message = DnsMessage(
        isResponse: true,
        records: [
          const DnsRecord(
            'x._pecule._tcp.local',
            DnsType.srv,
            120,
            replaces: true,
            target: 'x.local',
            port: 47800,
          ),
          const DnsRecord(
            'x._pecule._tcp.local',
            DnsType.txt,
            120,
            txt: {'name': 'Téléphone de Camille', 'pair': '1'},
          ),
          DnsRecord(
            'x.local',
            DnsType.a,
            120,
            address: InternetAddress('10.0.0.2'),
          ),
        ],
      );
      final back = DnsMessage.parse(message.encode())!;
      expect(back.isResponse, isTrue);
      final [srv, txt, a] = back.records;
      expect((srv.target, srv.port, srv.ttl), ('x.local', 47800, 120));
      expect((srv.replaces, txt.replaces), (true, false));
      expect(txt.txt, {'name': 'Téléphone de Camille', 'pair': '1'});
      expect(a.address!.address, '10.0.0.2');
    });

    test('are read with their names compressed', () {
      final packet = Uint8List.fromList([
        ...[0, 0, 0x84, 0, 0, 0, 0, 1, 0, 0, 0, 0],
        // _pecule._tcp.local, at 12
        ...[7, ...'_PECULE'.codeUnits, 4, ...'_tcp'.codeUnits],
        ...[5, ...'local'.codeUnits, 0],
        ...[0, 12, 0, 1, 0, 0, 0, 120, 0, 4],
        // "a", then back to 12
        ...[1, 0x61, 0xc0, 12],
      ]);
      final record = DnsMessage.parse(packet)!.records.single;
      expect(record.name, '_pecule._tcp.local');
      expect(record.target, 'a._pecule._tcp.local');
    });

    test('whose names loop are refused', () {
      for (final pointer in [12, 14, 200]) {
        final packet = Uint8List.fromList([
          ...[0, 0, 0x84, 0, 0, 1, 0, 0, 0, 0, 0, 0],
          ...[1, 0x61, 0xc0, pointer, 0, 12, 0, 1],
        ]);
        expect(DnsMessage.parse(packet), isNull, reason: '$pointer');
      }
    });

    test('that are cut or garbled never throw', () {
      final random = Random(1);
      final valid = DnsMessage(
        isResponse: true,
        questions: const [DnsQuestion('_pecule._tcp.local', DnsType.ptr)],
        records: [
          const DnsRecord(
            '_pecule._tcp.local',
            DnsType.ptr,
            120,
            target: 'x._pecule._tcp.local',
          ),
          DnsRecord(
            'x._pecule._tcp.local',
            DnsType.txt,
            120,
            txt: describeDevice(laptop, pairing: true),
          ),
        ],
      ).encode();
      for (var length = 0; length < valid.length; length++) {
        expect(
          DnsMessage.parse(Uint8List.sublistView(valid, 0, length)),
          isNull,
        );
      }
      for (var i = 0; i < 20000; i++) {
        final garbled = Uint8List.fromList(valid);
        for (var n = 0; n <= random.nextInt(6); n++) {
          garbled[random.nextInt(garbled.length)] = random.nextInt(256);
        }
        // What is read must be writable too: names are sent back as questions.
        DnsMessage.parse(garbled)?.encode();
      }
    });
  });

  group('a device described by a stranger', () {
    test('needs an id of the expected form', () {
      expect(readDevice({'name': 'x'}), isNull);
      expect(readDevice({'id': ''}), isNull);
      expect(readDevice({'id': 'a b'}), isNull);
      expect(readDevice({'id': 'a' * 64}), isNull);
      expect(readDevice({'id': 'a-1'})!.info.kind, DeviceKind.computer);
    });

    test('has its name cleaned and cut', () {
      final read = readDevice({'id': 'a', 'name': ' A\u202eB\n${'é' * 99}'})!;
      expect(read.info.name, 'AB${'é' * 58}');
    });
  });

  test('the address on a shared network is preferred', () {
    final own = [InternetAddress('192.168.1.20'), InternetAddress('10.8.0.2')];
    expect(
      closestAddress(['172.17.0.1', '192.168.1.30', '10.9.0.1'], own),
      '192.168.1.30',
    );
    expect(closestAddress(['fe80::1', '172.17.0.1'], own), '172.17.0.1');
    expect(closestAddress(['fe80::1', '2001:db8::1'], own), '2001:db8::1');
    expect(closestAddress(['127.0.0.1', 'nonsense'], own), isNull);
  });
}

List<List<NearbyDevice>> _watch(Discovery discovery) {
  final seen = <List<NearbyDevice>>[];
  discovery.nearby.listen(seen.add);
  return seen;
}

class _Network {
  final _links = <String, _FakeLink>{};
  void Function(Uint8List packet)? onPacket;

  /// Like the real one, it hands a packet back to its sender too.
  void deliver(Uint8List packet) {
    for (final link in [..._links.values]) {
      link._onPacket?.call(packet);
    }
    onPacket?.call(packet);
  }

  void unplug(String address) => _links.remove(address);
}

class _FakeLink implements MdnsLink {
  _FakeLink(this._network, this.address) : _plug = address;

  final _Network _network;

  /// The place it takes on the network, whatever its address becomes.
  final String _plug;
  String address;
  bool broken = false;
  void Function(Uint8List packet)? _onPacket;

  @override
  Future<void> open(void Function(Uint8List packet) onPacket) async {
    if (broken) throw const SocketException('No network');
    _onPacket = onPacket;
    _network._links[_plug] = this;
  }

  @override
  Future<List<InternetAddress>> addresses() async => [InternetAddress(address)];

  @override
  void send(Uint8List packet, InternetAddress from) {
    if (_network._links[_plug] == this) _network.deliver(packet);
  }

  @override
  void close() {
    _onPacket = null;
    if (_network._links[_plug] == this) _network._links.remove(_plug);
  }
}
