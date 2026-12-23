import 'sync_store.dart';

/// A Pécule seen on the local network.
class NearbyDevice {
  const NearbyDevice({
    required this.info,
    required this.host,
    required this.port,
    this.pairing = false,
  });

  final DeviceInfo info;
  final String host;
  final int port;

  /// It is showing its pairing code.
  final bool pairing;
}

/// Finds the other devices on the local network, and lets them find this one.
abstract interface class Discovery {
  /// The devices in sight, this one left out. Emits on every change.
  Stream<List<NearbyDevice>> get nearby;

  /// Starts looking, and shows this device as [self] listening on [port]
  /// when [visible]. Never throws: where the system offers no discovery,
  /// [nearby] stays empty. Calling it again applies what changed.
  Future<void> start(
    DeviceInfo self, {
    required int port,
    required bool visible,
    bool pairing = false,
  });

  Future<void> stop();
}
