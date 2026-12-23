import 'dart:convert';

import 'package:drift/drift.dart';

import '../sync/sync_store.dart';
import 'budget_repository.dart';
import 'database.dart';
import 'device_database.dart';
import 'journal.dart';

/// What syncing reads and writes of the budget of this device. The app keeps
/// a single one: it remembers which devices were unpaired since it started.
class BudgetSyncStore implements SyncStore {
  /// [name] and [kind] describe this device, until its user names it.
  BudgetSyncStore(
    this._db,
    this._journal,
    this._repo,
    this._device, {
    required this._budget,
    required this._name,
    required this._kind,
  });

  static const _peer = BudgetRepository.peerKey;
  static const _deviceName = 'device_name';

  final AppDatabase _db;
  final Journal _journal;
  final BudgetRepository _repo;
  final DeviceDatabase _device;

  /// The id of the budget.
  final String _budget;
  final String _name;
  final DeviceKind _kind;

  /// The id this device had at the last [vector], which an exchange starts
  /// with.
  String? _node;

  /// The pair keys met in meta. One that is no longer there was taken out
  /// while an exchange, now ending, still used it.
  final _met = <String>{};

  @override
  Future<DeviceInfo> self() async {
    final named = (await _device.preferences())[_deviceName]?.trim() ?? '';
    return DeviceInfo(
      id: await _journal.node(),
      name: named.isEmpty ? _name : named,
      kind: _kind,
    );
  }

  @override
  int get schemaVersion => _db.schemaVersion;

  @override
  Future<bool> isEmpty() async =>
      await (_db.select(_db.ops)..limit(1)).getSingleOrNull() == null;

  @override
  Future<VersionVector> vector() => _db.transaction(() async {
    _node = await _journal.node();
    return _journal.vector();
  });

  @override
  Future<List<Op>> opsAfter(VersionVector known, {required int limit}) =>
      _journal.opsAfter(known, limit: limit);

  @override
  Future<int> countAfter(VersionVector known) => _journal.countAfter(known);

  /// How many actions of a user the operations [known] does not cover make
  /// up: what to show of them, one action being many operations.
  Future<int> changesAfter(VersionVector known) => _journal.batchesAfter(known);

  @override
  Future<void> merge(List<Op> ops) async {
    if (ops.isEmpty) return;
    await _db.transaction(() async {
      // The operations before these went with the budget: holding only
      // these, the vector would claim them, and nobody would send them again.
      if (_node != null && await _journal.node() != _node) {
        throw StateError('the budget was erased during the exchange');
      }
      // Every device repairs its openings before it syncs: one still
      // uncleared was uncleared by its user.
      if (await isEmpty()) await _repo.openingsCleared();
      await _repo.setHalfMerged(true);
      await _journal.merge(ops);
    });
  }

  /// To call only when the other device said it sent everything: until then
  /// the app leaves the budget as it is, see [BudgetRepository.halfMerged].
  @override
  Future<void> afterMerge() => _db.transaction(() async {
    await _repo.setHalfMerged(false);
    await _repo.clearOpenings();
    await _repo.moveRules();
    await _repo.mendTransactions();
  });

  Selectable<MetaData> get _peers => _db.select(_db.meta)
    ..where((m) => m.key.like('$_peer%'))
    ..orderBy([(m) => OrderingTerm.asc(m.key)]);

  List<PairedDevice> _read(List<MetaData> rows) {
    final devices = [for (final r in rows) _decode(r.value)];
    for (final d in devices) {
      _met.add(base64Encode(d.key));
    }
    return devices;
  }

  @override
  Future<List<PairedDevice>> devices() async => _read(await _peers.get());

  @override
  Future<bool> pairedElsewhere(String id) async => (await _device.budgets())
      .any((b) => b.id != _budget && b.peers.contains(id));

  /// The paired devices, now and after every change.
  Stream<List<PairedDevice>> watchDevices() => _peers.watch().map(_read);

  /// Does nothing for a device that was unpaired, or paired again, since
  /// [device] was read: an exchange ending late would bring it back.
  @override
  Future<void> saveDevice(PairedDevice device) => _db.transaction(() async {
    final id = device.info.id;
    final key = base64Encode(device.key);
    final held = (await devices()).where((d) => d.info.id == id).firstOrNull;
    final same = held != null && base64Encode(held.key) == key;
    if (!same && _met.contains(key)) return;
    _met.add(key);
    await _db
        .into(_db.meta)
        .insertOnConflictUpdate(
          MetaCompanion.insert(key: '$_peer$id', value: _encode(device)),
        );
    // A later sync that this one starts out with nothing left to receive
    // merges nothing: it is what tells the last one had brought everything.
    final synced = device.lastSync;
    if (synced == null || !(held?.lastSync?.isBefore(synced) ?? true)) return;
    if (await _repo.halfMerged() && await _covers(device.known)) {
      await afterMerge();
    }
  });

  Future<bool> _covers(VersionVector known) async {
    final held = await _journal.vector();
    return known.entries.every(
      (e) => (held[e.key] ?? '').compareTo(e.value) >= 0,
    );
  }

  @override
  Future<void> removeDevice(String id) => _db.transaction(() async {
    await devices();
    await (_db.delete(_db.meta)..where((m) => m.key.equals('$_peer$id'))).go();
    // Nobody is left to bring what is missing.
    if ((await devices()).isEmpty && await _repo.halfMerged()) {
      await afterMerge();
    }
  });

  static String _encode(PairedDevice device) => jsonEncode({
    'id': device.info.id,
    'name': device.info.name,
    'kind': device.info.kind.name,
    'key': base64Encode(device.key),
    'addresses': device.addresses,
    'last_sync': device.lastSync?.toUtc().toIso8601String(),
    'known': device.known,
  });

  static PairedDevice _decode(String text) {
    final json = jsonDecode(text) as Map<String, Object?>;
    return PairedDevice(
      info: DeviceInfo(
        id: json['id']! as String,
        name: json['name']! as String,
        kind: DeviceKind.values.byName(json['kind']! as String),
      ),
      key: base64Decode(json['key']! as String),
      addresses: (json['addresses']! as List).cast<String>(),
      lastSync: switch (json['last_sync']) {
        final String at => DateTime.parse(at).toLocal(),
        _ => null,
      },
      known: (json['known']! as Map).cast<String, String>(),
    );
  }
}
