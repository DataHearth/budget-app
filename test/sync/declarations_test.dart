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

  // The budget holds what identifies this device to the others, and the keys
  // it shares with them. Put back from an older copy, or on a second phone,
  // two devices would write under one name: the others would miss changes, with
  // no way to notice.
  test('android copies the budget to no other phone nor account', () {
    const main = 'android/app/src/main';
    final manifest = File('$main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android:allowBackup="false"'));
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
    final rules = File('$main/res/xml/data_extraction_rules.xml')
        .readAsStringSync();
    for (final way in ['cloud-backup', 'device-transfer']) {
      final section = RegExp(
        '<$way>(.*?)</$way>',
        dotAll: true,
      ).firstMatch(rules)![1]!;
      expect(section, isNot(contains('<include')));
      for (final domain in [
        for (final d in ['root', 'file', 'database', 'sharedpref']) ...[
          d,
          'device_$d',
        ],
        'external',
      ]) {
        expect(section, contains('<exclude domain="$domain" path="." />'));
      }
    }
  });

  // iOS ends an app that opens the camera without it.
  test('ios says what the camera is for', () {
    expect(
      File('ios/Runner/Info.plist').readAsStringSync(),
      matches(RegExp(r'<key>NSCameraUsageDescription</key>\s*<string>\S')),
    );
  });
}
