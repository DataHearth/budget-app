import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import 'device_discovery.dart';
import 'discovery.dart';
import 'sync_store.dart';

/// Finds the other devices by speaking multicast DNS (RFC 6762) and DNS-SD
/// (RFC 6763) directly, for systems that offer no service of their own.
///
/// It shares port 5353 with whatever else listens on it, Avahi included. A
/// firewall that drops what comes in on that port leaves [nearby] empty.
class MdnsDiscovery extends DeviceDiscovery {
  MdnsDiscovery({MdnsLink? link, DateTime Function()? now})
    : _link = link ?? UdpMdnsLink(),
      _now = now ?? DateTime.now;

  static const _service = '$serviceType.local';

  /// Seconds the others may believe an announcement: how long a device that
  /// vanished without a word stays in sight.
  static const _ttl = 120;

  /// Close together at first, then often enough to renew what is in sight.
  static const _queryDelays = [1, 2, 4, 8, 15, 30, 60];

  /// The protocol asks that a record be sent at most once a second.
  static const _answerInterval = Duration(seconds: 1);

  static const _maxInstances = 64;
  static const _maxAddresses = 16;

  final MdnsLink _link;
  final DateTime Function() _now;
  final _random = Random();

  bool _open = false;
  DeviceInfo? _self;
  _Announcement? _announcement;
  List<InternetAddress> _own = const [];
  final _instances = <String, _Instance>{};

  Timer? _nextQuery;
  int _queries = 0;
  Timer? _nextAnswer;
  DateTime? _lastAnswer;
  Timer? _repeat;
  Timer? _expiry;
  DateTime? _lastDetails;

  @override
  Future<void> apply(
    DeviceInfo self, {
    required int port,
    required bool visible,
    required bool pairing,
  }) async {
    final wasOpen = _open;
    if (!wasOpen) {
      await _link.open(_onPacket);
      _open = true;
    }
    await _refreshOwn();
    _self = self;
    final next = visible
        ? _Announcement(self.id, port, describeDevice(self, pairing: pairing))
        : null;
    final previous = _announcement;
    if (previous != null && previous.id != next?.id) _say(previous, ttl: 0);
    _announcement = next;
    if (next != null && !next.sameAs(previous)) {
      _answer();
      // A packet can get lost, and nobody asks about what changed.
      _repeat?.cancel();
      _repeat = Timer(_answerInterval, _answer);
    }
    if (!wasOpen) {
      _queries = 0;
      _query();
    }
    _publish();
  }

  @override
  Future<void> halt() async {
    if (!_open) return;
    _open = false;
    for (final timer in [_nextQuery, _nextAnswer, _repeat, _expiry]) {
      timer?.cancel();
    }
    _nextQuery = null;
    _nextAnswer = null;
    if (_announcement case final announcement?) _say(announcement, ttl: 0);
    _announcement = null;
    _self = null;
    _lastAnswer = null;
    _lastDetails = null;
    _instances.clear();
    _link.close();
  }

  void _query() {
    _send(
      DnsMessage(
        questions: [const DnsQuestion(_service, DnsType.ptr), ..._details()],
      ),
    );
    final delay = _queryDelays[min(_queries++, _queryDelays.length - 1)];
    late final Timer timer;
    _nextQuery = timer = Timer(Duration(seconds: delay), () async {
      final before = _own;
      await _refreshOwn();
      // Stopped meanwhile, and maybe started again with a timer of its own.
      if (!_open || _nextQuery != timer) return;
      if (!listEquals(before, _own)) {
        // On another network, everyone is a stranger again.
        _queries = 0;
        _answer();
      }
      _query();
    });
  }

  Future<void> _refreshOwn() async {
    try {
      _own = await _link.addresses();
    } catch (error) {
      debugPrint('Discovery: $error');
    }
  }

  /// What is still to ask about the devices heard of.
  List<DnsQuestion> _details() {
    final now = _now();
    return [
      for (final MapEntry(key: name, value: instance) in _instances.entries)
        if (!instance.isLocated(now) || !instance.isDescribed(now)) ...[
          DnsQuestion(name, DnsType.srv),
          DnsQuestion(name, DnsType.txt),
        ] else if (instance.freshAddresses(now).isEmpty)
          DnsQuestion(instance.host!, DnsType.a),
    ];
  }

