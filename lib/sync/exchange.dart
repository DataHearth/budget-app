import '../data/database.dart';
import 'address.dart';
import 'dialler.dart';
import 'endpoint.dart';
import 'hashing.dart';
import 'hello.dart';
import 'problem.dart';
import 'sync_store.dart';
import 'wire.dart';

/// How far an exchange got, in operations.
class SyncProgress {
  const SyncProgress({
    this.sent = 0,
    this.toSend = 0,
    this.received = 0,
    this.toReceive = 0,
  });

  final int sent;

  /// What there was to send in all when the sending began.
  final int toSend;
  final int received;
  final int toReceive;
}

/// An exchange that went through.
class SyncReport {
  const SyncReport({
    required this.device,
    required this.sent,
    required this.received,
  });

  /// The other device, as it was saved at the end.
  final PairedDevice device;
  final int sent;
  final int received;
}

/// Calls [device] and exchanges with it, trying [found], where discovery sees
/// it, before the addresses it last answered at. [onConnected] is called once
/// it proved to be there. Throws a [SyncException].
Future<SyncReport> syncWith(
  SyncEndpoint endpoint,
  PairedDevice device, {
  List<SyncAddress> found = const [],
  SyncCancel? cancel,
  void Function()? onConnected,
  void Function(SyncProgress)? onProgress,
}) async {
  final self = await endpoint.store.self();
  final dialled = await dial(
    {
      ...found,
      for (final address in device.addresses) ?SyncAddress.tryParse(address),
    }.toList(),
    prelude: Prelude(PreludeMode.session, self.id),
    psk: device.key,
    timeouts: endpoint.timeouts,
    cancel: cancel,
  );
  final channel = dialled.channel;
  if (cancel != null && cancel.isCancelled) {
    channel.wire.abort(const SyncException(SyncProblem.cancelled));
    cancel.check();
  }
  onConnected?.call();
  Future<SyncReport> run() => exchange(
    endpoint,
    channel,
    device,
    dialled: true,
    address: dialled.address,
    onProgress: onProgress,
  );
  if (cancel == null) return run();
  return cancel.during(
    () => channel.wire.abort(const SyncException(SyncProblem.cancelled)),
    run,
  );
}

/// The exchange itself, over an open channel, which it closes. The side that
/// [dialled] sends first. The other end is remembered at the [address] it was
/// dialled at or, when it called, at its [callerHost] and the port it says it
/// listens on. [onStarted] is called once both ends agree to go on.
Future<SyncReport> exchange(
  SyncEndpoint endpoint,
  SecureChannel channel,
  PairedDevice device, {
  required bool dialled,
  SyncAddress? address,
  String? callerHost,
  void Function()? onStarted,
  void Function(SyncProgress)? onProgress,
}) {
  return channel.guard(() async {
    final report = await _Exchange(
      endpoint,
      channel,
      onStarted,
      onProgress,
    ).run(device, dialled, address, callerHost);
    await channel.close();
    return report;
  });
}

class _Exchange {
  _Exchange(this.endpoint, this.channel, this.onStarted, this.onProgress);

  static const _maxOps = 500;

  /// In characters, after which a chunk is cut short of [_maxOps].
  static const _chunkSize = 512 * 1024;

  /// In bytes, once inflated. Leaves room for a single long operation.
  static const _chunkLimit = 16 * 1024 * 1024;

  final SyncEndpoint endpoint;
  final SecureChannel channel;
  final void Function()? onStarted;
  final void Function(SyncProgress)? onProgress;
  var _sent = 0, _toSend = 0, _received = 0, _toReceive = 0;

  SyncStore get store => endpoint.store;

