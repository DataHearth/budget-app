import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/app/preferences.dart';
import 'package:pecule/app/updates.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/ui/labels.dart';
import 'package:pecule/ui/onboarding/onboarding_screen.dart';

import '../update_fake.dart';
import 'harness.dart';

const _phone = Size(390, 844);
const _narrow = Size(320, 640);
const _version = '1.0.0-edge.1377bf1';

late FakeUpdates _fake;

final List<Override> _faked = [
  updateFetchProvider.overrideWith((ref) => _fake.fetch),
];

Future<void> _comeBack(WidgetTester tester) async {
  tester.binding
    ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
    ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await settle(tester);
}

Future<void> _about(WidgetTester tester) async {
  await tapOn(tester, find.text(l10n.commonMore));
  await tapOn(tester, find.text(l10n.settingsAbout));
}

/// Lets the download go on until [done]: each chunk written takes a turn
/// outside the fake clock.
Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 40 && !done(); i++) {
    await settle(tester);
  }
  expect(done(), isTrue);
}

bool Function() _shows(String text) =>
    () => find.text(text).evaluate().isNotEmpty;

final _panel = find.text('Nouvelle version');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => _fake = FakeUpdates()..plug());

  testApp(
    'a newer build is offered once, then stays in the settings',
    _phone,
    installed: fromApk,
    overrides: _faked,
    (tester) async {
      expect(_panel, findsOneWidget);
      expect(
        find.text(
          'La version $_version est disponible (1,2 Mo). Pécule se ferme pour '
          'l’installer, et votre budget reste tel quel.',
        ),
        findsOneWidget,
      );
      await tapOn(tester, find.text('Plus tard'));
      expect(_panel, findsNothing);

      clock = DateTime(2026, 12, 21);
      await _comeBack(tester);
      expect(_fake.requests, [updateFeed, updateFeed]);
      expect(_panel, findsNothing);

      await _about(tester);
      expect(find.text('1.0.0-edge.b80bcf3'), findsOneWidget);
      expect(find.text(l10n.updateAvailable(_version)), findsOneWidget);
      await tapOn(tester, find.text('Installer'));
      expect(_panel, findsOneWidget);
      await tapOn(tester, find.text('Plus tard'));

      _fake.feed = feedOf(build: 59);
      clock = DateTime(2026, 12, 22);
      await _comeBack(tester);
      expect(_panel, findsOneWidget);
    },
  );

  testApp(
    'an update is downloaded, then confirmed to Android',
    _phone,
    installed: fromApk,
    overrides: _faked,
    (tester) async {
      final apk = StreamController<List<int>>();
      _fake.apk = () => apk.stream;
      await tapOn(tester, find.text('Installer'));
      apkChunks.take(6).forEach(apk.add);
      await _until(tester, _shows('Téléchargement\u00A0: 600 Ko sur 1,2 Mo'));

      apkChunks.skip(6).forEach(apk.add);
      unawaited(apk.close());
      await _until(tester, _shows(l10n.updateConfirm));
      expect(_fake.calls, ['allowed', 'stage', 'commit 7']);
      expect(_fake.staged, 1200000);

      _fake.outcome.complete('cancelled');
      await settle(tester);
      expect(find.text(l10n.updateCancelled), findsOneWidget);

      _fake
        ..apk = (() => Stream.fromIterable(apkChunks))
        ..outcome = Completer();
      await tapOn(tester, find.text('Réessayer'));
      await _until(tester, _shows(l10n.updateConfirm));
      _fake.outcome.complete('conflict');
      await settle(tester);
      expect(find.text(l10n.updateConflict), findsOneWidget);
    },
  );

  testApp(
    'a download stops with its button, and with the panel',
    _phone,
    installed: fromApk,
    overrides: _faked,
    (tester) async {
      final downloads = <StreamController<List<int>>>[];
      _fake.apk = () {
        downloads.add(StreamController()..add(apkChunks.first));
        return downloads.last.stream;
      };
      await tapOn(tester, find.text('Installer'));
      expect(downloads.single.hasListener, isTrue);
      await tapOn(tester, find.text('Annuler'));
      expect(downloads.single.hasListener, isFalse);

      await tapOn(tester, find.text('Installer'));
      expect(downloads.last.hasListener, isTrue);
      await tapOn(tester, find.bySemanticsLabel(l10n.commonClose));
      expect(_panel, findsNothing);
      expect(downloads, hasLength(2));
      expect(downloads.last.hasListener, isFalse);
      expect(_fake.calls, ['allowed', 'allowed']);
      await _until(tester, () => _fake.cache.listSync().isEmpty);
    },
  );

  testApp(
    'the installation waits for the app to be in front',
    _phone,
    installed: fromApk,
    overrides: _faked,
    (tester) async {
      final apk = StreamController<List<int>>();
      _fake.apk = () => apk.stream;
      await tapOn(tester, find.text('Installer'));
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      apkChunks.forEach(apk.add);
      unawaited(apk.close());
      await _until(tester, () => _fake.staged != null);
      await settle(tester);
      expect(_fake.calls, ['allowed', 'stage']);
      await _comeBack(tester);
      expect(_fake.calls, ['allowed', 'stage', 'commit 7']);
    },
  );

  testApp(
    'the permission is asked for, and the installation goes on after it',
    _phone,
    installed: fromApk,
    overrides: _faked,
    (tester) async {
      _fake.allowed = false;
      await tapOn(tester, find.text('Installer'));
      expect(find.text(l10n.updatePermission), findsOneWidget);
      await tapOn(tester, find.text('Ouvrir les réglages'));
      expect(_fake.calls.last, 'openSettings');
      // Android 11 may end the app here: the next start has to offer it again.
      final container = ProviderScope.containerOf(tester.element(_panel));
      expect(container.read(prefsProvider).updateOffered, isNull);

      await _comeBack(tester);
      expect(find.text(l10n.updatePermission), findsOneWidget);
      await tapOn(tester, find.text('Plus tard'));
      await _comeBack(tester);
      expect(_panel, findsNothing);

      await _about(tester);
      await tapOn(tester, find.text('Installer'));
      await tapOn(tester, find.text('Installer').last);
      expect(find.text(l10n.updatePermission), findsOneWidget);
      _fake.allowed = true;
      await _comeBack(tester);
      await _until(tester, _shows(l10n.updateConfirm));
      await tapOn(tester, find.text('Annuler'));
      expect(_fake.calls.last, 'abandon 7');
      await tapOn(tester, find.text('Plus tard'));
      await _comeBack(tester);
      expect(_panel, findsNothing);
    },
  );

  testApp(
    'the build that replaced the one offered is installed',
    _phone,
    installed: fromApk,
    overrides: _faked,
    (tester) async {
      _fake
        ..feed = feedOf(build: 59, version: '1.0.0-edge.ce5ed6e')
        ..apk = () => Stream.fromIterable([...apkChunks, apkChunks.first]);
      await tapOn(tester, find.text('Installer'));
      await _until(tester, _shows(l10n.updateDamaged));

      _fake.feed = feedOf(build: 57);
      await tapOn(tester, find.text('Réessayer'));
      expect(find.text(l10n.updateNone), findsOneWidget);
      expect(find.text('Réessayer'), findsNothing);
    },
  );

  testApp(
    'nothing is offered during the setup',
    _phone,
    seed: false,
    installed: fromApk,
    overrides: _faked,
    (tester) async {
      expect(find.byType(OnboardingScreen), findsOneWidget);
      await _comeBack(tester);
      expect(_fake.requests, isEmpty);
      expect(_panel, findsNothing);
    },
  );

  for (final (what, open, close) in <(String, List<String>, String)>[
    ('a form', ['Nouvelle opération'], 'Annuler'),
    ('a panel', ['Loyer', 'Attribuer'], 'Fermer'),
    ('an import', ['Comptes', 'Importer un fichier'], 'Annuler'),
    ('a bank connection', ['Plus', 'Synchro bancaire'], 'Retour'),
  ]) {
    testApp(
      'nothing is offered over $what',
      _phone,
      installed: fromApk,
      prefs: {'update_checked': '2026-12-20'},
      overrides: _faked,
      (tester) async {
        for (final label in open) {
          final text = find.text(label);
          await tapOn(
            tester,
            text.evaluate().isEmpty
                ? find.bySemanticsLabel(label).first
                : text.last,
          );
        }
        clock = DateTime(2026, 12, 21);
        await _comeBack(tester);
        expect(_fake.requests, [updateFeed]);
        expect(_panel, findsNothing);

        final way = find.text(close);
        await tapOn(
          tester,
          way.evaluate().isEmpty
              ? find.bySemanticsLabel(close).first
              : way.first,
        );
        await _comeBack(tester);
        expect(_panel, findsOneWidget);
      },
    );
  }

  testApp(
    'nothing is offered while a field is filled in',
    _phone,
    installed: fromApk,
    prefs: {'update_checked': '2026-12-20'},
    overrides: _faked,
    (tester) async {
      await tapOn(tester, find.text('Plus'));
      await tapOn(tester, find.text(l10n.commonBudget).first);
      await tapOn(tester, find.byType(TextField).first);
      clock = DateTime(2026, 12, 21);
      await _comeBack(tester);
      expect(_fake.requests, [updateFeed]);
      expect(_panel, findsNothing);

      FocusManager.instance.primaryFocus!.unfocus();
      await settle(tester);
      await _comeBack(tester);
      expect(_panel, findsOneWidget);
    },
  );

  testApp(
    'the settings check by hand and stop the daily check',
    _phone,
    installed: fromApk,
    prefs: {'update_check': 'false'},
    overrides: _faked,
    (tester) async {
      expect(_fake.requests, isEmpty);
      await _about(tester);

      _fake.feed = '<html>';
      await tapOn(tester, find.text('Vérifier'));
      expect(find.text(l10n.updateCheckFailed), findsOneWidget);

      _fake.feed = feedOf(build: 57);
      await tapOn(tester, find.text('Vérifier'));
      expect(find.text(l10n.updateNone), findsOneWidget);

      _fake.feed = feedOf();
      await tapOn(tester, find.text('Vérifier'));
      expect(find.text(l10n.updateAvailable(_version)), findsOneWidget);

      await _comeBack(tester);
      expect(_panel, findsNothing);
      await tapOn(tester, find.text(l10n.updateAuto));
      await _comeBack(tester);
      expect(_panel, findsOneWidget);
    },
  );

  testApp(
    'nothing shows when a store updates the app',
    _phone,
    installed: const InstalledApp(
      package: 'io.github.datahearth.pecule',
      build: 57,
      version: '1.2.3',
      installer: 'com.android.vending',
    ),
    prefs: {'update_seen': feedOf()},
    overrides: _faked,
    (tester) async {
      expect(_panel, findsNothing);
      await _about(tester);
      expect(find.text('1.2.3'), findsOneWidget);
      expect(find.text(appVersion), findsNothing);
      expect(find.text(l10n.updateRow), findsNothing);
      expect(find.text(l10n.updateAuto), findsNothing);
      expect(_fake.requests, isEmpty);
    },
  );

  testApp(
    'everything fits a small screen in large letters',
    _narrow,
    installed: fromApk,
    overrides: _faked,
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await settle(tester);
      expect(tester.takeException(), isNull);
      _fake.allowed = false;
      await tapOn(tester, find.text('Installer'));
      expect(tester.takeException(), isNull);
      _fake.allowed = true;
      await _comeBack(tester);
      await _until(tester, _shows(l10n.updateConfirm));
      expect(tester.takeException(), isNull);
      _fake.outcome.complete('conflict');
      await settle(tester);
      expect(find.text(l10n.updateConflict), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tapOn(tester, find.text('Plus tard'));
      await _about(tester);
      expect(find.text(l10n.updateAvailable(_version)), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
