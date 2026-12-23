import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

Uint8List sha256(List<int> data) =>
    Uint8List.fromList(const DartSha256().hashSync(data).bytes);

Uint8List hmacSha256(List<int> key, List<int> data) => Uint8List.fromList(
  DartHmac.sha256()
      .calculateMacSync(
        data,
        secretKeyData: SecretKeyData(key),
        nonce: const [],
      )
      .bytes,
);

/// Compares in constant time.
bool sameBytes(List<int> a, List<int> b) => Mac(a) == Mac(b);
