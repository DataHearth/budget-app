import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/sync/address.dart';
import 'package:pecule/sync/hello.dart';
import 'package:pecule/sync/invite.dart';
import 'package:pecule/sync/problem.dart';

import 'support.dart';

void main() {
  group('address', () {
    test('reads what a user types', () {
      expect(
        SyncAddress.tryParse(' 192.168.1.24:47801 '),
        const SyncAddress('192.168.1.24', 47801),
      );
      expect(
        SyncAddress.tryParse('192.168.1.24'),
        const SyncAddress('192.168.1.24', 47800),
      );
      expect(SyncAddress.tryParse('laptop.local')?.host, 'laptop.local');
    });

    test('IPv6 round-trips', () {
      const address = SyncAddress('fd00::1', 5000);
      expect('$address', '[fd00::1]:5000');
      expect(SyncAddress.tryParse('$address'), address);
      expect(SyncAddress.tryParse('fd00::1')?.port, 47800);
    });

    test('anything else is not an address', () {
      for (final text in [
        '',
        ':80',
        'a:b',
        '1.2.3.4:0',
        '1.2.3.4:65536',
        '1.2.3.4:80:90',
        'two words',
        '[1.2.3.4]:80',
        'http://1.2.3.4',
      ]) {
        expect(SyncAddress.tryParse(text), isNull, reason: text);
      }
    });

    test('only private addresses are offered, the bridges last', () {
      expect(
        rankAddresses([
          ('docker0', '172.17.0.1'),
          ('lo', '127.0.0.1'),
          ('wlan0', '192.168.1.24'),
          ('eth0', '10.0.0.5'),
          ('ppp0', '203.0.113.9'),
          ('eth1', '172.32.0.1'),
        ], 1).map((a) => a.host),
        ['192.168.1.24', '10.0.0.5', '172.17.0.1'],
      );
    });
  });

  group('invite', () {
    final secret = List.generate(32, (i) => 255 - i);
    final invite = PairingInvite(
      addresses: const [
        SyncAddress('192.168.1.24', 47800),
        SyncAddress('10.0.0.5', 47800),
      ],
      secret: secret,
      name: 'Téléphone & co',
    );

    test('has the documented form and round-trips', () {
      final text = '$invite';
      expect(
        text,
        startsWith(
          'pecule://pair?v=1&a=192.168.1.24:47800&a=10.0.0.5:47800&s=',
        ),
      );
      expect(text, isNot(contains('=&n')), reason: 'no base64 padding');
      final read = PairingInvite.parse(text);
      expect(read.addresses, invite.addresses);
      expect(read.secret, secret);
      expect(read.name, 'Téléphone & co');
    });

    test('anything else is refused', () {
      final s = base64Url.encode(secret);
      for (final text in [
        '',
        'https://example.org/?v=1',
        'pecule://other?v=1&a=10.0.0.1:1&s=$s',
        'pecule://pair?v=1&a=10.0.0.1:1',
        'pecule://pair?v=1&s=$s',
        'pecule://pair?v=1&a=10.0.0.1:1&s=AAAA',
        'pecule://pair?v=1&a=evil.example:1&s=$s',
        'pecule://pair?v=1&a=%zz&s=$s',
        'pecule://pair?v=1&a=10.0.0.1:1&s=$s&n=${'x' * 3000}',
      ]) {
        expect(
          () => PairingInvite.parse(text),
          failsWith(SyncProblem.badInvite),
          reason: text,
        );
      }
      expect(
        () => PairingInvite.parse('pecule://pair?v=2&z=1'),
        failsWith(SyncProblem.unsupportedVersion),
      );
    });
  });

  test('the name of another device is made safe to show', () {
    expect(displayName(' A\u202eb\n\nc\u0000 '), 'A b c');
    expect(displayName('é' * 100), 'é' * 64);
    expect(displayName('😀' * 65).runes, hasLength(64));
  });
}
