import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Answered by MainActivity on Android and by AppDelegate on iOS.
const _channel = MethodChannel('io.github.datahearth.pecule/app_switcher');

/// Hides what the app shows from the list of open applications, or shows it
/// again. Overridden in tests.
final appSwitcherHiderProvider = Provider<Future<void> Function(bool hidden)>(
  (ref) =>
      (hidden) => _channel.invokeMethod('setHidden', hidden),
);

/// Whether hiding the app there also keeps the user from taking screenshots
/// of it, as on Android 12 and earlier. Overridden in tests.
final switcherBlocksScreenshotsProvider = FutureProvider<bool>(
  (ref) async =>
      defaultTargetPlatform == TargetPlatform.android &&
      (await _channel.invokeMethod<bool>('blocksScreenshots'))!,
);
