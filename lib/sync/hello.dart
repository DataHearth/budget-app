import 'dart:convert';
import 'dart:typed_data';

import '../data/database.dart';
import '../data/hlc.dart';
import 'endpoint.dart';
import 'problem.dart';
import 'sync_store.dart';
import 'wire.dart';

/// Past this, the clocks of the operations would order them against the order
/// they were made in.
const maxClockSkew = Duration(hours: 24);

/// What each end says of itself before anything else.
class Hello {
  const Hello(this.device, this.port, this.vector);

  final DeviceInfo device;
  final int? port;
  final VersionVector vector;
}

/// Swaps greetings, and checks that the two devices may talk. A pairing
/// leaves the [vector] out: nothing about the budget is said before the user
/// accepts.
Future<Hello> greet(
  SyncEndpoint endpoint,
  SecureChannel channel, {
  VersionVector? vector,
}) async {
  final store = endpoint.store;
  final self = await store.self();
  // Both speak before either judges, so that both can name the problem.
  await channel.send({
    't': 'hello',
    'id': self.id,
    'name': self.name,
    'kind': self.kind.name,
    'schema': store.schemaVersion,
    'clock': endpoint.now().millisecondsSinceEpoch,
    'port': ?endpoint.port,
    'vector': ?vector,
  });
  final message = await channel.receive(
    'hello',
    limit: vector == null ? SecureChannel.smallMessage : maxVectorMessage,
  );
  return parsing(() {
    final schema = message['schema'] as int;
    if (schema != store.schemaVersion) {
      throw SyncException(
        schema > store.schemaVersion
            ? SyncProblem.localOutdated
            : SyncProblem.peerOutdated,
      );
    }
    final id = message['id'] as String;
    if (!Prelude.deviceIdPattern.hasMatch(id)) {
      throw const FormatException('device id');
    }
    if (id == self.id) throw const SyncException(SyncProblem.sameDevice);
    final clock = message['clock'] as int;
    final apart = (clock - endpoint.now().millisecondsSinceEpoch).abs();
    if (apart > maxClockSkew.inMilliseconds) {
      throw const SyncException(SyncProblem.clockSkew);
    }
    final port = message['port'] as int?;
    return Hello(
      DeviceInfo(
        id: id,
        name: displayName(message['name'] as String),
        kind:
            DeviceKind.values.asNameMap()[message['kind']] ??
            DeviceKind.computer,
      ),
      port != null && port > 0 && port <= 65535 ? port : null,
      vector == null ? const {} : parseVector(message['vector']),
    );
  });
}

/// Room for the vectors of some ten thousand devices.
const maxVectorMessage = 1024 * 1024;

/// A name another device gave itself, made safe to show: no line break nor
/// invisible character that would let it pass for something else.
String displayName(String name) {
  final clean = name
      .replaceAll(RegExp(r'[\p{C}\p{Zl}\p{Zp}]', unicode: true), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final runes = clean.runes;
  return runes.length <= 64 ? clean : String.fromCharCodes(runes.take(64));
}

/// Half of what a packed clock holds, some four thousand years away. What
/// this device receives drags its own clock along: a time further out would
/// leave it no room to go on, and nothing could be written here any more. A
/// tighter bound would shut out for good a device whose clock was once wrong,
/// as the journal never goes back in time.
const _lastMillis = 0x7fffffffffff;

/// The node a packed clock received from another device belongs to.
String nodeOf(String clock) {
  final parsed = Hlc.parse(clock);
  if (parsed.millis > _lastMillis) throw const FormatException('clock');
  return parsed.node;
}

VersionVector parseVector(Object? json) {
  final vector = (json as Map<String, Object?>).cast<String, String>();
  for (final MapEntry(key: node, value: clock) in vector.entries) {
    if (nodeOf(clock) != node) throw const FormatException('vector');
  }
  return Map.of(vector);
}

/// `prev` stays behind: it is what the field held on this device.
List<Object?> encodeOp(Op op) => [
  op.id,
  op.batch,
  op.entity,
  op.row,
  op.field,
  op.value,
];

/// The operations of one chunk, which must come in the order of their clocks.
List<Op> parseOps(Object? json) {
  final ops = <Op>[];
  for (final item in json as List) {
    final [
      String id,
      String batch,
      String entity,
      String row,
      String field,
      String value,
    ] = item as List;
    nodeOf(id);
    if (ops.isNotEmpty && ops.last.id.compareTo(id) >= 0) {
      throw const FormatException('operations out of order');
    }
    ops.add(
      Op(
        id: id,
        batch: batch,
        entity: entity,
        row: row,
        field: field,
        value: value,
      ),
    );
  }
  return ops;
}

Uint8List parseBytes(Object? json, int length) {
  final bytes = base64.decode(json as String);
  if (bytes.length != length) throw const FormatException('length');
  return bytes;
}

/// Runs [parse] over what the other end sent: whatever breaks there is its
/// fault.
T parsing<T>(T Function() parse) {
  try {
    return parse();
  } on SyncException {
    rethrow;
  } catch (error) {
    throw SyncException(SyncProblem.protocol, error);
  }
}
