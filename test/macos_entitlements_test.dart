import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const needed = {
    // file_selector opens bank files and writes backups through the system's
    // dialogs: in the sandbox, only with this entitlement.
    'open what the user picks':
        'com.apple.security.files.user-selected.read-write',
    // Devices sync in both directions: each may call the other.
    'call another device': 'com.apple.security.network.client',
    'listen to another device': 'com.apple.security.network.server',
  };
  for (final build in ['DebugProfile', 'Release']) {
    for (final MapEntry(key: action, value: entitlement) in needed.entries) {
      test('the $build build of macOS may $action', () {
        final plist = File('macos/Runner/$build.entitlements')
            .readAsStringSync();
        expect(
          plist,
          matches(
            RegExp('<key>${RegExp.escape(entitlement)}</key>\\s*<true/>'),
          ),
        );
      });
    }
  }
}
