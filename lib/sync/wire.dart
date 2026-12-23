import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'endpoint.dart';
import 'noise.dart';
import 'problem.dart';

/// How a connection proves itself, which decides the psk of the handshake.
enum PreludeMode { session, qr, code, discovery }

/// The only bytes sent in clear, by the side that dials, before anything
/// else. They are the prologue of the handshake: altering them breaks it.
///
///     "PCL1" | mode, 1 byte | for a session: length, 1 byte | device id
class Prelude {
  const Prelude(this.mode, [this.deviceId]);

  static const _magic = [0x50, 0x43, 0x4c, 0x31];
  static final deviceIdPattern = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

  final PreludeMode mode;

  /// Who is calling, for a session only.
  final String? deviceId;

  Uint8List encode() {
    final id = ascii.encode(deviceId ?? '');
    return Uint8List.fromList([
      ..._magic,
      mode.index,
      if (mode == PreludeMode.session) ...[id.length, ...id],
    ]);
  }

  static Future<Prelude> read(WireConnection wire, Duration timeout) async {
    final head = await wire.read(5, timeout);
    for (var i = 0; i < 3; i++) {
      if (head[i] != _magic[i]) throw const SyncException(SyncProblem.protocol);
    }
    if (head[3] != _magic[3] || head[4] >= PreludeMode.values.length) {
      throw const SyncException(SyncProblem.unsupportedVersion);
    }
    final mode = PreludeMode.values[head[4]];
    if (mode != PreludeMode.session) return Prelude(mode);
    final length = (await wire.read(1, timeout)).single;
    final id = latin1.decode(await wire.read(length, timeout));
    if (!deviceIdPattern.hasMatch(id)) {
      throw const SyncException(SyncProblem.protocol);
    }
    return Prelude(mode, id);
  }
}

/// A socket read and written by exact amounts, with a limit on every wait.
/// It dies on the first failure, and every pending wait then ends with it.
class WireConnection {
  WireConnection(this._socket, this.timeouts)
    : _input = StreamIterator(_socket) {
    // Errors reach the pending read or write: this future only repeats them.
    _socket.done.ignore();
    try {
      remoteHost = _socket.remoteAddress.address;
      _socket.setOption(SocketOption.tcpNoDelay, true);
    } on SocketException {
      // Already closed by the other end: the first read tells.
    }
  }

  static const maxFrame = 65535;

  final Socket _socket;
  final SyncTimeouts timeouts;

  /// Null when the other end was gone before it could be told.
  String? remoteHost;

  /// Pulls one chunk at a time, so that what is not read stays in the
  /// buffers of the system and slows the sender down.
  final StreamIterator<Uint8List> _input;
  var _chunk = Uint8List(0);
  final _waiting = <void Function(SyncException)>{};
  SyncException? _failure;

  bool get isDead => _failure != null;

  /// Drops the connection at once. Pending and later waits fail with
  /// [failure], unless another failure came first.
  void abort(SyncException failure) {
    _fail(failure);
    _socket.destroy();
  }

  void _fail(SyncException failure) {
    if (_failure != null) return;
    _failure = failure;
    for (final fail in _waiting.toList()) {
      fail(failure);
    }
  }

  Future<T> _bounded<T>(Future<T> Function() work, Duration limit) {
    if (_failure case final failure?) return Future.error(failure);
    final done = Completer<T>();
    void fail(SyncException failure) {
      if (!done.isCompleted) done.completeError(failure);
    }

    _waiting.add(fail);
    final timer = Timer(
      limit,
      () => abort(const SyncException(SyncProblem.timeout)),
    );
    work().then(
      (value) {
        if (!done.isCompleted) done.complete(value);
      },
      onError: (Object error) =>
          abort(SyncException(SyncProblem.connectionLost, error)),
    );
    return done.future.whenComplete(() {
      timer.cancel();
      _waiting.remove(fail);
    });
  }

  Future<Uint8List> read(int length, Duration timeout) =>
      _bounded(() => _read(length), timeout);

