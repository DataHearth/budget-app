import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/app/providers.dart';
import 'package:pecule/app/updates.dart';
import 'package:pecule/data/device_database.dart';

import '../update_fake.dart';

Matcher _fails(UpdateProblem problem) => throwsA(
  isA<UpdateException>().having((e) => e.problem, 'problem', problem),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeUpdates fake;
  late DateTime now;

  setUp(() {
    fake = FakeUpdates()..plug();
    now = DateTime(2026, 12, 20, 9);
  });

  Future<ProviderContainer> start({
    InstalledApp? app = fromApk,
    Map<String, String> prefs = const {},
  }) async {
    final device = DeviceDatabase(NativeDatabase.memory());
    addTearDown(device.close);
    for (final MapEntry(:key, :value) in prefs.entries) {
      await device.setPreference(key, value);
    }
    final container = ProviderContainer(
      overrides: [
        deviceDatabaseProvider.overrideWithValue(device),
        clockProvider.overrideWithValue(() => now),
        installedAppProvider.overrideWith((ref) => app),
        updateFetchProvider.overrideWithValue(fake.fetch),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('who takes care of the updates', () {
    const obtainium = 'dev.imranr.obtainium';
    const system = 'com.google.android.packageinstaller';

    InstalledApp by(
      Set<String> installers, {
      String package = 'io.github.datahearth.pecule',
      bool fromStore = false,
    }) => InstalledApp(
      package: package,
      build: 57,
      version: '1.0.0',
      installers: installers,
      fromStore: fromStore,
    );

    for (final installers in [
      {'io.github.datahearth.pecule'},
      {system},
      {'com.android.packageinstaller'},
      {'com.android.shell'},
      {'com.android.shell', system},
    ]) {
      test('the app, installed by $installers', () {
        expect(by(installers).updatesItself, isTrue);
      });
    }

    for (final installers in [
      {'com.android.vending'},
      {'org.fdroid.fdroid'},
      {obtainium},
      {'com.example.store'},
      {''},
      {system, obtainium},
      {obtainium, 'com.android.shell'},
    ]) {
      test('what installed it, among $installers', () {
        expect(by(installers).updatesItself, isFalse);
      });
    }

    test('a store that went through the installer of the system', () {
      expect(by({system}, fromStore: true).updatesItself, isFalse);
    });

    test('something else, when Android names nothing', () {
      expect(by({}).updatesItself, isFalse);
    });

    test('nobody, for a local build', () {
      expect(
        by({
          system,
        }, package: 'io.github.datahearth.pecule.debug').updatesItself,
        isFalse,
      );
    });

    for (final (installers, fromStore, itself) in [
      ([system, system], false, true),
      ([system, system], true, false),
      ([system, obtainium], false, false),
      (<String>[], false, false),
    ]) {
      test('is read from Android: $installers, store: $fromStore', () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('io.github.datahearth.pecule/updates'),
              (call) async => {
                'package': 'io.github.datahearth.pecule',
                'build': 57,
                'version': '1.0.0-edge.b80bcf3',
                'installers': installers,
                'fromStore': fromStore,
              },
            );
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final app = (await container.read(installedAppProvider.future))!;
        expect(app.build, 57);
        expect(app.version, '1.0.0-edge.b80bcf3');
        expect(app.updatesItself, itself);
      });
    }
  });

  group('the description of a build', () {
    test('is read', () {
      final release = Release.parse(feedOf());
      expect(release.build, 58);
      expect(release.version, '1.0.0-edge.1377bf1');
      expect(release.size, 1200000);
      expect(release.sha256, hasLength(64));
    });

    for (final (what, text) in [
      ('is no JSON', '<html>'),
      ('is no object', '[58]'),
      ('has no build', feedOf(build: null)),
      ('has a build in letters', feedOf(build: '58')),
      ('has a version in digits', feedOf(version: 1)),
      ('has no size', feedOf(size: 0)),
      ('has a negative size', feedOf(size: -1)),
      ('has a size no APK has', feedOf(size: 300000001)),
      ('has a short digest', feedOf(digest: 'a' * 63)),
      ('has a long digest', feedOf(digest: 'a' * 65)),
      ('has a digest that is none', feedOf(digest: 'g' * 64)),
    ]) {
      test('is refused when it $what', () {
        expect(() => Release.parse(text), throwsFormatException);
      });
    }
  });

  group('the check', () {
    test('offers a higher build, and remembers it', () async {
      final container = await start();
      await container.read(updatesProvider).ifDue();
      expect(container.read(updateProvider)?.build, 58);
      expect(fake.requests, [updateFeed]);
      expect(updateFeed.scheme, 'https');
      expect(updateFeed.hasQuery, isFalse);
      final kept = await container.read(deviceDatabaseProvider).preferences();
      expect(kept['update_seen'], fake.feed);
    });

    for (final build in [57, 56]) {
      test('offers nothing at build $build', () async {
        fake.feed = feedOf(build: build);
        final container = await start();
        await container.read(updatesProvider).ifDue();
        expect(fake.requests, hasLength(1));
        expect(container.read(updateProvider), isNull);
      });
    }

    test('runs once a day', () async {
      final container = await start();
      final updates = container.read(updatesProvider);
      await Future.wait([updates.ifDue(), updates.ifDue()]);
      now = DateTime(2026, 12, 20, 23, 59);
      await updates.ifDue();
      expect(fake.requests, hasLength(1));
      now = DateTime(2026, 12, 21, 0, 1);
      await updates.ifDue();
      expect(fake.requests, hasLength(2));
    });

    test('fails silently on its own, and not again that day', () async {
      fake.feed = '<html>';
      final container = await start();
      final updates = container.read(updatesProvider);
      await updates.ifDue();
      await updates.ifDue();
      expect(fake.requests, hasLength(1));
      expect(container.read(updateProvider), isNull);
      await expectLater(updates.check(), _fails(UpdateProblem.unreachable));
      expect(fake.requests, hasLength(2));
    });

    test('gives up on an endless answer', () async {
      fake.feed = feedOf(version: 'a' * 5000);
      final container = await start();
      await expectLater(
        container.read(updatesProvider).check(),
        _fails(UpdateProblem.unreachable),
      );
    });

    test('is not made once turned off', () async {
      final container = await start(prefs: {'update_check': 'false'});
      await container.read(updatesProvider).ifDue();
      expect(fake.requests, isEmpty);
    });

    for (final (where, app) in [
      ('on another system than Android', null),
      (
        'when a store updates the app',
        const InstalledApp(
          package: 'io.github.datahearth.pecule',
          build: 57,
          version: '1.0.0',
          installers: {'com.android.vending'},
        ),
      ),
    ]) {
      test('is not made $where', () async {
        final container = await start(
          app: app,
          prefs: {'update_seen': feedOf()},
        );
        await container.read(updatesProvider).ifDue();
        expect(container.read(updateProvider), isNull);
        expect(fake.requests, isEmpty);
      });
    }
  });

  group('the installation', () {
    Future<void> prepare(UpdateInstall install, {List<int>? received}) =>
        install.prepare(
          Release.parse(fake.feed),
          onReceived: (count) => received?.add(count),
        );

    test('gives the APK to Android, then deletes it', () async {
      final received = <int>[];
      final install = UpdateInstall(fake.fetch);
      await prepare(install, received: received);
      expect(fake.requests, [updateApk]);
      expect(received, [for (var i = 1; i <= 12; i++) i * 100000]);
      expect(fake.staged, 1200000);
      expect(fake.cache.listSync(), isEmpty);
      fake.outcome.complete(null);
      await install.commit();
      expect(fake.calls, ['stage', 'commit 7']);
    });

    for (final (what, feed, apk, problem) in [
      (
        'is shorter than described',
        feedOf(size: 1200001),
        null,
        UpdateProblem.damaged,
      ),
      (
        'is longer than described',
        feedOf(size: 1199999),
        null,
        UpdateProblem.damaged,
      ),
      (
        'is not the one described',
        feedOf(digest: 'a' * 64),
        null,
        UpdateProblem.damaged,
      ),
      (
        'is cut short',
        feedOf(),
        () async* {
          yield apkChunks.first;
          throw const HttpException('Connection closed');
        },
        UpdateProblem.unreachable,
      ),
    ]) {
      test('gives up on an APK that $what', () async {
        fake.feed = feed;
        if (apk != null) fake.apk = apk;
        await expectLater(prepare(UpdateInstall(fake.fetch)), _fails(problem));
        expect(fake.cache.listSync(), isEmpty);
        expect(fake.calls, isEmpty);
      });
    }

    test('stops where it is once cancelled', () async {
      final apk = StreamController<List<int>>();
      fake.apk = () => apk.stream;
      final install = UpdateInstall(fake.fetch);
      final started = Completer<void>();
      final done = install.prepare(
        Release.parse(fake.feed),
        onReceived: (_) => started.complete(),
      );
      apk.add(apkChunks.first);
      await started.future;
      expect(fake.cache.listSync(), hasLength(1));
      install.cancel();
      await done;
      expect(apk.hasListener, isFalse);
      expect(fake.cache.listSync(), isEmpty);
      expect(fake.calls, isEmpty);
    });

    test('takes the APK back from Android once cancelled', () async {
      final install = UpdateInstall(fake.fetch);
      await prepare(install);
      install.cancel();
      expect(fake.calls, ['stage', 'abandon 7']);
    });

    for (final problem in [
      UpdateProblem.cancelled,
      UpdateProblem.conflict,
      UpdateProblem.refused,
    ]) {
      test('tells it was ${problem.name}', () async {
        final install = UpdateInstall(fake.fetch);
        await prepare(install);
        fake.outcome.complete(problem.name);
        await expectLater(install.commit(), _fails(problem));
      });
    }

    test('fails when Android does not take the APK', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('io.github.datahearth.pecule/updates'),
            (call) async => throw PlatformException(code: 'stage'),
          );
      await expectLater(
        prepare(UpdateInstall(fake.fetch)),
        _fails(UpdateProblem.refused),
      );
      expect(fake.cache.listSync(), isEmpty);
    });
  });
}
