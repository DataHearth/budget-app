import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../core/month.dart';
import 'preferences.dart';
import 'providers.dart';

/// Answered by AppUpdates on Android.
const _channel = MethodChannel('io.github.datahearth.pecule/updates');

const _package = 'io.github.datahearth.pecule';

/// What CI publishes from the main branch: the APK, and the file that
/// describes it.
const _edge = 'https://github.com/DataHearth/pecule/releases/download/edge';
final updateFeed = Uri.parse('$_edge/pecule-edge.json');
final updateApk = Uri.parse('$_edge/pecule-edge.apk');

/// The app, as Android installed it.
class InstalledApp {
  const InstalledApp({
    required this.package,
    required this.build,
    required this.version,
    required this.installers,
    this.fromStore = false,
  });

  final String package;
  final int build;
  final String version;

  /// Every package Android names as having a part in its installation: the one
  /// that asked for it, the one on record, and the one that owns the updates.
  final Set<String> installers;

  /// Whether what installed it said to be a store.
  final bool fromStore;

  /// Whether a person installed the published APK. Anything else that had a
  /// part in it, such as a store or a package manager, takes care of the
  /// updates; so may what Android does not name. A local build, whose package
  /// is another, does not have the key of that APK.
  bool get updatesItself =>
      package == _package &&
      !fromStore &&
      installers.isNotEmpty &&
      _byHand.containsAll(installers);

  static const _byHand = {
    _package,
    'com.google.android.packageinstaller',
    'com.android.packageinstaller',
    'com.android.shell',
  };
}

/// Null on any other system than Android. Overridden in tests.
final installedAppProvider = FutureProvider<InstalledApp?>((ref) async {
  if (defaultTargetPlatform != TargetPlatform.android) return null;
  final app = (await _channel.invokeMapMethod<String, Object?>('installed'))!;
  return InstalledApp(
    package: app['package']! as String,
    build: app['build']! as int,
    version: app['version']! as String,
    installers: {...(app['installers']! as List).cast<String>()},
    fromStore: app['fromStore']! as bool,
  );
});

/// A build of the app, as [updateFeed] describes it.
class Release {
  const Release._({
    required this.build,
    required this.version,
    required this.sha256,
    required this.size,
  });

  /// Throws a [FormatException] on anything else than such a description.
  factory Release.parse(String text) => switch (jsonDecode(text)) {
    {
      'build': final int build,
      'version': final String version,
      'sha256': final String sha256,
      'size': final int size,
    }
        when size > 0 && size <= _maxSize && _digest.hasMatch(sha256) =>
      Release._(build: build, version: version, sha256: sha256, size: size),
    _ => throw FormatException('Not a release', text),
  };

  /// Several times what the APK weighs.
  static const _maxSize = 300000000;
  static final _digest = RegExp(r'^[0-9a-f]{64}$');

  final int build;
  final String version;
  final String sha256;
  final int size;
}

enum UpdateProblem {
  /// No answer, or one that makes no sense.
  unreachable,

  /// The APK received is not the one described.
  damaged,

  /// By the user, when Android asked.
  cancelled,

  /// The APK is not signed with the key of the app installed.
  conflict,

  /// Android would not install the APK, for any other reason.
  refused,
}

class UpdateException implements Exception {
  const UpdateException(this.problem);

  final UpdateProblem problem;

  @override
  String toString() => 'UpdateException($problem)';
}

/// Sends `GET` to an address and answers the body as it comes.
typedef UpdateFetch = Future<Stream<List<int>>> Function(Uri uri);

Future<Stream<List<int>>> _get(Uri uri) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final request = await client.getUrl(uri);
    final response = await request.close().timeout(const Duration(seconds: 30));
    if (response.redirects.any((r) => r.location.isScheme('http'))) {
      throw HttpException('Redirected out of HTTPS', uri: uri);
    }
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('Status ${response.statusCode}', uri: uri);
    }
    client.close();
    return response.timeout(const Duration(seconds: 30));
  } catch (_) {
    client.close(force: true);
    rethrow;
  }
}

/// Overridden in tests.
final updateFetchProvider = Provider<UpdateFetch>((ref) => _get);

/// The build to offer: the latest one seen, when it is above the one
/// installed and the app is the one to install it.
final updateProvider = Provider<Release?>((ref) {
  final app = ref.watch(installedAppProvider).value;
  final seen = ref.watch(prefsProvider.select((p) => p.updateSeen));
  if (app == null || !app.updatesItself || seen == null) return null;
  final release = Release.parse(seen);
  return release.build > app.build ? release : null;
});