  /// A connection that ends while something is expected was cut: a proper end
  /// is always announced by a message.
  Future<Uint8List> _read(int length) async {
    final result = Uint8List(length);
    var filled = 0;
    while (filled < length) {
      if (_chunk.isEmpty) {
        if (!await _pull()) throw const SocketException.closed();
        continue;
      }
      final taken = _chunk.length < length - filled
          ? _chunk.length
          : length - filled;
      result.setRange(filled, filled + taken, _chunk);
      filled += taken;
      _chunk = Uint8List.sublistView(_chunk, taken);
    }
    return result;
  }

  Future<bool>? _pulling;

  /// Shared between a read left pending and [finish], since the iterator only
  /// takes one call at a time.
  Future<bool> _pull() => _pulling ??= () async {
    try {
      final more = await _input.moveNext();
      if (more) _chunk = _input.current;
      return more;
    } finally {
      _pulling = null;
    }
  }();

  /// Reads one frame: its length on two bytes, big-endian, then its content.
  /// [timeout] covers the whole of it, however slowly it trickles in.
  Future<Uint8List> readFrame(Duration timeout) => _bounded(() async {
    final head = await _read(2);
    return _read(head[0] << 8 | head[1]);
  }, timeout);

  Future<void> write(List<int> bytes, Duration timeout) =>
      _bounded<void>(() async {
        _socket.add(bytes);
        await _socket.flush();
      }, timeout);

  Future<void> writeFrame(List<int> content, Duration timeout) {
    assert(content.length <= maxFrame);
    return write(
      Uint8List(content.length + 2)
        ..[0] = content.length >> 8
        ..[1] = content.length & 0xff
        ..setAll(2, content),
      timeout,
    );
  }

  /// Ends the connection once the other end has read everything: destroying
  /// the socket right away may reset the connection, and lose the last
  /// message on its way. Pending waits fail with [problem].
  Future<void> finish([
    SyncProblem problem = SyncProblem.connectionLost,
  ]) async {
    if (isDead) return;
    _fail(SyncException(problem));
    try {
      await () async {
        await _socket.close();
        while (await _pull()) {}
      }().timeout(timeouts.linger);
    } catch (_) {
      // Whatever happens now, the conversation was over.
    } finally {
      _socket.destroy();
    }
  }
}

/// What the called side answers in clear, in a one-byte frame, instead of its
/// handshake message. Anyone on the path can forge it: it may explain a
/// failure to the user, never cause a change.
const _refusals = [
  SyncProblem.unknownDevice,
  SyncProblem.wrongKey,
  SyncProblem.noOffer,
  SyncProblem.wrongCode,
  SyncProblem.busy,
  SyncProblem.tooManyAttempts,
  SyncProblem.unsupportedVersion,
  SyncProblem.otherBudget,
];

Future<void> refuseConnection(WireConnection wire, SyncProblem problem) async {
  await wire.writeFrame([
    _refusals.indexOf(problem) + 1,
  ], wire.timeouts.handshake);
  await wire.finish();
}

/// Opens the encrypted channel from the side that dialled.
Future<SecureChannel> openChannel(
  WireConnection wire,
  Prelude prelude,
  List<int> psk,
) async {
  final limit = wire.timeouts.handshake;
  final prologue = prelude.encode();
  final noise = await NoiseHandshake.start(
    initiator: true,
    psk: psk,
    prologue: prologue,
  );
  await wire.write(prologue, limit);
  await wire.writeFrame(noise.writeMessage(), limit);
  final answer = await wire.readFrame(limit);
  if (answer.length == 1) {
    final refusal = answer.single - 1;
    throw SyncException(
      refusal >= 0 && refusal < _refusals.length
          ? _refusals[refusal]
          : SyncProblem.protocol,
    );
  }
  if (answer.length != NoiseHandshake.messageLength) {
    throw const SyncException(SyncProblem.protocol);
  }
  try {
    noise.readMessage(answer);
  } on NoiseException catch (error) {
    throw SyncException(_wrongPsk(prelude.mode), error);
  }
  return SecureChannel._(wire, noise);
}