  void _answer() {
    _nextAnswer?.cancel();
    _nextAnswer = null;
    if (_announcement case final announcement?) {
      _lastAnswer = _now();
      _say(announcement, ttl: _ttl);
    }
  }

  /// Announces on each network the address this device has there.
  void _say(_Announcement announcement, {required int ttl}) {
    for (final address in _own) {
      _link.send(announcement.message(address, ttl).encode(), address);
    }
  }

  void _send(DnsMessage message) {
    final packet = message.encode();
    for (final address in _own) {
      _link.send(packet, address);
    }
  }

  void _onPacket(Uint8List packet) {
    if (!_open) return;
    final message = DnsMessage.parse(packet);
    if (message == null) return;
    if (message.isResponse) {
      _learn(message.records);
    } else {
      _hear(message);
    }
  }

  void _hear(DnsMessage query) {
    final announcement = _announcement;
    if (announcement == null || _nextAnswer != null) return;
    if (!query.questions.any(announcement.answers)) return;
    // The question may come with the answers its sender already has.
    if (query.questions.every((q) => q.type == DnsType.ptr) &&
        query.records.any(
          (r) =>
              r.type == DnsType.ptr &&
              r.target == announcement.instance &&
              r.ttl >= _ttl ~/ 2,
        )) {
      return;
    }
    // Several devices may answer the same question: each waits a little.
    var delay = Duration(milliseconds: 20 + _random.nextInt(100));
    if (_lastAnswer case final last?) {
      // Never more than the interval, even when the clock was set back.
      final rest = _answerInterval - _now().difference(last).abs();
      if (rest > delay) delay = rest;
    }
    _nextAnswer = Timer(delay, _answer);
  }

  void _learn(List<DnsRecord> records) {
    final now = _now();
    DateTime until(DnsRecord r) =>
        now.add(Duration(seconds: min(r.ttl, _longestTtl)));

    // Each kind only counts for what the previous ones made known, whatever
    // the order they come in.
    for (final r in records) {
      if (r.type != DnsType.ptr || r.name != _service) continue;
      if (!r.target.endsWith('.$_service')) continue;
      if (r.ttl == 0) {
        _instances.remove(r.target);
      } else if (_instances[r.target] case final instance?) {
        instance.announced = until(r);
      } else if (_instances.length < _maxInstances) {
        _instances[r.target] = _Instance(until(r));
      }
    }
    for (final r in records) {
      final instance = _instances[r.name];
      if (instance == null) continue;
      if (r.type == DnsType.srv) {
        if (instance.host != r.target) instance.addresses.clear();
        instance
          ..host = r.target
          ..port = r.port
          ..located = until(r);
      } else if (r.type == DnsType.txt) {
        instance
          ..txt = r.txt
          ..described = until(r);
      }
    }
    for (final r in records) {
      final address = r.address;
      if (r.type != DnsType.a || address == null) continue;
      for (final instance in _instances.values) {
        if (instance.host != r.name) continue;
        // A device on several networks gives an address on each: the flag
        // that this one replaces the others spares those just heard.
        if (r.replaces) {
          instance.addresses.removeWhere(
            (_, a) => now.difference(a.heard) > _answerInterval,
          );
        }
        if (r.ttl == 0) {
          instance.addresses.remove(address.address);
        } else if (instance.addresses.length < _maxAddresses) {
          instance.addresses[address.address] = (heard: now, until: until(r));
        }
      }
    }

    final details = _details();
    final last = _lastDetails;
    if (details.isNotEmpty &&
        (last == null || now.difference(last) >= _answerInterval)) {
      _lastDetails = now;
      _send(DnsMessage(questions: details));
    }
    _publish();
  }

