/// Why a pairing or an exchange stopped, always from the point of view of
/// this device.
enum SyncProblem {
  /// No address of the other device answered.
  unreachable,
  connectionLost,
  timeout,

  /// The other end does not speak the protocol, or broke its rules.
  protocol,

  /// A frame was altered, replayed, reordered or forged.
  tampered,

  /// The other device speaks another version of the protocol.
  unsupportedVersion,

  /// This device could not open a port to listen on.
  cannotListen,

  /// The two devices are not paired: at least one does not know the other.
  unknownDevice,

  /// The budget they share is not the one open on the other device.
  otherBudget,

  /// They know each other, but do not hold the same pair key.
  wrongKey,

  /// This device runs an older schema than the other one.
  localOutdated,
  peerOutdated,

  /// The clocks are more than a day apart.
  clockSkew,

  /// Both ends carry the same node id.
  sameDevice,

  /// This device already holds a budget, so it cannot join another.
  notEmpty,
  peerNotEmpty,

  /// What was scanned is not a pairing code of Pécule.
  badInvite,

  /// The other device is not showing its pairing dialog.
  noOffer,

  /// The offer is already dealing with another device.
  busy,
  wrongCode,
  tooManyAttempts,
  offerExpired,
  refused,
  cancelled,
  peerCancelled,

  /// Reading or writing the budget of this device failed.
  storeFailed,
  peerFailed;

  /// What this problem is called on the other device.
  SyncProblem get mirrored => switch (this) {
    localOutdated => peerOutdated,
    peerOutdated => localOutdated,
    notEmpty => peerNotEmpty,
    peerNotEmpty => notEmpty,
    cancelled => peerCancelled,
    storeFailed => peerFailed,
    _ => this,
  };
}

class SyncException implements Exception {
  const SyncException(this.problem, [this.cause]);

  final SyncProblem problem;

  /// The underlying error, for logs only.
  final Object? cause;

  @override
  String toString() =>
      'SyncException(${problem.name}${cause == null ? '' : ', $cause'})';
}
