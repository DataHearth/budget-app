import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/sync/device_discovery.dart';

void main() {
  // Without them these systems keep the local network silent, with no error.
  for (final system in ['ios', 'macos']) {
    test('$system lets the app look for the others', () {
      final plist = File('$system/Runner/Info.plist').readAsStringSync();
      expect(
        plist,
        matches(
          RegExp(
            '<key>NSBonjourServices</key>\\s*<array>\\s*'
            '<string>${RegExp.escape(serviceType)}</string>',
          ),
        ),
      );
      expect(
        plist,
        matches(
          RegExp(r'<key>NSLocalNetworkUsageDescription</key>\s*<string>\S'),
        ),
      );
    });
  }

  // iOS ends an app that opens the camera without it.
  test('ios says what the camera is for', () {
    expect(
      File('ios/Runner/Info.plist').readAsStringSync(),
      matches(RegExp(r'<key>NSCameraUsageDescription</key>\s*<string>\S')),
    );
  });
}