  void _publish() {
    final now = _now();
    _instances.removeWhere((_, instance) => !instance.announced.isAfter(now));
    final devices = <NearbyDevice>[];
    DateTime? next;
    for (final instance in _instances.values) {
      final expiry = instance.nextExpiry(now);
      if (next == null || expiry.isBefore(next)) next = expiry;
      if (!instance.isLocated(now) || !instance.isDescribed(now)) continue;
      final device = readDevice(instance.txt);
      if (device == null || device.info.id == _self?.id) continue;
      final host = closestAddress(instance.freshAddresses(now), _own);
      if (host == null || instance.port == 0) continue;
      devices.add(
        NearbyDevice(
          info: device.info,
          host: host,
          port: instance.port,
          pairing: device.pairing,
        ),
      );
    }
    show(devices);
    _expiry?.cancel();
    _expiry = next == null ? null : Timer(next.difference(now), _publish);
  }

  static const _longestTtl = 4500;
}

/// What is known of a device announcing itself. It is in sight as long as
/// none of the records that describe it has run out.
class _Instance {
  _Instance(this.announced);

  DateTime announced;
  String? host;
  int port = 0;
  DateTime? located;
  Map<String, String> txt = const {};
  DateTime? described;
  final addresses = <String, ({DateTime heard, DateTime until})>{};

  bool isLocated(DateTime now) => located?.isAfter(now) ?? false;
  bool isDescribed(DateTime now) => described?.isAfter(now) ?? false;

  Iterable<String> freshAddresses(DateTime now) => [
    for (final MapEntry(key: address, :value) in addresses.entries)
      if (value.until.isAfter(now)) address,
  ];

  DateTime nextExpiry(DateTime now) => [
    announced,
    ?located,
    ?described,
    for (final address in addresses.values) address.until,
  ].where((t) => t.isAfter(now)).reduce((a, b) => a.isBefore(b) ? a : b);
}

/// How this device presents itself. Its names carry its id, unique by
/// construction: there is no conflict to probe for.
class _Announcement {
  _Announcement(this.id, this.port, this.txt)
    : instance = '$id.${MdnsDiscovery._service}'.toLowerCase(),
      host = 'pecule-$id.local'.toLowerCase();

  final String id;
  final int port;
  final Map<String, String> txt;
  final String instance;
  final String host;

  bool sameAs(_Announcement? other) =>
      other != null &&
      other.id == id &&
      other.port == port &&
      mapEquals(other.txt, txt);

  bool answers(DnsQuestion question) {
    final types = {
      if (question.name == MdnsDiscovery._service) DnsType.ptr,
      if (question.name == instance) ...{DnsType.srv, DnsType.txt},
      if (question.name == host) DnsType.a,
    };
    return types.contains(question.type) ||
        question.type == DnsType.any && types.isNotEmpty;
  }

  DnsMessage message(InternetAddress address, int ttl) => DnsMessage(
    isResponse: true,
    records: [
      DnsRecord(MdnsDiscovery._service, DnsType.ptr, ttl, target: instance),
      DnsRecord(
        instance,
        DnsType.srv,
        ttl,
        replaces: true,
        target: host,
        port: port,
      ),
      DnsRecord(instance, DnsType.txt, ttl, replaces: true, txt: txt),
      DnsRecord(host, DnsType.a, ttl, replaces: true, address: address),
    ],
  );
}

/// Carries multicast DNS packets to the local networks and back.
abstract interface class MdnsLink {
  Future<void> open(void Function(Uint8List packet) onPacket);

  /// The addresses of this device, one per network to send on. Starts
  /// listening on the networks that appeared since the last call.
  Future<List<InternetAddress>> addresses();

  /// Sends on the network where this device is [from].
  void send(Uint8List packet, InternetAddress from);

  void close();
}

class UdpMdnsLink implements MdnsLink {
  static const _port = 5353;
  static final _group = InternetAddress('224.0.0.251');

  RawDatagramSocket? _socket;
  final _joined = <String>{};

