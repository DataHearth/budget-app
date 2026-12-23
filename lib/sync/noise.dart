import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

import 'hashing.dart';

/// `Noise_NNpsk0_25519_ChaChaPoly_SHA256`, as revision 34 of the Noise
/// specification defines it (https://noiseprotocol.org/noise.html). The names
/// of the operations are those of the specification.
///
///     -> psk, e
///     <- e, ee
class NoiseHandshake {
  NoiseHandshake._(
    this._initiator,
    this._ephemeral,
    this._psk,
    List<int> prologue,
  ) : _hash = sha256(ascii.encode(protocolName)) {
    // The name is longer than the 32 bytes of a hash, hence hashed.
    _chainingKey = _hash;
    _mixHash(prologue);
  }

  /// [ephemeral] is the private key to use instead of a random one: only the
  /// test vectors may set it.
  static Future<NoiseHandshake> start({
    required bool initiator,
    required List<int> psk,
    required List<int> prologue,
    List<int>? ephemeral,
  }) async {
    if (psk.length != keyLength) {
      throw ArgumentError.value(psk.length, 'psk', 'must be 32 bytes');
    }
    final pair = ephemeral == null
        ? await _x25519.newKeyPair()
        : await _x25519.newKeyPairFromSeed(ephemeral);
    return NoiseHandshake._(initiator, await pair.extract(), psk, prologue);
  }

  static const protocolName = 'Noise_NNpsk0_25519_ChaChaPoly_SHA256';
  static const keyLength = 32;

  /// Either handshake message without a payload: a public key and a tag.
  static const messageLength = keyLength + NoiseCipher.tagLength;

  static const _x25519 = DartX25519();

  final bool _initiator;
  final SimpleKeyPairData _ephemeral;
  final List<int> _psk;
  Uint8List _hash;
  late Uint8List _chainingKey;
  NoiseCipher? _cipher;
  var _step = 0;

  /// Unique to this handshake once both messages went through: it covers
  /// everything either side sent, both public keys included.
  Uint8List get handshakeHash {
    if (_step != 2) throw StateError('the handshake is not over');
    return _hash;
  }

  Uint8List writeMessage([List<int> payload = const []]) {
    _advance(writing: true);
    if (_initiator) _mixKeyAndHash(_psk);
    final public = _ephemeral.publicKey.bytes;
    _mixPublic(public);
    if (!_initiator) _mixKey(_shared(_remote!));
    return _concat([public, _encryptAndHash(payload)]);
  }

  /// Throws [NoiseException] when the other end does not hold the same psk or
  /// prologue, after which this handshake is of no use.
  Uint8List readMessage(Uint8List message) {
    _advance(writing: false);
    if (message.length < messageLength) {
      throw const NoiseException('message too short');
    }
    if (!_initiator) _mixKeyAndHash(_psk);
    final public = Uint8List.fromList(message.sublist(0, keyLength));
    _remote = public;
    _mixPublic(public);
    if (_initiator) _mixKey(_shared(public));
    return _decryptAndHash(Uint8List.sublistView(message, keyLength));
  }

  /// The ciphers of this end, once both messages went through.
  ({NoiseCipher send, NoiseCipher receive}) split() {
    if (_step != 2) throw StateError('the handshake is not over');
    final keys = _hkdf(_chainingKey, const [], 2);
    final first = NoiseCipher(keys[0]);
    final second = NoiseCipher(keys[1]);
    return _initiator
        ? (send: first, receive: second)
        : (send: second, receive: first);
  }

  Uint8List? _remote;

  void _advance({required bool writing}) {
    if (_step > 1 || writing != (_initiator == (_step == 0))) {
      throw StateError('handshake message out of turn');
    }
    _step++;
  }

  Uint8List _shared(Uint8List remote) {
    // The specification advises against rejecting the public keys that give
    // an all-zero secret: they are part of the hash, like any other.
    final secret = _x25519.sharedSecretSync(
      keyPairData: _ephemeral,
      remotePublicKey: SimplePublicKey(remote, type: KeyPairType.x25519),
    );
    return Uint8List.fromList((secret as SecretKeyData).bytes);
  }

