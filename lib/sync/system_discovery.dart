import 'dart:async';
import 'dart:io';

import 'package:bonsoir/bonsoir.dart';
import 'package:flutter/foundation.dart';

import 'device_discovery.dart';
import 'discovery.dart';
import 'sync_store.dart';

/// Finds the other devices through the service the system offers for it:
/// NSD on Android, Bonjour on iOS and macOS, DNS-SD on Windows.
class SystemDiscovery extends DeviceDiscovery {
  static const _retryDelay = Duration(seconds: 3);
  static const _maxRetries = 5;

  BonsoirDiscovery? _browser;
  StreamSubscription<BonsoirDiscoveryEvent>? _found;
  BonsoirBroadcast? _beacon;
  StreamSubscription<BonsoirBroadcastEvent>? _announced;
  String? _announcement;

  String? _selfId;
  final _services = <String, BonsoirService>{};
  List<InternetAddress> _own = const [];
  Timer? _retry;
  int _retries = 0;

  @override
  Future<void> apply(
    DeviceInfo self, {
    required int port,
    required bool visible,
    required bool pairing,
  }) async {
    _selfId = self.id;
    // Looking still works when announcing fails, and the other way round.
    try {
      if (_browser == null) await _browse();
    } finally {
      if (visible) {
        await _announce(self, port, pairing);
      } else {
        await _withdraw();
      }
    }
    _publish();
  }

  @override
  Future<void> halt() async {
    _selfId = null;
    try {
      await _withdraw();
    } finally {
      await _stopBrowsing();
    }
  }

  Future<void> _browse() async {
    final browser = BonsoirDiscovery(type: serviceType, printLogs: false);
    _browser = browser;
    try {
      await browser.initialize();
      _found = browser.eventStream!.listen(
        _onEvent,
        onError: (_) => _stopBrowsing(),
      );
      await browser.start();
    } catch (_) {
      await _stopBrowsing();
      rethrow;
    }
  }

  Future<void> _stopBrowsing() async {
    final browser = _browser;
    _browser = null;
    _retry?.cancel();
    _retry = null;
    _retries = 0;
    _services.clear();
    _publish();
    await _found?.cancel();
    _found = null;
    await _quietly(() => browser?.stop());
  }

  Future<void> _announce(DeviceInfo self, int port, bool pairing) async {
    final attributes = describeDevice(self, pairing: pairing);
    final announcement = '$port $attributes';
    if (announcement == _announcement) return;
    await _withdraw();
    final beacon = BonsoirBroadcast(
      printLogs: false,
      // The name only has to be unique: what people read is in the record.
      service: BonsoirService(
        name: self.id,
        type: serviceType,
        port: port,
        attributes: attributes,
      ),
    );
    _beacon = beacon;
    _announcement = announcement;
    try {
      await beacon.initialize();
      _announced = beacon.eventStream!.listen(
        (_) {},
        onError: (_) => _withdraw(),
      );
      await beacon.start();
    } catch (_) {
      await _withdraw();
      rethrow;
    }
  }

  Future<void> _withdraw() async {
    final beacon = _beacon;
    _beacon = null;
    _announcement = null;
    await _announced?.cancel();
    _announced = null;
    await _quietly(() => beacon?.stop());
  }

  void _onEvent(BonsoirDiscoveryEvent event) {
    switch (event) {
      case BonsoirDiscoveryServiceLostEvent(:final service):
        _services.remove(service.name);
        _publish();
      case BonsoirDiscoveryServiceFoundEvent(:final service):
        _retries = 0;
        _update(service, resolved: false);
      case BonsoirDiscoveryServiceUpdatedEvent(:final service):
        _update(service, resolved: false);
      case BonsoirDiscoveryServiceResolvedEvent(:final service):
        _update(service, resolved: true);
      case BonsoirDiscoveryServiceResolveFailedEvent():
        _retryLater();
      case BonsoirDiscoveryStartedEvent():
      case BonsoirDiscoveryStoppedEvent():
      case BonsoirDiscoveryUnknownEvent():
        break;
    }
  }

  void _update(BonsoirService service, {required bool resolved}) {
    final known = _services[service.name];
    // Some events leave the attributes out rather than say they are gone.
    if (service.attributes.isEmpty && known != null) {
      service = service.copyWith(attributes: known.attributes);
    }
    _services[service.name] = service;
    // On Apple systems an update brings new attributes with the old port.
    // Resolving only when they differ matters: on Android, resolving is
    // itself followed by an update.
    final settled =
        _isReachable(service) &&
        (resolved || mapEquals(known?.attributes, service.attributes));
    if (!settled) _resolve(service);
    unawaited(_refreshOwn().then((_) => _publish()));
  }

  static bool _isReachable(BonsoirService service) =>
      service.port != 0 && service.hostAddresses.isNotEmpty;

  void _resolve(BonsoirService service) {
    final browser = _browser;
    if (browser == null) return;
    unawaited(_quietly(() => browser.serviceResolver.resolveService(service)));
  }

  void _retryLater() {
    if (_retry != null || _retries >= _maxRetries) return;
    _retries++;
    _retry = Timer(_retryDelay, () {
      _retry = null;
      _services.values.where((s) => !_isReachable(s)).forEach(_resolve);
    });
  }

  Future<void> _refreshOwn() => _quietly(() async {
    _own = [
      for (final interface in await NetworkInterface.list())
        ...interface.addresses,
    ];
  });

  void _publish() {
    final devices = <NearbyDevice>[];
    for (final service in _services.values) {
      final device = readDevice(service.attributes);
      if (device == null || device.info.id == _selfId) continue;
      final host = closestAddress(service.hostAddresses, _own);
      if (host == null || service.port == 0) continue;
      devices.add(
        NearbyDevice(
          info: device.info,
          host: host,
          port: service.port,
          pairing: device.pairing,
        ),
      );
    }
    show(devices);
  }

  static Future<void> _quietly(FutureOr<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      debugPrint('Discovery: $error');
    }
  }
}
