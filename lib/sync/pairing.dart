import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'address.dart';
import 'dialler.dart';
import 'endpoint.dart';
import 'exchange.dart';
import 'hashing.dart';
import 'hello.dart';
import 'invite.dart';
import 'problem.dart';
import 'sync_store.dart';
import 'wire.dart';

/// Where a pairing stands, on either side.
sealed class PairingState {
  const PairingState();
}

/// The offer waits for a device, or the joining device for its host.
class PairingWaiting extends PairingState {
  const PairingWaiting({this.lastProblem, this.held = false});

  /// What ended the previous attempt on this offer, if there was one.
  final SyncProblem? lastProblem;

  /// A device went away while its code showed, and no other is let in before
  /// [PairingOffer.reopen]. Otherwise someone on the network could cut the
  /// device being compared, and have its own code take the place of the other
  /// under the finger of the user.
  final bool held;
}

/// Both devices show [code], and the user says on each whether they match.
class PairingCompare extends PairingState {
  const PairingCompare(this.device, this.code, {this.asked = true});

  final DeviceInfo device;

  /// Six digits.
  final String code;

  /// Whether the user of this device has yet to answer. A joining device that
  /// scanned the QR code asks nothing: the host proved that it made it.
  final bool asked;
}

/// The devices are paired and saved. The first exchange is under way.
class PairingAccepted extends PairingState {
  const PairingAccepted(this.device, [this.progress = const SyncProgress()]);

  final PairedDevice device;
  final SyncProgress progress;
}

/// The end: the devices are paired, whatever became of the first exchange.
class PairingDone extends PairingState {
  const PairingDone(this.device, {this.report, this.syncProblem});

  final PairedDevice device;

  /// The first exchange, or null when [syncProblem] stopped it.
  final SyncReport? report;
  final SyncProblem? syncProblem;
}

/// The end, on the joining device only: the user said no on the host.
class PairingRefused extends PairingState {
  const PairingRefused();
}

/// The end, without a pairing.
class PairingFailed extends PairingState {
  const PairingFailed(this.problem);

  final SyncProblem problem;
}

/// A pairing seen as the sequence of its states.
abstract class Pairing {
  PairingState _state = const PairingWaiting();
  final _changes = StreamController<PairingState>.broadcast();
  final _finished = Completer<PairingState>();

  PairingState get state => _state;

  /// The current state, then every later one. Closes after the last.
  Stream<PairingState> get states => Stream.multi((listener) {
    listener.add(_state);
    if (_finished.isCompleted) {
      listener.close();
      return;
    }
    final changes = _changes.stream.listen(
      listener.add,
      onDone: listener.close,
    );
    listener.onCancel = changes.cancel;
  });

  /// Completes with the last state, and never with an error.
  Future<PairingState> get finished => _finished.future;

  void _enter(PairingState state) {
    if (_finished.isCompleted) return;
    _state = state;
    _changes.add(state);
  }

  void _end(PairingState state) {
    if (_finished.isCompleted) return;
    _enter(state);
    _finished.complete(state);
    unawaited(_changes.close());
  }

  /// Runs the first exchange on the [channel] of the pairing.
  Future<void> _firstExchange(
    SyncEndpoint endpoint,
    SecureChannel channel,
    PairedDevice device, {
    SyncAddress? dialled,
    String? callerHost,
  }) async {
    _enter(PairingAccepted(device));
    try {
      final report = await exchange(
        endpoint,
        channel,
        device,
        dialled: dialled != null,
        address: dialled,
        callerHost: callerHost,
        onProgress: (progress) => _enter(PairingAccepted(device, progress)),
      );
      _end(PairingDone(report.device, report: report));
    } on SyncException catch (error) {
      _end(PairingDone(device, syncProblem: error.problem));
    }
  }
}

/// What the device that holds the budget shows for another one to join: hand
/// it to the listener, which passes it the devices that call. Good for one
/// device, a few attempts and a while.
class PairingOffer extends Pairing {
  PairingOffer(
    this._endpoint, {
    int attempts = 5,
    Duration lifetime = const Duration(minutes: 15),
    Random? random,
  }) : _random = random ?? Random.secure(),
       _attemptsLeft = attempts {
    secret = _draw();
    code = _random.nextInt(100000000).toString().padLeft(8, '0');
    _expiry = Timer(lifetime, () {
      _expired = true;
      if (_active == null) _closeWith(SyncProblem.offerExpired);
    });
  }