  /// The `e` token. With a psk, the specification also mixes the key in.
  void _mixPublic(List<int> public) {
    _mixHash(public);
    _mixKey(public);
  }

  void _mixHash(List<int> data) => _hash = sha256(_concat([_hash, data]));

  void _mixKey(List<int> input) {
    final keys = _hkdf(_chainingKey, input, 2);
    _chainingKey = keys[0];
    _cipher = NoiseCipher(keys[1]);
  }

  void _mixKeyAndHash(List<int> input) {
    final keys = _hkdf(_chainingKey, input, 3);
    _chainingKey = keys[0];
    _mixHash(keys[1]);
    _cipher = NoiseCipher(keys[2]);
  }

  Uint8List _encryptAndHash(List<int> plain) {
    final sealed = _cipher!.encrypt(plain, ad: _hash);
    _mixHash(sealed);
    return sealed;
  }

  Uint8List _decryptAndHash(Uint8List sealed) {
    final plain = _cipher!.decrypt(sealed, ad: _hash);
    _mixHash(sealed);
    return plain;
  }

  static List<Uint8List> _hkdf(List<int> key, List<int> input, int outputs) {
    final temporary = hmacSha256(key, input);
    final result = <Uint8List>[];
    var last = Uint8List(0);
    for (var i = 1; i <= outputs; i++) {
      last = hmacSha256(
        temporary,
        _concat([
          last,
          [i],
        ]),
      );
      result.add(last);
    }
    return result;
  }
}

/// A `CipherState`: one key, and a nonce that counts the messages. A message
/// altered, replayed, dropped or out of order therefore fails to decrypt.
class NoiseCipher {
  NoiseCipher(List<int> key) : _key = SecretKeyData(key);

  static const tagLength = 16;
  static const _chacha = DartChacha20.poly1305Aead();

  /// The specification stops at 2^64 - 2. This is as far as every platform
  /// counts exactly, and no connection gets anywhere near.
  static const _lastNonce = 0x1fffffffffffff;

  final SecretKeyData _key;
  var _nonce = 0;

  Uint8List encrypt(List<int> plain, {List<int> ad = const []}) {
    final box = _chacha.encryptSync(
      plain,
      secretKey: _key,
      nonce: _nonceBytes(),
      aad: ad,
    );
    _nonce++;
    return box.concatenation(nonce: false);
  }

  Uint8List decrypt(Uint8List sealed, {List<int> ad = const []}) {
    if (sealed.length < tagLength) {
      throw const NoiseException('message too short');
    }
    final end = sealed.length - tagLength;
    final List<int> plain;
    try {
      plain = _chacha.decryptSync(
        SecretBox(
          Uint8List.sublistView(sealed, 0, end),
          nonce: _nonceBytes(),
          mac: Mac(Uint8List.sublistView(sealed, end)),
        ),
        secretKey: _key,
        aad: ad,
      );
    } on SecretBoxAuthenticationError {
      throw const NoiseException('authentication failed');
    }
    _nonce++;
    return plain is Uint8List ? plain : Uint8List.fromList(plain);
  }

  Uint8List _nonceBytes() {
    if (_nonce > _lastNonce) throw const NoiseException('nonces exhausted');
    return Uint8List(12)
      ..buffer.asByteData().setUint32(4, _nonce & 0xffffffff, Endian.little)
      ..buffer.asByteData().setUint32(8, _nonce ~/ 0x100000000, Endian.little);
  }
}

class NoiseException implements Exception {
  const NoiseException(this.message);

  final String message;

  @override
  String toString() => 'NoiseException($message)';
}

Uint8List _concat(List<List<int>> parts) {
  final builder = BytesBuilder(copy: false);
  for (final part in parts) {
    builder.add(part);
  }
  return builder.takeBytes();
}
