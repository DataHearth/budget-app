import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';
import '../sync/sync_store.dart';

/// What the system says of this device, before its user names it.
typedef SystemDevice = ({String name, DeviceKind kind});

const _channel = MethodChannel('pecule/device');

/// What a device whose system gives no name is called.
String unnamedDevice(DeviceKind kind) => switch (kind) {
  DeviceKind.phone => l10n.syncPhone,
  DeviceKind.tablet => l10n.syncTablet,
  DeviceKind.computer => l10n.syncComputer,
};

/// Overridden in tests.
final systemDeviceProvider = Provider<Future<SystemDevice> Function()>(
  (ref) => _systemDevice,
);

Future<SystemDevice> _systemDevice() async {
  final kind = _kind();
  String? name;
  try {
    // The host name of a phone running Android is always « localhost ».
    name = Platform.isAndroid
        ? await _channel.invokeMethod<String>('name')
        : Platform.localHostname.split('.').first;
  } catch (_) {}
  name = name?.trim() ?? '';
  return (
    name: name.isEmpty || name == 'localhost' ? unnamedDevice(kind) : name,
    kind: kind,
  );
}

DeviceKind _kind() {
  if (!Platform.isAndroid && !Platform.isIOS) return DeviceKind.computer;
  final display = PlatformDispatcher.instance.views.firstOrNull?.display;
  if (display == null) return DeviceKind.phone;
  final side = display.size.shortestSide / display.devicePixelRatio;
  return side >= 600 ? DeviceKind.tablet : DeviceKind.phone;
}