  final SyncEndpoint _endpoint;
  final Random _random;

  /// What the QR code carries.
  late final Uint8List secret;

  /// The eight digits to type where there is no camera.
  late final String code;

  late final Timer _expiry;
  int _attemptsLeft;
  var _expired = false;
  var _open = true;
  var _held = false;

  /// Whether this user refused the last device: the other end can claim it.
  var _refused = false;
  SecureChannel? _active;
  Completer<bool>? _verdict;

  /// [code] as it is shown: `4827-9153`.
  String get codeText => '${code.substring(0, 4)}-${code.substring(4)}';

  bool get isOpen => _open;
  int get attemptsLeft => _attemptsLeft;

  /// The content of the QR code, given where this device listens.
  Future<PairingInvite> invite(List<SyncAddress> addresses) async =>
      PairingInvite(
        addresses: addresses,
        secret: secret,
        name: (await _endpoint.store.self()).name,
      );

  /// The user says that the code of [asked] shows on the other device too.
  /// Without effect once [asked] is no longer the [state].
  void accept(PairingCompare asked) {
    if (identical(asked, _state)) _decide(true);
  }

  /// The user says they do not match. The offer goes back to waiting.
  void refuse() => _decide(false);

  void _decide(bool accepted) {
    final verdict = _verdict;
    if (verdict == null || verdict.isCompleted) return;
    _refused = !accepted;
    verdict.complete(accepted);
  }

  /// Lets devices call again after [PairingWaiting.held].
  void reopen() {
    if (!_held || !_open) return;
    _held = false;
    _enter(const PairingWaiting());
  }

  /// Withdraws the offer, telling the device being paired if there is one.
  /// Past the acceptance this changes nothing: the pairing holds, and the
  /// first exchange goes on until done or the listener stops.
  Future<void> close() async {
    if (!_open) return;
    final active = _active;
    _closeWith(SyncProblem.cancelled);
    await active?.close(SyncProblem.cancelled);
  }

  void _closeWith(SyncProblem problem) {
    _open = false;
    _expiry.cancel();
    _end(PairingFailed(problem));
  }

  List<int> _psk(PreludeMode mode) => switch (mode) {
    PreludeMode.qr => secret,
    PreludeMode.code => pskOfCode(code),
    _ => discoveryPsk,
  };

  /// Deals with one device that calls to pair. For the listener.
  Future<void> serve(WireConnection wire, Prelude prelude, String? host) async {
    final SecureChannel channel;
    final PairedDevice device;
    try {
      channel = await acceptChannel(
        wire,
        prelude,
        _psk(prelude.mode),
        admit: () => !_open
            ? SyncProblem.noOffer
            : _active != null || _held
            ? SyncProblem.busy
            : null,
        onWrongPsk: () {
          _attemptFailed(SyncProblem.wrongCode);
          return _open ? null : SyncProblem.tooManyAttempts;
        },
        onAccepted: (channel) => _active = channel,
      );
      device = await channel.guard(() => _host(channel));
    } on SyncException catch (error) {
      if (_active?.wire == wire) _release(error.problem);
      rethrow;
    }
    _active = null;
    await _firstExchange(_endpoint, channel, device, callerHost: host);
  }

  void _release(SyncProblem problem) {
    final verdict = _verdict;
    _active = null;
    _verdict = null;
    if (!_open) return;
    _held = verdict != null && !_refused && problem != SyncProblem.cancelled;
    if (problem == SyncProblem.cancelled) {
      _enter(const PairingWaiting());
    } else {
      _attemptFailed(problem);
    }
    if (_open && _expired) _closeWith(SyncProblem.offerExpired);
  }

  void _attemptFailed(SyncProblem problem) {
    if (--_attemptsLeft <= 0) {
      _closeWith(SyncProblem.tooManyAttempts);
    } else {
      _enter(PairingWaiting(lastProblem: problem, held: _held));
    }
  }

