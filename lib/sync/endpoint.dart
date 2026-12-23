import 'dart:async';

import 'problem.dart';
import 'sync_store.dart';

/// How long each kind of wait may last before the connection is dropped.
class SyncTimeouts {
  const SyncTimeouts({
    this.connect = const Duration(seconds: 3),
    this.handshake = const Duration(seconds: 5),
    this.step = const Duration(seconds: 15),
    this.work = const Duration(minutes: 1),
    this.decision = const Duration(minutes: 5),
    this.linger = const Duration(seconds: 2),
  });

  /// For one address to answer.
  final Duration connect;

  /// For each message up to the encrypted channel.
  final Duration handshake;

  /// For a message the other device has at hand.
  final Duration step;

  /// For a message that first takes the other device some work: reading or
  /// merging one chunk of operations.
  final Duration work;

  /// For the user to compare the codes.
  final Duration decision;

  /// For the other end to read the last message before the socket goes.
  final Duration linger;
}

/// This device, as the transport needs it.
class SyncEndpoint {
  SyncEndpoint({
    required this.store,
    DateTime Function()? now,
    this.timeouts = const SyncTimeouts(),
  }) : now = now ?? DateTime.now;

  final SyncStore store;
  final DateTime Function() now;
  final SyncTimeouts timeouts;

  /// The port the listener is open on, told to the other device so that it
  /// can call back; null when nothing listens.
  int? port;
}

/// Lets the caller of an operation give up on it.
class SyncCancel {
  final _callbacks = <void Function()>{};
  var _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    for (final callback in _callbacks.toList()) {
      callback();
    }
    _callbacks.clear();
  }

  void check() {
    if (_cancelled) throw const SyncException(SyncProblem.cancelled);
  }

  /// Runs [work], calling [onCancel] if the cancellation comes meanwhile.
  Future<T> during<T>(
    void Function() onCancel,
    Future<T> Function() work,
  ) async {
    check();
    _callbacks.add(onCancel);
    try {
      return await work();
    } finally {
      _callbacks.remove(onCancel);
    }
  }
}
