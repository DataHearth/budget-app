import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// An RSA private key, as far as signing needs it.
class RsaPrivateKey {
  const RsaPrivateKey(this.modulus, this.exponent);

  final BigInt modulus;
  final BigInt exponent;

  int get bytes => (modulus.bitLength + 7) ~/ 8;
}

/// Reads an RSA private key from a PEM file, in either the PKCS#8 form
/// (`BEGIN PRIVATE KEY`) or the PKCS#1 one (`BEGIN RSA PRIVATE KEY`).
/// Throws a [FormatException] for anything else, an encrypted key included.
RsaPrivateKey parseRsaPrivateKey(String pem) {
  final match = RegExp(
    r'-----BEGIN (RSA )?PRIVATE KEY-----([\s\S]*?)-----END (RSA )?PRIVATE KEY-----',
  ).firstMatch(pem);
  if (match == null) throw const FormatException('no RSA private key');
  final Uint8List der;
  try {
    der = base64.decode(match[2]!.replaceAll(RegExp(r'\s'), ''));
  } on FormatException {
    throw const FormatException('not base64');
  }
  try {
    var reader = _Der(der).sequence();
    if (match[1] == null) {
      reader.integer();
      final algorithm = reader.sequence();
      if (!_bytesEqual(algorithm.raw(0x06), _rsaEncryption)) {
        throw const FormatException('not an RSA key');
      }
      reader = _Der(reader.raw(0x04)).sequence();
    }
    reader.integer();
    final modulus = reader.integer();
    reader.integer();
    final exponent = reader.integer();
    if (modulus.bitLength < 1024) throw const FormatException('key too short');
    return RsaPrivateKey(modulus, exponent);
  } on RangeError {
    throw const FormatException('truncated key');
  }
}

/// 1.2.840.113549.1.1.1
const _rsaEncryption = [0x2a, 0x86, 0x48, 0x86, 0xf7, 0x0d, 0x01, 0x01, 0x01];

/// The DER prefix of a SHA-256 DigestInfo (RFC 8017, section 9.2, note 1).
const _sha256Prefix = [
  0x30, 0x31, 0x30, 0x0d, 0x06, 0x09, 0x60, 0x86, 0x48, 0x01, //
  0x65, 0x03, 0x04, 0x02, 0x01, 0x05, 0x00, 0x04, 0x20,
];

bool _bytesEqual(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Signs [message] with RSASSA-PKCS1-v1_5 and SHA-256: the `RS256` of JSON
/// Web Signatures.
Uint8List signRs256(RsaPrivateKey key, List<int> message) {
  final digest = [..._sha256Prefix, ...sha256.convert(message).bytes];
  final length = key.bytes;
  if (length < digest.length + 11) throw ArgumentError('key too short');
  final encoded = Uint8List(length)
    ..[1] = 0x01
    ..fillRange(2, length - digest.length - 1, 0xff)
    ..setRange(length - digest.length, length, digest);
  final signature = _toInt(encoded).modPow(key.exponent, key.modulus);
  return _toBytes(signature, length);
}

BigInt _toInt(List<int> bytes) {
  var value = BigInt.zero;
  for (final b in bytes) {
    value = (value << 8) | BigInt.from(b);
  }
  return value;
}

Uint8List _toBytes(BigInt value, int length) {
  final out = Uint8List(length);
  final byte = BigInt.from(0xff);
  for (var i = length - 1; i >= 0; i--) {
    out[i] = (value & byte).toInt();
    value >>= 8;
  }
  return out;
}

String _base64Url(List<int> bytes) =>
    base64Url.encode(bytes).replaceAll('=', '');

/// A JSON Web Token signed with [key], as `header.payload.signature`.
String signJwt(
  RsaPrivateKey key, {
  required Map<String, Object?> header,
  required Map<String, Object?> claims,
}) {
  final input =
      '${_base64Url(utf8.encode(jsonEncode(header)))}.'
      '${_base64Url(utf8.encode(jsonEncode(claims)))}';
  return '$input.${_base64Url(signRs256(key, utf8.encode(input)))}';
}

/// Reads the DER encoding of ASN.1, only as far as a private key needs.
class _Der {
  _Der(this._bytes);

  final Uint8List _bytes;
  var _at = 0;

  Uint8List raw(int tag) {
    if (_bytes[_at++] != tag) throw const FormatException('unexpected tag');
    var length = _bytes[_at++];
    if (length & 0x80 != 0) {
      final count = length & 0x7f;
      if (count == 0 || count > 4) throw const FormatException('bad length');
      length = 0;
      for (var i = 0; i < count; i++) {
        length = (length << 8) | _bytes[_at++];
      }
    }
    if (_at + length > _bytes.length) throw const FormatException('truncated');
    final content = Uint8List.sublistView(_bytes, _at, _at + length);
    _at += length;
    return content;
  }

  _Der sequence() => _Der(raw(0x30));

  BigInt integer() => _toInt(raw(0x02));
}