  Future<PairedDevice> _host(SecureChannel channel) async {
    final timeouts = _endpoint.timeouts;
    final hello = await greet(_endpoint, channel);

    final nonce = _draw();
    await channel.send({
      't': 'commit',
      'hash': base64.encode(commitment(channel.handshakeHash, nonce)),
    });
    final answer = await channel.receive('nonce');
    final theirs = parsing(() => parseBytes(answer['nonce'], 32));
    await channel.send({'t': 'reveal', 'nonce': base64.encode(nonce)});

    _refused = false;
    final verdict = _verdict = Completer<bool>();
    final code = comparisonCode(channel.handshakeHash, nonce, theirs);
    _enter(PairingCompare(hello.device, code));
    // Reading already, to see the other device give up while the user looks
    // at the codes.
    final confirmed = channel.receive('confirm', timeout: timeouts.decision);
    final saved = confirmed.then(
      (_) => channel.receive('saved', timeout: timeouts.decision),
    );
    final accepted = await Future.any([
      verdict.future,
      saved.then<bool>((_) => throw const SyncException(SyncProblem.protocol)),
    ]);
    if (!accepted) throw const SyncException(SyncProblem.refused);
    _enter(PairingCompare(hello.device, code, asked: false));
    await confirmed;

    final device = PairedDevice(info: hello.device, key: _draw());
    await channel.send({'t': 'accept', 'key': base64.encode(device.key)});
    await saved.timeout(
      timeouts.step,
      onTimeout: () => throw const SyncException(SyncProblem.timeout),
    );
    // Closed meanwhile: the goodbye is on its way.
    if (!_open) throw const SyncException(SyncProblem.cancelled);
    // Consumed before saving, so that closing the offer meanwhile no longer
    // sends the other device away.
    _open = false;
    _expiry.cancel();
    try {
      await _endpoint.store.saveDevice(device);
    } catch (_) {
      _end(const PairingFailed(SyncProblem.storeFailed));
      rethrow;
    }
    try {
      await channel.send({'t': 'paired'});
    } on SyncException {
      // Saved is saved: the first exchange fails next, and says so.
    }
    return device;
  }

  Uint8List _draw() =>
      Uint8List.fromList([for (var i = 0; i < 32; i++) _random.nextInt(256)]);
}

/// The device that joins the budget of another. Starts at once.
class PairingJoin extends Pairing {
  /// From a scanned QR code.
  PairingJoin.scanned(SyncEndpoint endpoint, PairingInvite invite)
    : this._(endpoint, PreludeMode.qr, invite.addresses, invite.secret);

  /// From the address and the code typed by the user. The code may hold
  /// spaces and dashes.
  PairingJoin.typed(SyncEndpoint endpoint, SyncAddress address, String code)
    : this._(endpoint, PreludeMode.code, [address], pskOfCode(code));

  /// From a device discovery found.
  PairingJoin.found(SyncEndpoint endpoint, SyncAddress address)
    : this._(endpoint, PreludeMode.discovery, [address], discoveryPsk);

  PairingJoin._(this._endpoint, this._mode, this._addresses, this._psk) {
    unawaited(_run());
  }

  final SyncEndpoint _endpoint;
  final PreludeMode _mode;
  final List<SyncAddress> _addresses;
  final List<int> _psk;
  final _cancel = SyncCancel();
  final _confirmed = Completer<void>();
  SecureChannel? _channel;

  /// The user says that the host shows the same code. Without effect unless
  /// one is [PairingCompare.asked] about.
  void confirm() {
    final asked = switch (_state) {
      PairingCompare(:final asked) => asked,
      _ => false,
    };
    if (asked && !_confirmed.isCompleted) _confirmed.complete();
  }

  /// Gives up. Once the devices are paired, this only cuts the first
  /// exchange short.
  Future<void> cancel() async {
    final paired = _state is PairingAccepted;
    _cancel.cancel();
    if (paired) {
      _channel?.wire.abort(const SyncException(SyncProblem.cancelled));
    } else {
      _end(const PairingFailed(SyncProblem.cancelled));
      await _channel?.close(SyncProblem.cancelled);
    }
  }

  Future<void> _run() async {
    try {
      final (channel, address, device) = await _join();
      await _firstExchange(_endpoint, channel, device, dialled: address);
    } on SyncException catch (error) {
      _end(
        error.problem == SyncProblem.refused
            ? const PairingRefused()
            : PairingFailed(error.problem),
      );
    } catch (_) {
      _end(const PairingFailed(SyncProblem.storeFailed));
    }
  }

