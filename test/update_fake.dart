import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/app/updates.dart';

/// The app at build 57, installed from the published APK.
const fromApk = InstalledApp(
  package: 'io.github.datahearth.pecule',
  build: 57,
  version: '1.0.0-edge.b80bcf3',
  installer: 'com.google.android.packageinstaller',
);

/// 1.2 MB, in chunks as a network would cut them.
final apkChunks = [for (var i = 0; i < 12; i++) List.filled(100000, i)];

String feedOf({
  Object? build = 58,
  Object? version = '1.0.0-edge.1377bf1',
  Object? size = 1200000,
  Object? digest,
}) => jsonEncode({
  'build': build,
  'version': version,
  'sha256': digest ?? '${sha256.convert(apkChunks.expand((c) => c).toList())}',
  'size': size,
});

/// Stands in for GitHub and for Android.
class FakeUpdates {
  var feed = feedOf();

  /// What the address of the APK answers.
  Stream<List<int>> Function() apk = () => Stream.fromIterable(apkChunks);
  var allowed = true;

  /// How the installation ends; it does not while this is not complete.
  Completer<String?> outcome = Completer();

  final requests = <Uri>[];

  /// What Android was asked for. Its sessions are all called 7.
  final calls = <String>[];

  /// The size of the APK Android was given.
  int? staged;

  /// Where the APK is downloaded to.
  late final Directory cache;

  Future<Stream<List<int>>> fetch(Uri uri) async {
    requests.add(uri);
    return uri == updateFeed ? Stream.value(utf8.encode(feed)) : apk();
  }

  /// To call once per test, before anything is installed.
  void plug() {
    cache = Directory.systemTemp.createTempSync('pecule-update');
    addTearDown(() => cache.deleteSync(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => cache.path,
      )
      ..setMockMethodCallHandler(
        const MethodChannel('io.github.datahearth.pecule/updates'),
        (call) async {
          calls.add(switch (call.arguments) {
            final int session => '${call.method} $session',
            _ => call.method,
          });
          switch (call.method) {
            case 'allowed':
              return allowed;
            case 'stage':
              staged = File(call.arguments as String).lengthSync();
              return 7;
            case 'commit':
              return outcome.future;
          }
          return null;
        },
      );
  }
}
