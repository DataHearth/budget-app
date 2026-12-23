import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/sync/noise.dart';
import 'package:pecule/sync/pairing.dart';

/// The entry `Noise_NNpsk0_25519_ChaChaPoly_SHA256` of the vectors of
/// cacophony, copied as is from `vectors/cacophony.txt` at commit
/// 18b7348c54fd61fcd0c220298883de0d09c8364d of
/// https://github.com/haskell-cryptography/cacophony. The snow library checks
/// itself against the same file.
const _prologue = '4a6f686e2047616c74';
const _psk = '54686973206973206d7920417573747269616e20706572737065637469766521';
const _initEphemeral =
    '893e28b9dc6ca8d611ab664754b8ceb7bac5117349a4439a6b0569da977c464a';
const _respEphemeral =
    'bbdb4cdbd309f1a1f2e1456967fe288cadd6f712d65dc7b7793d5e63da6b375b';
const _handshakeHash =
    'f4d03dc34495c95729ea6de9e1b59004b59733102488b3e24bc441e0be208eaf';
const _messages = [
  (
    '4c756477696720766f6e204d69736573',
    'ca35def5ae56cec33dc2036731ab14896bc4c75dbb07a61f879f8e3afa4c7944'
        '79b962b8aff8485742ac32f905ba45369e2465fb59e138a93d67a0d1266b6a54',
  ),
  (
    '4d757272617920526f746862617264',
    '95ebc60d2b1fa672c1f46a8aa265ef51bfe38e7ccb39ec5be34069f144808843'
        'd6062704d5a9c422a8e834423f8c1feada7e8d0d910a1a2cd030fb584221e3',
  ),
  (
    '462e20412e20486179656b',
    'e632c3763d7669067383433197a3baddf146e9e70ad4b4e9e59e0f',
  ),
  (
    '4361726c204d656e676572',
    '64c6bee32ea91c8474bb4c21d7a700109ad45af77b29764ba5eb1e',
  ),
  (
    '4a65616e2d426170746973746520536179',
    'e2fa0bed0603b62d3ccac2ecabbf3fe33f3e86514909b323361626266cb2471cc8',
  ),
  (
    '457567656e2042f6686d20766f6e2042617765726b',
    '0c01dc9cec1fe4ddd692e8dd32188aa351088dc91183639a53b57aa4692b5ebd'
        'ef8b8ca111',
  ),
];

Uint8List _bytes(String hex) => Uint8List.fromList([
  for (var i = 0; i < hex.length; i += 2)
    int.parse(hex.substring(i, i + 2), radix: 16),
]);

String _hex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

Future<(NoiseHandshake, NoiseHandshake)> _pair({
  List<int>? initiatorPsk,
  List<int>? responderPsk,
  List<int> initiatorPrologue = const [1],
  List<int> responderPrologue = const [1],
}) async => (
  await NoiseHandshake.start(
    initiator: true,
    psk: initiatorPsk ?? Uint8List(32),
    prologue: initiatorPrologue,
  ),
  await NoiseHandshake.start(
    initiator: false,
    psk: responderPsk ?? Uint8List(32),
    prologue: responderPrologue,
  ),
);

Future<
  (
    ({NoiseCipher send, NoiseCipher receive}),
    ({NoiseCipher send, NoiseCipher receive}),
  )
>
_ciphers() async {
  final (one, two) = await _pair();
  two.readMessage(one.writeMessage());
  one.readMessage(two.writeMessage());
  return (one.split(), two.split());
}

void main() {
  test('matches the published vectors of cacophony', () async {
    final one = await NoiseHandshake.start(
      initiator: true,
      psk: _bytes(_psk),
      prologue: _bytes(_prologue),
      ephemeral: _bytes(_initEphemeral),
    );
    final two = await NoiseHandshake.start(
      initiator: false,
      psk: _bytes(_psk),
      prologue: _bytes(_prologue),
      ephemeral: _bytes(_respEphemeral),
    );

    expect(_hex(one.writeMessage(_bytes(_messages[0].$1))), _messages[0].$2);
    expect(_hex(two.readMessage(_bytes(_messages[0].$2))), _messages[0].$1);
    expect(_hex(two.writeMessage(_bytes(_messages[1].$1))), _messages[1].$2);
    expect(_hex(one.readMessage(_bytes(_messages[1].$2))), _messages[1].$1);
    expect(_hex(one.handshakeHash), _handshakeHash);
    expect(_hex(two.handshakeHash), _handshakeHash);

    final first = one.split();
    final second = two.split();
    for (final (index, (plain, sealed)) in _messages.indexed.skip(2)) {
      final (from, to) = index.isEven ? (first, second) : (second, first);
      expect(_hex(from.send.encrypt(_bytes(plain))), sealed);
      expect(_hex(to.receive.decrypt(_bytes(sealed))), plain);
    }
  });

  test('another psk or another prologue does not get through', () async {
    for (final (one, two) in [
      await _pair(responderPsk: List.filled(32, 7)),
      await _pair(responderPrologue: const [2]),
    ]) {
      final message = one.writeMessage();
      expect(() => two.readMessage(message), throwsA(isA<NoiseException>()));
    }
  });

  test('each handshake has its own keys and hash', () async {
    final hashes = <String>{};
    for (var i = 0; i < 3; i++) {
      final (one, two) = await _pair();
      two.readMessage(one.writeMessage());
      one.readMessage(two.writeMessage());
      hashes.add(_hex(one.handshakeHash));
    }
    expect(hashes, hasLength(3));
  });

  test('messages out of turn are a programming error', () async {
    final (one, two) = await _pair();
    expect(() => two.writeMessage(), throwsStateError);
    expect(() => one.split(), throwsStateError);
    expect(() => one.handshakeHash, throwsStateError);
  });

  test('messages of every size come back whole', () async {
    final (one, two) = await _ciphers();
    for (final size in [0, 1, 15, 16, 17, 63, 64, 65, 1000, 65519]) {
      final plain = Uint8List.fromList(List.generate(size, (i) => i & 0xff));
      final sealed = one.send.encrypt(plain);
      expect(sealed, hasLength(size + 16));
      expect(two.receive.decrypt(sealed), plain);
    }
  });

  test('a message altered, replayed or skipped does not decrypt', () async {
    final (one, two) = await _ciphers();
    final first = one.send.encrypt([1, 2, 3]);
    final second = one.send.encrypt([4, 5, 6]);
    final refused = throwsA(isA<NoiseException>());

    expect(() => two.receive.decrypt(second), refused);
    for (var i = 0; i < first.length; i++) {
      final altered = Uint8List.fromList(first)..[i] ^= 1;
      expect(() => two.receive.decrypt(altered), refused);
    }
    expect(two.receive.decrypt(first), [1, 2, 3]);
    expect(() => two.receive.decrypt(first), refused);
    expect(() => two.receive.decrypt(Uint8List(15)), refused);
    expect(two.receive.decrypt(second), [4, 5, 6]);
  });

  test('the typed code is stretched by the standard HKDF', () async {
    final expected = await Hkdf(hmac: Hmac.sha256(), outputLength: 32)
        .deriveKey(
          secretKey: SecretKey('48279153'.codeUnits),
          nonce: 'pecule pairing code v1'.codeUnits,
          info: 'psk'.codeUnits,
        );
    expect(pskOfCode('4827-9153'), await expected.extractBytes());
    expect(pskOfCode(' 4827 9153 '), pskOfCode('48279153'));
  });
}