  Future<SyncReport> run(
    PairedDevice device,
    bool dialled,
    SyncAddress? address,
    String? callerHost,
  ) async {
    final hello = await greet(endpoint, channel, vector: await store.vector());
    if (hello.device.id != device.info.id) {
      throw const SyncException(SyncProblem.unknownDevice);
    }
    onStarted?.call();
    if (dialled) {
      await _sendOps(hello.vector);
      await _receiveOps();
    } else {
      await _receiveOps();
      await _sendOps(hello.vector);
    }
    final known = await _swapFinalVectors(dialled);
    final port = hello.port;
    if (address == null && callerHost != null && port != null) {
      address = SyncAddress(callerHost, port);
    }
    return SyncReport(
      device: await _record(device, hello.device, address, known),
      sent: _sent,
      received: _received,
    );
  }

  /// One chunk at a time, each acknowledged once merged: otherwise the
  /// buffers of the network would take minutes of merging in advance, and no
  /// timeout could tell a slow device from a dead one.
  Future<void> _sendOps(VersionVector theirs) async {
    final known = {...theirs};
    _toSend = await store.countAfter(known);
    _tell();
    while (true) {
      final ops = _cut(await store.opsAfter(known, limit: _maxOps));
      if (ops.isEmpty) break;
      final left = _toSend - _sent - ops.length;
      await channel.send({
        't': 'ops',
        'ops': [for (final op in ops) encodeOp(op)],
        'left': left < 0 ? 0 : left,
      }, compress: true);
      await channel.receive('merged', timeout: channel.timeouts.work);
      for (final op in ops) {
        known[nodeOf(op.id)] = op.id;
      }
      _sent += ops.length;
      _tell();
    }
    await channel.send({'t': 'done'});
  }

  static List<Op> _cut(List<Op> ops) {
    var size = 0;
    for (final (index, op) in ops.indexed) {
      size += op.value.length + 200;
      if (size > _chunkSize && index > 0) return ops.sublist(0, index);
    }
    return ops;
  }

  /// Leaves [SyncStore.afterMerge] out when the exchange is cut: what the
  /// store then does on its own could contradict the operations still to come.
  Future<void> _receiveOps() async {
    while (true) {
      final message = await channel.receiveAny(
        const {'ops', 'done'},
        limit: _chunkLimit,
        timeout: channel.timeouts.work,
      );
      if (message['t'] == 'done') break;
      final (ops, left) = parsing(
        () => (parseOps(message['ops']), message['left'] as int),
      );
      if (ops.isEmpty) throw const SyncException(SyncProblem.protocol);
      await store.merge(ops);
      _received += ops.length;
      _toReceive = _received + left;
      _tell();
      await channel.send({'t': 'merged'});
    }
    if (_received > 0) await store.afterMerge();
  }

  Future<VersionVector> _swapFinalVectors(bool dialled) async {
    Future<void> tell() async => channel.send({
      't': 'end',
      'vector': await store.vector(),
    }, compress: true);

    if (dialled) await tell();
    final message = await channel.receive(
      'end',
      limit: maxVectorMessage,
      timeout: channel.timeouts.work,
    );
    if (!dialled) await tell();
    return parsing(() => parseVector(message['vector']));
  }

  Future<PairedDevice> _record(
    PairedDevice device,
    DeviceInfo info,
    SyncAddress? address,
    VersionVector known,
  ) async {
    // Read again: the user may have removed the device meanwhile, and saving
    // it would bring it back.
    final saved = [
      for (final other in await store.devices())
        if (other.info.id == device.info.id && sameBytes(other.key, device.key))
          other,
    ].firstOrNull;
    final where = address?.toString();
    final updated = (saved ?? device).copyWith(
      info: info,
      addresses: {?where, ...(saved ?? device).addresses}.take(4).toList(),
      lastSync: endpoint.now(),
      known: known,
    );
    if (saved != null) await store.saveDevice(updated);
    return updated;
  }

  void _tell() => onProgress?.call(
    SyncProgress(
      sent: _sent,
      toSend: _toSend < _sent ? _sent : _toSend,
      received: _received,
      toReceive: _toReceive,
    ),
  );
}
