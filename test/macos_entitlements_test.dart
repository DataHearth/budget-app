import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // file_selector opens bank files and writes backups through the system's
  // dialogs: in the sandbox, only with this entitlement.
  for (final build in ['DebugProfile', 'Release']) {
    test('the $build build of macOS may open what the user picks', () {
      final plist = File('macos/Runner/$build.entitlements').readAsStringSync();
      expect(
        plist,
        matches(
          RegExp(
            r'<key>com\.apple\.security\.files\.user-selected\.read-write'
            r'</key>\s*<true/>',
          ),
        ),
      );
    });
  }
}