  Future<(SecureChannel, SyncAddress, PairedDevice)> _join() async {
    await _requireEmpty();
    final (:channel, :address) = await dial(
      _addresses,
      prelude: Prelude(_mode),
      psk: _psk,
      timeouts: _endpoint.timeouts,
      cancel: _cancel,
    );
    _channel = channel;
    final device = await channel.guard(() => _agree(channel, address));
    return (channel, address, device);
  }

  Future<void> _requireEmpty() async {
    if (!await _endpoint.store.isEmpty()) {
      throw const SyncException(SyncProblem.notEmpty);
    }
  }

  Future<PairedDevice> _agree(
    SecureChannel channel,
    SyncAddress address,
  ) async {
    _cancel.check();
    final store = _endpoint.store;
    final hello = await greet(_endpoint, channel);

    final commit = await channel.receive('commit');
    final committed = parsing(() => parseBytes(commit['hash'], 32));
    final random = Random.secure();
    final nonce = Uint8List.fromList([
      for (var i = 0; i < 32; i++) random.nextInt(256),
    ]);
    await channel.send({'t': 'nonce', 'nonce': base64.encode(nonce)});
    final reveal = await channel.receive('reveal');
    final theirs = parsing(() => parseBytes(reveal['nonce'], 32));
    if (!sameBytes(commitment(channel.handshakeHash, theirs), committed)) {
      throw const SyncException(SyncProblem.tampered, 'commitment');
    }

    final code = comparisonCode(channel.handshakeHash, theirs, nonce);
    final asks = _mode != PreludeMode.qr;
    _enter(PairingCompare(hello.device, code, asked: asks));
    // Reading already, to see the host leave while the user looks at the
    // codes.
    final accepted = channel.receive(
      'accept',
      timeout: _endpoint.timeouts.decision,
    );
    if (asks) {
      // Whoever answered in place of the host would accept at once: only
      // this user can tell that the codes differ.
      await Future.any([
        _confirmed.future,
        accepted.then<void>(
          (_) => throw const SyncException(SyncProblem.protocol),
        ),
      ]);
      _enter(PairingCompare(hello.device, code, asked: false));
    }
    accepted.ignore();
    await channel.send({'t': 'confirm'});
    final accept = await accepted;
    final key = parsing(() => parseBytes(accept['key'], 32));
    // Asked again: a budget may have been started while the codes showed.
    await _requireEmpty();
    _cancel.check();

    final id = hello.device.id;
    final before = [
      for (final device in await store.devices())
        if (device.info.id == id) device,
    ].firstOrNull;
    final device = PairedDevice(
      info: hello.device,
      key: key,
      addresses: ['$address'],
    );
    await store.saveDevice(device);
    try {
      _cancel.check();
      await channel.send({'t': 'saved'});
      await channel.receive('paired');
      _cancel.check();
    } catch (_) {
      // The host may not hold this device: joining again starts clean.
      await (before == null
          ? store.removeDevice(id)
          : store.saveDevice(before));
      rethrow;
    }
    return device;
  }
}

/// The psk of a pairing between devices that discovery put in touch. They
/// share no secret yet: comparing the codes is all that protects them.
final List<int> discoveryPsk = Uint8List(32);

/// Stretches the typed code to the size of a key. That does not make it any
/// stronger: who records the handshake can find the code from it, which is
/// why the codes are compared here too.
Uint8List pskOfCode(String code) {
  final digits = code.replaceAll(RegExp(r'[^0-9]'), '');
  final prk = hmacSha256(
    utf8.encode('pecule pairing code v1'),
    utf8.encode(digits),
  );
  return hmacSha256(prk, [...utf8.encode('psk'), 1]);
}

/// What the host commits to before it learns the nonce of the other device.
/// Someone in the middle has to choose blindly too, instead of searching for
/// the nonce that makes the codes of its two conversations match.
Uint8List commitment(List<int> handshakeHash, List<int> hostNonce) => sha256([
  ...hostNonce,
  ...utf8.encode('pecule pairing commitment v1'),
  ...handshakeHash,
]);

/// The six digits both devices show.
String comparisonCode(
  List<int> handshakeHash,
  List<int> hostNonce,
  List<int> joinerNonce,
) {
  final hash = sha256([
    ...utf8.encode('pecule pairing comparison v1'),
    ...handshakeHash,
    ...hostNonce,
    ...joinerNonce,
  ]);
  var number = 0;
  for (final byte in hash.take(6)) {
    number = number * 256 + byte;
  }
  return (number % 1000000).toString().padLeft(6, '0');
}
