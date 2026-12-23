import 'dart:convert';

import 'address.dart';
import 'hello.dart';
import 'noise.dart';
import 'problem.dart';

/// What the QR code of a pairing carries:
/// `pecule://pair?v=1&a=<host:port>[&a=…]&s=<base64url secret>&n=<name>`.
class PairingInvite {
  const PairingInvite({
    required this.addresses,
    required this.secret,
    required this.name,
  });

  /// Throws a [SyncException]: [SyncProblem.badInvite] when [text] is
  /// anything else, [SyncProblem.unsupportedVersion] when it comes from
  /// another version of the app.
  factory PairingInvite.parse(String text) {
    try {
      if (text.length > _maxLength) throw const FormatException('too long');
      final uri = Uri.parse(text.trim());
      if (uri.scheme != 'pecule' || uri.host != 'pair') {
        throw const FormatException('not a pairing link');
      }
      final fields = uri.queryParametersAll;
      if (fields['v']?.single != _version) {
        throw const SyncException(SyncProblem.unsupportedVersion);
      }
      final addresses = [
        for (final text in fields['a']!.take(_maxAddresses))
          // Literals only: a scanned code must not make this device look up
          // a name of its choosing.
          if (SyncAddress.tryParse(text) case final address?
              when address.isLiteral)
            address,
      ];
      final secret = base64Url.decode(base64Url.normalize(fields['s']!.single));
      if (addresses.isEmpty || secret.length != NoiseHandshake.keyLength) {
        throw const FormatException('incomplete');
      }
      return PairingInvite(
        addresses: addresses,
        secret: secret,
        name: displayName(fields['n']?.first ?? ''),
      );
    } on SyncException {
      rethrow;
    } catch (error) {
      throw SyncException(SyncProblem.badInvite, error);
    }
  }

  static const _version = '1';
  static const _maxLength = 2048;
  static const _maxAddresses = 8;

  final List<SyncAddress> addresses;
  final List<int> secret;

  /// The device that shows the code, to name it before it is reached. It
  /// proves nothing.
  final String name;

  @override
  String toString() {
    final fields = [
      ('v', _version),
      for (final address in addresses.take(_maxAddresses)) ('a', '$address'),
      ('s', base64Url.encode(secret).replaceAll('=', '')),
      ('n', name),
    ];
    // Written by hand to leave the colon of the addresses alone, which
    // keeps the QR code smaller.
    final query = [
      for (final (key, value) in fields)
        '$key=${Uri.encodeComponent(value).replaceAll('%3A', ':')}',
    ].join('&');
    return 'pecule://pair?$query';
  }
}