/// Opens the encrypted channel from the side that was called, whose [prelude]
/// is read already. [admit] is asked just before the psk is tried, with
/// nothing in between: the problem it returns turns the connection away.
/// [onWrongPsk] may say what to answer instead of the usual problem, and
/// [onAccepted] gets the channel before anything else can happen.
Future<SecureChannel> acceptChannel(
  WireConnection wire,
  Prelude prelude,
  List<int> psk, {
  SyncProblem? Function()? admit,
  SyncProblem? Function()? onWrongPsk,
  void Function(SecureChannel)? onAccepted,
}) async {
  final limit = wire.timeouts.handshake;
  final first = await wire.readFrame(limit);
  if (first.length != NoiseHandshake.messageLength) {
    throw const SyncException(SyncProblem.protocol);
  }
  final noise = await NoiseHandshake.start(
    initiator: false,
    psk: psk,
    prologue: prelude.encode(),
  );
  var problem = admit?.call();
  if (problem == null) {
    try {
      noise.readMessage(first);
    } on NoiseException {
      problem = onWrongPsk?.call() ?? _wrongPsk(prelude.mode);
    }
  }
  if (problem != null) {
    await refuseConnection(wire, problem);
    throw SyncException(problem);
  }
  final second = noise.writeMessage();
  final channel = SecureChannel._(wire, noise);
  onAccepted?.call(channel);
  await wire.writeFrame(second, limit);
  return channel;
}

SyncProblem _wrongPsk(PreludeMode mode) => switch (mode) {
  PreludeMode.session => SyncProblem.wrongKey,
  _ => SyncProblem.wrongCode,
};

typedef Message = Map<String, Object?>;

/// Exchanges JSON messages, each with its type under `t`, over an established
/// handshake. A message spans as many frames as it needs; each frame starts,
/// under the encryption, with one byte of flags.
class SecureChannel {
  factory SecureChannel._(WireConnection wire, NoiseHandshake noise) {
    final ciphers = noise.split();
    return SecureChannel._with(
      wire,
      noise.handshakeHash,
      ciphers.send,
      ciphers.receive,
    );
  }

  SecureChannel._with(
    this.wire,
    this.handshakeHash,
    this._sender,
    this._receiver,
  );

  static const _last = 1;
  static const _gzipped = 2;
  static const _perFrame = WireConnection.maxFrame - NoiseCipher.tagLength - 1;

  /// Enough for any message but those that carry operations.
  static const smallMessage = 16 * 1024;
  static const _stop = 'stop';

  final WireConnection wire;
  final Uint8List handshakeHash;
  final NoiseCipher _sender;
  final NoiseCipher _receiver;
  Future<void> _sending = Future.value();
  var _proven = false;
  var _stopped = false;

  SyncTimeouts get timeouts => wire.timeouts;

  /// The other end has shown that it holds the keys. For the side that was
  /// called, the handshake alone does not: its first message can be replayed.
  bool get isProven => _proven;

  Future<void> send(Message message, {bool compress = false}) {
    // The nonces follow the order of the frames on the wire, so that a stop
    // sent while another message is going out has to wait for its turn.
    final sent = _sending.then((_) => _send(message, compress));
    _sending = sent.then<void>((_) {}, onError: (_) {});
    return sent;
  }

  Future<void> _send(Message message, bool compress) async {
    final json = utf8.encode(jsonEncode(message));
    final content = compress ? gzip.encode(json) : json;
    var start = 0;
    do {
      final left = content.length - start;
      final size = left < _perFrame ? left : _perFrame;
      final flags = (size == left ? _last : 0) | (compress ? _gzipped : 0);
      final frame = Uint8List(size + 1)
        ..[0] = flags
        ..setRange(1, size + 1, content, start);
      await wire.writeFrame(_sender.encrypt(frame), timeouts.step);
      start += size;
    } while (start < content.length);
  }