/// Looks for a newer build for the settings and the shell.
class Updates {
  Updates(this._ref);

  final Ref _ref;
  Future<void>? _checking;

  /// Checks once a day at most, whether or not that works.
  Future<void> ifDue() async {
    final app = await _ref.read(installedAppProvider.future);
    if (app == null || !app.updatesItself) return;
    final prefs = await _ref.read(preferencesProvider.future);
    if (!prefs.updateCheck || prefs.updateChecked == _today) return;
    try {
      await check();
    } on UpdateException catch (_) {
      // Logged by the check, and tried again another day.
    }
  }

  String get _today => dayKey(_ref.read(clockProvider)());

  /// Reads which build is the latest, for [updateProvider]. Throws an
  /// [UpdateException] when it cannot.
  Future<void> check() =>
      _checking ??= _check().whenComplete(() => _checking = null);

  Future<void> _check() async {
    final fetch = _ref.read(updateFetchProvider);
    final prefs = _ref.read(preferencesProvider.notifier);
    await prefs.set('update_checked', _today);
    final body = <int>[];
    final String text;
    try {
      await for (final chunk in await fetch(updateFeed)) {
        body.addAll(chunk);
        if (body.length > 4096) throw const FormatException('Too long');
      }
      text = utf8.decode(body);
      Release.parse(text);
    } on Exception catch (e) {
      debugPrint('Update: $e');
      throw const UpdateException(UpdateProblem.unreachable);
    }
    // Another budget may have been opened meanwhile.
    if (_ref.mounted) await prefs.set('update_seen', text);
  }
}

final updatesProvider = Provider<Updates>(Updates.new);

/// One attempt at installing a build.
class UpdateInstall {
  UpdateInstall(this._fetch);

  final UpdateFetch _fetch;
  StreamIterator<List<int>>? _chunks;

  /// What Android calls the installation, once it holds the APK.
  int? _session;
  var _cancelled = false;

  void cancel() {
    _cancelled = true;
    unawaited(_chunks?.cancel());
    _abandon();
  }

  void _abandon() {
    if (_session case final id?) {
      _session = null;
      unawaited(_channel.invokeMethod('abandon', id));
    }
  }

  /// Downloads [release] and gives it to Android. Returns early once
  /// cancelled; throws an [UpdateException] when it fails.
  Future<void> prepare(
    Release release, {
    required ValueChanged<int> onReceived,
  }) async {
    try {
      final folder = await getTemporaryDirectory();
      final chunks = _chunks = StreamIterator(await _fetch(updateApk));
      final file = File('${folder.path}/pecule-edge.apk');
      try {
        await _download(chunks, file, release, onReceived);
        if (_cancelled) return;
        _session = await _channel.invokeMethod<int>('stage', file.path);
        if (_cancelled) _abandon();
      } finally {
        await chunks.cancel();
        if (await file.exists()) await file.delete();
      }
    } on UpdateException {
      rethrow;
    } on PlatformException catch (e) {
      debugPrint('Update: $e');
      throw const UpdateException(UpdateProblem.refused);
    } on Exception catch (e) {
      debugPrint('Update: $e');
      throw const UpdateException(UpdateProblem.unreachable);
    }
  }

  Future<void> _download(
    StreamIterator<List<int>> chunks,
    File file,
    Release release,
    ValueChanged<int> onReceived,
  ) async {
    late final Digest digest;
    final hash = sha256.startChunkedConversion(
      ChunkedConversionSink.withCallback((all) => digest = all.single),
    );
    var received = 0;
    final out = await file.open(mode: FileMode.write);
    try {
      while (await chunks.moveNext() && !_cancelled) {
        final chunk = chunks.current;
        received += chunk.length;
        if (received > release.size) break;
        hash.add(chunk);
        await out.writeFrom(chunk);
        onReceived(received);
      }
    } finally {
      await out.close();
    }
    if (_cancelled) return;
    hash.close();
    if (received != release.size || '$digest' != release.sha256) {
      throw const UpdateException(UpdateProblem.damaged);
    }
  }

  /// Has Android install what [prepare] gave it. It asks the user first, also
  /// for the permission to install apps when Pécule does not have it, and ends
  /// the app when it succeeds.
  Future<void> commit() async {
    final String? problem;
    try {
      problem = await _channel.invokeMethod<String>('commit', _session);
    } on PlatformException catch (e) {
      debugPrint('Update: $e');
      _abandon();
      throw const UpdateException(UpdateProblem.refused);
    }
    _session = null;
    if (problem != null) {
      throw UpdateException(UpdateProblem.values.byName(problem));
    }
  }
}
