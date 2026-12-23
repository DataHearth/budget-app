import '../data/database.dart';

enum DeviceKind { phone, tablet, computer }

/// A device as the others see it.
class DeviceInfo {
  const DeviceInfo({required this.id, required this.name, required this.kind});

  /// The node id its operations carry in the journal.
  final String id;
  final String name;
  final DeviceKind kind;
}

/// For each device that ever wrote to the budget, the packed clock of the
/// latest of its operations held. Everything it wrote before is held too:
/// operations travel in the order of their clocks, and are stored so.
typedef VersionVector = Map<String, String>;

/// A device this one exchanges its operations with.
class PairedDevice {
  const PairedDevice({
    required this.info,
    required this.key,
    this.addresses = const [],
    this.lastSync,
    this.known = const {},
  });

  final DeviceInfo info;

  /// The 32 bytes both devices drew when pairing, which every later session
  /// proves the knowledge of.
  final List<int> key;

  /// Where it last answered, as `host:port`, latest first.
  final List<String> addresses;
  final DateTime? lastSync;

  /// What it held at the end of the last exchange.
  final VersionVector known;

  PairedDevice copyWith({
    DeviceInfo? info,
    List<String>? addresses,
    DateTime? lastSync,
    VersionVector? known,
  }) => PairedDevice(
    info: info ?? this.info,
    key: key,
    addresses: addresses ?? this.addresses,
    lastSync: lastSync ?? this.lastSync,
    known: known ?? this.known,
  );
}

/// What syncing needs from the budget of this device.
abstract interface class SyncStore {
  Future<DeviceInfo> self();

  /// Two devices only exchange operations when theirs is the same.
  int get schemaVersion;

  /// Holds no operation: the only state in which a device may join another,
  /// since the journals of two budgets would mix.
  Future<bool> isEmpty();

  Future<VersionVector> vector();

  /// The operations [known] does not cover, in the order of their clocks.
  Future<List<Op>> opsAfter(VersionVector known, {required int limit});

  Future<int> countAfter(VersionVector known);

  /// Applies [ops], in the order of their clocks, whole or not at all.
  Future<void> merge(List<Op> ops);

  /// To call once the other device sent everything it had, after merging
  /// some of it: never for a transfer cut short.
  Future<void> afterMerge();

  Future<List<PairedDevice>> devices();

  /// Whether the device [id] is paired with another budget of this device,
  /// which is closed.
  Future<bool> pairedElsewhere(String id);
  Future<void> saveDevice(PairedDevice device);
  Future<void> removeDevice(String id);
}