  Future<Message> receive(
    String type, {
    int limit = smallMessage,
    Duration? timeout,
  }) => receiveAny({type}, limit: limit, timeout: timeout);

  /// Waits for the next message, which must be of one of the [types]. [limit]
  /// bounds what it takes in memory, once inflated too. Only one call at a
  /// time.
  Future<Message> receiveAny(
    Set<String> types, {
    int limit = smallMessage,
    Duration? timeout,
  }) async {
    final message = await _receive(limit, timeout ?? timeouts.step);
    if (message['t'] == _stop) {
      _stopped = true;
      final problem = SyncProblem.values.asNameMap()[message['problem']];
      throw SyncException(problem?.mirrored ?? SyncProblem.connectionLost);
    }
    if (!types.contains(message['t'])) {
      throw SyncException(SyncProblem.protocol, 'expected $types');
    }
    return message;
  }

  Future<Message> _receive(int limit, Duration timeout) async {
    final watch = Stopwatch()..start();
    final content = BytesBuilder(copy: false);
    var gzipped = false;
    while (true) {
      final left = timeout - watch.elapsed;
      final sealed = await wire.readFrame(
        left.isNegative ? Duration.zero : left,
      );
      final Uint8List frame;
      try {
        frame = _receiver.decrypt(sealed);
        _proven = true;
      } on NoiseException catch (error) {
        final failure = SyncException(SyncProblem.tampered, error);
        wire.abort(failure);
        throw failure;
      }
      if (frame.isEmpty || frame[0] & ~(_last | _gzipped) != 0) {
        throw const SyncException(SyncProblem.protocol, 'bad frame');
      }
      final last = frame[0] & _last != 0;
      if (!last && frame.length == 1 ||
          content.length + frame.length - 1 > limit) {
        throw const SyncException(SyncProblem.protocol, 'message too long');
      }
      gzipped = frame[0] & _gzipped != 0;
      content.add(Uint8List.sublistView(frame, 1));
      if (last) break;
    }
    try {
      final bytes = content.takeBytes();
      final json = jsonDecode(
        utf8.decode(gzipped ? _inflate(bytes, limit) : bytes),
      );
      return json as Message;
    } on SyncException {
      rethrow;
    } catch (error) {
      throw SyncException(SyncProblem.protocol, error);
    }
  }

  static Uint8List _inflate(Uint8List bytes, int limit) {
    final output = _BoundedSink(limit);
    gzip.decoder.startChunkedConversion(output)
      ..add(bytes)
      ..close();
    return output.bytes.takeBytes();
  }

  /// Says goodbye, with the [problem] that ends the conversation if any, and
  /// leaves the other end the time to read it.
  Future<void> close([SyncProblem? problem]) async {
    if (wire.isDead) return;
    if (!_stopped) {
      _stopped = true;
      try {
        await send({'t': _stop, 'problem': ?problem?.name});
      } on SyncException {
        return;
      }
    }
    await wire.finish(problem ?? SyncProblem.connectionLost);
  }

  /// Runs [work], and tells the other end why when it fails.
  Future<T> guard<T>(Future<T> Function() work) async {
    try {
      return await work();
    } on SyncException catch (error) {
      await close(error.problem);
      rethrow;
    } catch (error) {
      await close(SyncProblem.storeFailed);
      throw SyncException(SyncProblem.storeFailed, error);
    }
  }
}

/// Stops an inflation as soon as it passes its limit, so that a small message
/// cannot fill the memory.
class _BoundedSink implements Sink<List<int>> {
  _BoundedSink(this.limit);

  final int limit;
  final bytes = BytesBuilder(copy: false);

  @override
  void add(List<int> data) {
    if (bytes.length + data.length > limit) {
      throw const SyncException(SyncProblem.protocol, 'message too long');
    }
    bytes.add(data);
  }

  @override
  void close() {}
}
