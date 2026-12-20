import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/import/rsa.dart';

// The keys are throwaway ones made for these tests with OpenSSL 3.6.5
// (`openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048`, then
// `openssl rsa -traditional` for the PKCS#1 copy), and signature.txt is
// `openssl dgst -sha256 -sign` of _message, in base64url without padding.
// RSASSA-PKCS1-v1_5 is deterministic: the same key and message always give
// the same signature.
const _message = 'eyJhbGciOiJSUzI1NiJ9.eyJpc3MiOiJ0ZXN0In0';

String _fixture(String name) =>
    File('test/import/fixtures/rsa/$name').readAsStringSync().trim();

String _b64url(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');

void main() {
  test('a PKCS#8 key signs as OpenSSL does', () {
    final key = parseRsaPrivateKey(_fixture('throwaway_pkcs8.pem'));
    expect(key.bytes, 256);
    expect(
      _b64url(signRs256(key, utf8.encode(_message))),
      _fixture('signature.txt'),
    );
  });

  test('a PKCS#1 key reads as the same key', () {
    final pkcs8 = parseRsaPrivateKey(_fixture('throwaway_pkcs8.pem'));
    final pkcs1 = parseRsaPrivateKey(_fixture('throwaway_pkcs1.pem'));
    expect(pkcs1.modulus, pkcs8.modulus);
    expect(pkcs1.exponent, pkcs8.exponent);
    expect(
      _b64url(signRs256(pkcs1, utf8.encode(_message))),
      _fixture('signature.txt'),
    );
  });

  test('anything but an RSA private key is refused', () {
    for (final text in [
      '',
      'not a key',
      _fixture('throwaway_public.pem'),
      '-----BEGIN PRIVATE KEY-----\n!!!\n-----END PRIVATE KEY-----',
      '-----BEGIN PRIVATE KEY-----\nMAMCAQA=\n-----END PRIVATE KEY-----',
    ]) {
      expect(
        () => parseRsaPrivateKey(text),
        throwsFormatException,
        reason: text,
      );
    }
  });

  test('a JWT carries its header and claims, and the signature of both', () {
    final key = parseRsaPrivateKey(_fixture('throwaway_pkcs8.pem'));
    final jwt = signJwt(
      key,
      header: {'typ': 'JWT', 'alg': 'RS256', 'kid': 'app'},
      claims: {'iss': 'enablebanking.com', 'iat': 1},
    );
    final [header, claims, signature] = jwt.split('.');
    Map<String, Object?> decode(String part) =>
        jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(part))))
            as Map<String, Object?>;
    expect(decode(header), {'typ': 'JWT', 'alg': 'RS256', 'kid': 'app'});
    expect(decode(claims), {'iss': 'enablebanking.com', 'iat': 1});
    expect(signature, _b64url(signRs256(key, utf8.encode('$header.$claims'))));
    expect(jwt, isNot(contains('=')));
  });
}
