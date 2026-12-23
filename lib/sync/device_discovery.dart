import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'discovery.dart';
import 'sync_store.dart';

/// The DNS-SD service Pécule announces itself as.
const serviceType = '_pecule._tcp';

/// What both ways of finding the other devices have in common: turning a
/// [DeviceInfo] into a TXT record and back, running the calls one at a time,
/// and telling [nearby] only about real changes.
abstract class DeviceDiscovery implements Discovery {
  final _changes = StreamController<List<NearbyDevice>>.broadcast();
  List<NearbyDevice> _devices = const [];
  Future<void> _pending = Future.value();

  /// Starts with what is in sight at the time of listening.
  @override
  Stream<List<NearbyDevice>> get nearby => Stream.multi((listener) {
    listener.add(_devices);
    final changes = _changes.stream.listen(listener.add);
    listener.onCancel = changes.cancel;
  });

  @override
  Future<void> start(
    DeviceInfo self, {
    required int port,
    required bool visible,
    bool pairing = false,
  }) => _inTurn(
    () => apply(self, port: port, visible: visible, pairing: pairing),
  );

  @override
  Future<void> stop() => _inTurn(() async {
    await halt();
    show(const []);
  });

  /// Does the work of [start]. May throw: [start] does not.
  @protected
  Future<void> apply(
    DeviceInfo self, {
    required int port,
    required bool visible,
    required bool pairing,
  });

  /// Does the work of [stop]. May throw: [stop] does not.
  @protected
  Future<void> halt();

  @protected
  void show(Iterable<NearbyDevice> devices) {
    final byId = {for (final device in devices) device.info.id: device};
    final sorted = byId.values.toList()
      ..sort((a, b) {
        final byName = a.info.name.compareTo(b.info.name);
        return byName != 0 ? byName : a.info.id.compareTo(b.info.id);
      });
    if (listEquals(
      sorted.map(_fields).toList(),
      _devices.map(_fields).toList(),
    )) {
      return;
    }
    _devices = List.unmodifiable(sorted);
    _changes.add(_devices);
  }

  static Object _fields(NearbyDevice d) =>
      (d.info.id, d.info.name, d.info.kind, d.host, d.port, d.pairing);

  Future<void> _inTurn(Future<void> Function() action) =>
      _pending = _pending.then((_) => action()).catchError((Object error) {
        debugPrint('Discovery: $error');
      });
}

/// Kept short so that the announcement holds in one packet.
const _longestName = 60;

final _idFormat = RegExp(r'^[0-9A-Za-z-]{1,63}$');

/// Control and invisible formatting characters: a name comes from anyone on
/// the network, and is shown as is.
final _unprintable = RegExp(r'\p{C}', unicode: true);

Map<String, String> describeDevice(DeviceInfo self, {required bool pairing}) =>
    {
      'id': self.id,
      'name': _shorten(self.name),
      'kind': self.kind.name,
      'pair': pairing ? '1' : '0',
    };

/// The device a TXT record describes, or null when it is not one of ours.
({DeviceInfo info, bool pairing})? readDevice(Map<String, String> txt) {
  final id = txt['id'];
  if (id == null || !_idFormat.hasMatch(id)) return null;
  return (
    info: DeviceInfo(
      id: id,
      name: _shorten(txt['name'] ?? ''),
      kind: DeviceKind.values.asNameMap()[txt['kind']] ?? DeviceKind.computer,
    ),
    pairing: txt['pair'] == '1',
  );
}

String _shorten(String name) => String.fromCharCodes(
  name.replaceAll(_unprintable, '').trim().runes.take(_longestName),
);

/// Among the addresses a device gives, the one this device most likely shares
/// a network with. A computer announces all of its own, those of its virtual
/// networks included. IPv6 only comes when there is nothing else.
String? closestAddress(
  Iterable<String> candidates,
  Iterable<InternetAddress> own,
) {
  final parsed = [
    for (final candidate in candidates)
      if (InternetAddress.tryParse(candidate) case final address?)
        if (!address.isLoopback) address,
  ];
  String? best;
  var bestScore = -1;
  for (final address in parsed) {
    var score = switch (address) {
      InternetAddress(type: InternetAddressType.IPv4) => 2,
      InternetAddress(isLinkLocal: false) => 1,
      _ => 0,
    };
    if (score == 2) {
      for (final mine in own) {
        if (mine.type != InternetAddressType.IPv4) continue;
        final shared = 2 + _sharedBits(address.rawAddress, mine.rawAddress);
        if (shared > score) score = shared;
      }
    }
    if (score > bestScore) {
      best = address.address;
      bestScore = score;
    }
  }
  return best;
}

int _sharedBits(Uint8List a, Uint8List b) {
  for (var i = 0; i < a.length; i++) {
    final difference = a[i] ^ b[i];
    if (difference != 0) return i * 8 + 8 - difference.bitLength;
  }
  return a.length * 8;
}