  @override
  Future<void> open(void Function(Uint8List packet) onPacket) async {
    final socket = await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      _port,
      reuseAddress: true,
      reusePort: true,
      ttl: 255,
    );
    socket.multicastHops = 255;
    socket.listen((event) {
      if (event != RawSocketEvent.read) return;
      final datagram = socket.receive();
      if (datagram == null || datagram.port != _port) return;
      onPacket(datagram.data);
    }, onError: (Object error) => debugPrint('Discovery: $error'));
    _socket = socket;
  }

  @override
  Future<List<InternetAddress>> addresses() async {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLinkLocal: true,
    );
    final present = <String>{};
    for (final interface in interfaces) {
      final key = '${interface.index} ${interface.addresses.first.address}';
      present.add(key);
      if (!_joined.add(key)) continue;
      try {
        _socket?.joinMulticast(_group, interface);
      } on OSError catch (error) {
        debugPrint('Discovery: $error');
      } on SocketException catch (error) {
        debugPrint('Discovery: $error');
      }
    }
    _joined.retainAll(present);
    return [for (final interface in interfaces) interface.addresses.first];
  }

  @override
  void send(Uint8List packet, InternetAddress from) {
    final socket = _socket;
    if (socket == null) return;
    try {
      socket
        ..setRawOption(
          RawSocketOption(
            RawSocketOption.levelIPv4,
            RawSocketOption.IPv4MulticastInterface,
            from.rawAddress,
          ),
        )
        ..send(packet, _group, _port);
    } on OSError catch (error) {
      debugPrint('Discovery: $error');
    } on SocketException catch (error) {
      debugPrint('Discovery: $error');
    }
  }

  @override
  void close() {
    _socket?.close();
    _socket = null;
    _joined.clear();
  }
}

abstract final class DnsType {
  static const a = 1;
  static const ptr = 12;
  static const txt = 16;
  static const srv = 33;
  static const any = 255;
}

class DnsQuestion {
  const DnsQuestion(this.name, this.type);

  /// Lowercase, without the final dot: names compare regardless of case.
  final String name;
  final int type;
}

class DnsRecord {
  const DnsRecord(
    this.name,
    this.type,
    this.ttl, {
    this.replaces = false,
    this.target = '',
    this.port = 0,
    this.txt = const {},
    this.address,
  });

  final String name;
  final int type;
  final int ttl;

  /// It is the only record of its kind, not one more.
  final bool replaces;

  /// Of a PTR and of an SRV record.
  final String target;

  /// Of an SRV record.
  final int port;

  /// Of a TXT record.
  final Map<String, String> txt;

  /// Of an A record.
  final InternetAddress? address;
}

/// A DNS message, limited to what finding a service takes.
class DnsMessage {
  const DnsMessage({
    this.isResponse = false,
    this.questions = const [],
    this.records = const [],
  });

  final bool isResponse;
  final List<DnsQuestion> questions;
  final List<DnsRecord> records;

  /// Null when [packet] is malformed: it comes from anyone on the network.
  static DnsMessage? parse(Uint8List packet) {
    try {
      return _DnsReader(packet).message();
    } on FormatException {
      return null;
    }
  }

  Uint8List encode() {
    final out = _DnsWriter()
      ..u16(0)
      ..u16(isResponse ? _response | _authoritative : 0)
      ..u16(questions.length)
      ..u16(records.length)
      ..u16(0)
      ..u16(0);
    for (final question in questions) {
      out
        ..name(question.name)
        ..u16(question.type)
        ..u16(_internet);
    }
    for (final record in records) {
      final data = _DnsWriter();
      switch (record.type) {
        case DnsType.ptr:
          data.name(record.target);
        case DnsType.srv:
          data
            ..u16(0)
            ..u16(0)
            ..u16(record.port)
            ..name(record.target);
        case DnsType.txt:
          for (final MapEntry(:key, :value) in record.txt.entries) {
            data.text('$key=$value', 255);
          }
        case DnsType.a:
          data.bytes.add(record.address!.rawAddress);
      }
      final body = data.bytes.takeBytes();
      out
        ..name(record.name)
        ..u16(record.type)
        ..u16(record.replaces ? _internet | _topBit : _internet)
        ..u16(record.ttl >> 16)
        ..u16(record.ttl)
        ..u16(body.length)
        ..bytes.add(body);
    }
    return out.bytes.takeBytes();
  }
}

const _response = 0x8000;
const _authoritative = 0x0400;
const _internet = 1;

/// On the class of a record: it replaces the others of its kind.
const _topBit = 0x8000;

class _DnsWriter {
  final bytes = BytesBuilder();

