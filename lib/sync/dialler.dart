import 'dart:async';
import 'dart:io';

import 'address.dart';
import 'endpoint.dart';
import 'problem.dart';
import 'wire.dart';

/// Tries [addresses] one after the other, until one of them completes the
/// handshake. An address that answers without the right [psk] is somebody
/// else's, and the next one is tried. Throws a [SyncException] with the most
/// telling of the problems met.
Future<({SecureChannel channel, SyncAddress address})> dial(
  List<SyncAddress> addresses, {
  required Prelude prelude,
  required List<int> psk,
  required SyncTimeouts timeouts,
  SyncCancel? cancel,
}) async {
  cancel ??= SyncCancel();
  var worst = const SyncException(SyncProblem.unreachable);
  for (final address in addresses) {
    try {
      final socket = await _connect(address, timeouts.connect, cancel);
      final wire = WireConnection(socket, timeouts);
      try {
        final channel = await cancel.during(
          () => wire.abort(const SyncException(SyncProblem.cancelled)),
          () => openChannel(wire, prelude, psk),
        );
        return (channel: channel, address: address);
      } catch (_) {
        wire.abort(const SyncException(SyncProblem.connectionLost));
        rethrow;
      }
    } on SyncException catch (error) {
      cancel.check();
      if (_weight(error.problem) > _weight(worst.problem)) worst = error;
    }
  }
  throw worst;
}

int _weight(SyncProblem problem) => switch (problem) {
  SyncProblem.unreachable => 0,
  SyncProblem.timeout || SyncProblem.connectionLost => 1,
  SyncProblem.protocol => 2,
  // What a device answers to one it has never met, such as itself.
  SyncProblem.unknownDevice || SyncProblem.noOffer => 3,
  _ => 4,
};

Future<Socket> _connect(
  SyncAddress address,
  Duration timeout,
  SyncCancel cancel,
) async {
  final result = Completer<Socket>();
  void fail(SyncProblem problem, [Object? cause]) {
    if (!result.isCompleted) {
      result.completeError(SyncException(problem, cause));
    }
  }

  ConnectionTask<Socket>? task;
  final timer = Timer(timeout, () => fail(SyncProblem.unreachable));
  try {
    return await cancel.during(() => fail(SyncProblem.cancelled), () {
      Socket.startConnect(address.host, address.port)
          .then((started) {
            task = started;
            if (result.isCompleted) started.cancel();
            return started.socket;
          })
          .then((socket) {
            if (result.isCompleted) {
              socket.destroy();
            } else {
              result.complete(socket);
            }
          }, onError: (Object error) => fail(SyncProblem.unreachable, error));
      return result.future;
    });
  } on SyncException {
    task?.cancel();
    rethrow;
  } finally {
    timer.cancel();
  }
}
