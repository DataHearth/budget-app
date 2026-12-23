import 'dart:async';
import 'dart:io';

import 'address.dart';
import 'endpoint.dart';
import 'exchange.dart';
import 'pairing.dart';
import 'problem.dart';
import 'sync_store.dart';
import 'wire.dart';

/// What becomes of the exchanges that paired devices start. Calls that prove
/// no pair key leave no trace here: anyone on the network can place them.
sealed class IncomingSync {
  const IncomingSync(this.device);

  final PairedDevice device;
}

class IncomingStarted extends IncomingSync {
  const IncomingStarted(super.device);
}

class IncomingDone extends IncomingSync {
  IncomingDone(this.report) : super(report.device);

  final SyncReport report;
}

class IncomingFailed extends IncomingSync {
  const IncomingFailed(super.device, this.problem);

  final SyncProblem problem;
}

/// Answers the other devices: exchanges with those that are paired, pairings
/// while an [offer] is open.
class SyncListener {
  SyncListener(
    this.endpoint, {
    this.preferredPort = SyncAddress.defaultPort,
    this.maxConnections = 16,
    InternetAddress? bindTo,
  }) : _bindTo = bindTo ?? InternetAddress.anyIPv4;

  final SyncEndpoint endpoint;
  final int preferredPort;

  /// Past this many at once, a caller is dropped before it says anything.
  final int maxConnections;
  final InternetAddress _bindTo;

  /// What pairs the devices that call. Without one, or once it is closed,
  /// every pairing is refused. The caller closes it.
  PairingOffer? offer;

  ServerSocket? _server;
  final _wires = <WireConnection, String?>{};
  final _serving = <Future<void>>{};
  final _incoming = StreamController<IncomingSync>.broadcast();
  Future<void> _turn = Future.value();

  Stream<IncomingSync> get incoming => _incoming.stream;

  /// Null while stopped.
  int? get port => _server?.port;

  /// Opens [preferredPort], or any free port when it is taken, and returns
  /// it. Does nothing when already open. Throws a [SyncException].
  Future<int> start() => _inTurn(() async {
    if (_server case final server?) return server.port;
    final server = _server = await _bind();
    server.listen(_accept, onError: (_) {});
    return endpoint.port = server.port;
  });

  /// Closes the port and every connection, and returns once they are gone.
  /// [start] opens it again.
  Future<void> stop() => _inTurn(() async {
    final server = _server;
    if (server == null) return;
    _server = null;
    endpoint.port = null;
    await server.close();
    for (final wire in _wires.keys.toList()) {
      wire.abort(const SyncException(SyncProblem.cancelled));
    }
    await Future.wait(_serving.toList());
  });

  /// Cuts the exchanges under way with a device, when the user removes it.
  void drop(String deviceId) {
    for (final MapEntry(key: wire, value: id) in _wires.entries.toList()) {
      if (id == deviceId) {
        wire.abort(const SyncException(SyncProblem.cancelled));
      }
    }
  }

  Future<T> _inTurn<T>(Future<T> Function() work) {
    final done = _turn.then((_) => work());
    _turn = done.then<void>((_) {}, onError: (_) {});
    return done;
  }

  Future<ServerSocket> _bind() async {
    try {
      return await ServerSocket.bind(_bindTo, preferredPort);
    } on SocketException {
      try {
        return await ServerSocket.bind(_bindTo, 0);
      } on SocketException catch (error) {
        throw SyncException(SyncProblem.cannotListen, error);
      }
    }
  }

  void _accept(Socket socket) {
    if (_server == null || _wires.length >= maxConnections) {
      socket.done.ignore();
      socket.destroy();
      return;
    }
    final wire = WireConnection(socket, endpoint.timeouts);
    _wires[wire] = null;
    late final Future<void> serving;
    serving = _serve(wire).whenComplete(() {
      _wires.remove(wire);
      _serving.remove(serving);
    });
    _serving.add(serving);
  }

  /// Never throws: a connection that goes wrong concerns nobody else.
  Future<void> _serve(WireConnection wire) async {
    try {
      final host = wire.remoteHost;
      final Prelude prelude;
      try {
        prelude = await Prelude.read(wire, endpoint.timeouts.handshake);
      } on SyncException catch (error) {
        if (error.problem == SyncProblem.unsupportedVersion) {
          await refuseConnection(wire, error.problem);
        }
        return;
      }
      if (prelude.mode == PreludeMode.session) {
        await _session(wire, prelude, host);
      } else if (offer case final offer?) {
        await offer.serve(wire, prelude, host);
      } else {
        await refuseConnection(wire, SyncProblem.noOffer);
      }
    } catch (_) {
      // Reported where it matters: the offer and [incoming].
    } finally {
      wire.abort(const SyncException(SyncProblem.connectionLost));
    }
  }

  Future<void> _session(
    WireConnection wire,
    Prelude prelude,
    String? host,
  ) async {
    // Before it proves anything: removed meanwhile, the device must not get
    // in with the key read below.
    _wires[wire] = prelude.deviceId;
    final device = [
      for (final device in await endpoint.store.devices())
        if (device.info.id == prelude.deviceId) device,
    ].firstOrNull;
    if (device == null) {
      final elsewhere = await endpoint.store.pairedElsewhere(prelude.deviceId!);
      return refuseConnection(
        wire,
        elsewhere ? SyncProblem.otherBudget : SyncProblem.unknownDevice,
      );
    }
    final channel = await acceptChannel(wire, prelude, device.key);
    try {
      final report = await exchange(
        endpoint,
        channel,
        device,
        dialled: false,
        callerHost: host,
        onStarted: () => _incoming.add(IncomingStarted(device)),
      );
      _incoming.add(IncomingDone(report));
    } on SyncException catch (error) {
      if (channel.isProven) {
        _incoming.add(IncomingFailed(device, error.problem));
      }
    }
  }
}