  void u16(int value) => bytes.add([value >> 8 & 0xff, value & 0xff]);

  void name(String name) {
    for (final label in name.split('.')) {
      if (label.isNotEmpty) text(label, 63);
    }
    bytes.addByte(0);
  }

  void text(String value, int longest) {
    var encoded = utf8.encode(value);
    if (encoded.length > longest) encoded = encoded.sublist(0, longest);
    bytes
      ..addByte(encoded.length)
      ..add(encoded);
  }
}

class _DnsReader {
  _DnsReader(this.data) : end = data.length;

  final Uint8List data;
  int at = 0;
  int end;

  DnsMessage message() {
    u16();
    final isResponse = u16() & _response != 0;
    final questionCount = u16();
    final recordCount = u16() + u16() + u16();
    return DnsMessage(
      isResponse: isResponse,
      questions: [for (var i = 0; i < questionCount; i++) question()],
      records: [for (var i = 0; i < recordCount; i++) ?record()],
    );
  }

  DnsQuestion question() {
    final question = DnsQuestion(name(), u16());
    u16();
    return question;
  }

  /// Null for a kind of record that is of no use here.
  DnsRecord? record() {
    final owner = name();
    final type = u16();
    final replaces = u16() & _topBit != 0;
    final ttl = u16() << 16 | u16();
    final length = u16();
    final packetEnd = end;
    final next = at + length;
    if (next > packetEnd) throw const FormatException('Truncated record');
    end = next;
    final record = switch (type) {
      DnsType.ptr => DnsRecord(owner, type, ttl, target: name()),
      DnsType.srv => _service(owner, ttl, replaces),
      DnsType.txt => DnsRecord(
        owner,
        type,
        ttl,
        replaces: replaces,
        txt: _texts(),
      ),
      DnsType.a when length == 4 => DnsRecord(
        owner,
        type,
        ttl,
        replaces: replaces,
        address: InternetAddress.fromRawAddress(take(4)),
      ),
      _ => null,
    };
    end = packetEnd;
    at = next;
    return record;
  }

  DnsRecord _service(String owner, int ttl, bool replaces) {
    take(4);
    final port = u16();
    return DnsRecord(
      owner,
      DnsType.srv,
      ttl,
      replaces: replaces,
      port: port,
      target: name(),
    );
  }

  Map<String, String> _texts() {
    final texts = <String, String>{};
    while (at < end) {
      final text = utf8.decode(take(u8()), allowMalformed: true);
      final split = text.indexOf('=');
      if (split > 0) {
        texts.putIfAbsent(
          text.substring(0, split).toLowerCase(),
          () => text.substring(split + 1),
        );
      }
    }
    return texts;
  }

  String name() {
    final labels = <String>[];
    var from = at;
    var start = at;
    int? resume;
    var length = 0;
    while (true) {
      if (from >= data.length) throw const FormatException('Truncated name');
      final size = data[from];
      if (size == 0) {
        at = resume ?? from + 1;
        return labels.join('.');
      }
      if (size & 0xc0 == 0xc0) {
        if (from + 1 >= data.length) {
          throw const FormatException('Truncated name');
        }
        final target = (size & 0x3f) << 8 | data[from + 1];
        resume ??= from + 2;
        // Only ever going back is what makes a loop impossible.
        if (target >= start) throw const FormatException('Forward pointer');
        from = start = target;
        continue;
      }
      if (size > 63 || from + 1 + size > data.length) {
        throw const FormatException('Truncated name');
      }
      length += size + 1;
      if (length > 255) throw const FormatException('Name too long');
      labels.add(
        utf8.decode([
          for (final byte in data.skip(from + 1).take(size))
            byte >= 0x41 && byte <= 0x5a ? byte | 0x20 : byte,
        ], allowMalformed: true),
      );
      from += 1 + size;
    }
  }

  int u8() => take(1)[0];

  int u16() {
    final pair = take(2);
    return pair[0] << 8 | pair[1];
  }

  Uint8List take(int count) {
    if (at + count > end) throw const FormatException('Truncated message');
    final taken = Uint8List.sublistView(data, at, at + count);
    at += count;
    return taken;
  }
}
