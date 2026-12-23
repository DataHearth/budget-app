import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/app/device_sync.dart';
import 'package:pecule/app/preferences.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/sync/address.dart';
import 'package:pecule/sync/pairing.dart';
import 'package:pecule/sync/problem.dart';
import 'package:pecule/ui/labels.dart';
import 'package:pecule/ui/settings/settings_widgets.dart';
import 'package:pecule/ui/sync/pair_panel.dart';
import 'package:pecule/ui/sync/qr_code.dart';

import 'harness.dart';
import 'sync_fake.dart';

const _phone = Size(390, 844);
const _desktop = Size(1280, 824);

final _justNow = DateTime(2026, 12, 19, 23, 58);
final _daysAgo = DateTime(2026, 12, 17);

final _devices = [
  deviceStatus(phone, lastSync: _justNow),
  deviceStatus(tablet, near: false, lastSync: _daysAgo, waiting: 2),
];

Finder _label(Pattern label) => find.bySemanticsLabel(label);

RowButton _button(WidgetTester tester, String label) =>
    tester.widget(find.widgetWithText(RowButton, label));

Preferences _prefs(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(prefsProvider);

Future<void> _open(WidgetTester tester, String section) async {
  await tapOn(tester, find.text('Plus'));
  await tapOn(tester, find.text(section));
}

void main() {
  late FakeSync sync;
  FakeSync start(DeviceSyncState state) => sync = FakeSync(state);

  testApp(
    'alone, a device says so and offers to add another',
    _phone,
    overrides: [fakeSync(() => start(syncState()))],
    (tester) async {
      await tapOn(tester, find.text('Plus'));
      expect(find.text(l10n.settingsOnlyHere), findsOneWidget);
      expect(find.text('Aucun autre appareil · sauvegardes'), findsOneWidget);
      await tapOn(tester, find.text(l10n.settingsDevices));
      expect(find.text(l10n.syncStateAlone), findsOneWidget);
      expect(find.text(SyncLabels.state(SyncStanding.alone)), findsOneWidget);
      expect(_button(tester, l10n.commonSync).onTap, isNull);
      expect(_label(l10n.syncAdd), findsOneWidget);
      expect(find.text(l10n.settingsBackupNow), findsOneWidget);
    },
  );

  testApp(
    'the paired devices show where they stand',
    _phone,
    overrides: [fakeSync(() => start(syncState(devices: _devices)))],
    (tester) async {
      await tapOn(tester, find.text('Plus'));
      expect(find.text('Appareils à jour · il y a 2\u00A0min'), findsOneWidget);
      expect(find.text('2 appareils appairés · sauvegardes'), findsOneWidget);
      await tapOn(tester, find.text(l10n.settingsDevices));
      expect(
        find.text('Sur ce Wi-Fi · synchronisé il y a 2\u00A0min'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Hors de portée · synchronisé il y a 3 jours · 2 modifications à '
          'lui envoyer',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Dernier échange il y a 2\u00A0min. 2 modifications attendent un '
          'appareil injoignable.',
        ),
        findsOneWidget,
      );
      expect(find.text('À jour'), findsOneWidget);

      await tapOn(tester, find.text(l10n.commonSync));
      expect(sync.asked, ['syncNow']);
      sync.show(
        syncState(devices: [deviceStatus(phone, syncing: true), _devices[1]]),
      );
      await settle(tester);
      expect(find.text(l10n.syncExchanging), findsOneWidget);
      expect(find.text('En cours'), findsOneWidget);
      expect(_button(tester, l10n.syncSyncing).onTap, isNull);

      sync.show(syncState(devices: [_devices[1]]));
      await settle(tester);
      expect(find.text('En attente'), findsOneWidget);
      expect(find.textContaining(l10n.syncStateAway), findsOneWidget);
    },
  );

  testApp(
    'a device in sight that does not answer is told apart from an absent one',
    _phone,
    overrides: [
      fakeSync(
        () => start(
          syncState(
            devices: [
              deviceStatus(
                phone,
                lastSync: _daysAgo,
                waiting: 2,
                problem: SyncProblem.unreachable,
              ),
            ],
          ),
        ),
      ),
    ],
    (tester) async {
      await _open(tester, l10n.settingsDevices);
      expect(
        find.text(
          'Sur ce Wi-Fi, sans réponse · synchronisé il y a 3 jours · '
          '2 modifications à lui envoyer',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Aucun appareil appairé ne répond pour l’instant. '
          '2 modifications attendent un appareil injoignable.',
        ),
        findsOneWidget,
      );
    },
  );

  testApp(
    'time passing shows without anything else changing',
    _phone,
    overrides: [fakeSync(() => start(syncState(devices: _devices)))],
    (tester) async {
      await tapOn(tester, find.text('Plus'));
      clock = clock.add(const Duration(minutes: 3));
      await tester.pump(const Duration(minutes: 1));
      expect(find.text('Appareils à jour · il y a 5\u00A0min'), findsOneWidget);
    },
  );

  testApp(
    'another budget open on the other device is nothing to act on',
    _phone,
    overrides: [
      fakeSync(
        () => start(
          syncState(
            devices: [
              deviceStatus(
                phone,
                lastSync: _justNow,
                waiting: 2,
                problem: SyncProblem.otherBudget,
              ),
            ],
          ),
        ),
      ),
    ],
    (tester) async {
      await tapOn(tester, find.text('Plus'));
      expect(find.text(l10n.syncElsewhere), findsOneWidget);
      await tapOn(tester, find.text(l10n.settingsDevices));
      expect(
        find.text(
          'Un autre budget y est ouvert · synchronisé il y a 2\u00A0min · '
          '2 modifications à lui envoyer',
        ),
        findsOneWidget,
      );
      expect(find.textContaining(l10n.syncStateElsewhere), findsOneWidget);
      expect(find.text('En attente'), findsOneWidget);
    },
  );

  testApp(
    'what stopped an exchange is said where it can be acted on',
    _phone,
    overrides: [fakeSync(() => start(syncState(devices: _devices)))],
    (tester) async {
      await _open(tester, l10n.settingsDevices);
      for (final problem in SyncProblem.values) {
        sync.show(
          syncState(
            devices: [
              deviceStatus(phone, problem: problem),
              _devices[1],
            ],
            problem: problem,
          ),
        );
        await settle(tester);
        expect(
          find.text(
            problem == SyncProblem.otherBudget
                ? SyncLabels.otherBudget(null)
                : SyncLabels.exchangeProblem(problem),
          ),
          findsWidgets,
          reason: problem.name,
        );
        // One that no longer answers is most often just gone, and one with
        // another budget open is fine.
        expect(
          find.text(switch (problem) {
            SyncProblem.unreachable || SyncProblem.otherBudget => 'En attente',
            _ => 'À vérifier',
          }),
          findsOneWidget,
          reason: problem.name,
        );
      }

      // Nobody answered, though nothing is wrong with any device.
      sync.show(
        syncState(devices: [_devices[1]], problem: SyncProblem.unreachable),
      );
      await settle(tester);
      expect(find.text(l10n.syncNobody), findsOneWidget);
      sync.show(
        syncState(devices: _devices, problem: SyncProblem.cannotListen),
      );
      await settle(tester);
      expect(find.text(l10n.syncCannotListen), findsOneWidget);
    },
  );

  testApp(
    'this device is renamed, hidden and kept from syncing on its own',
    _phone,
    overrides: [fakeSync(() => start(syncState(devices: _devices)))],
    (tester) async {
      await _open(tester, l10n.settingsDevices);
      final field = find.widgetWithText(TextField, 'Portable du bureau');
      await tester.enterText(field, 'Portable');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      // Emptied, it goes back to the name of the system.
      await tester.enterText(find.byType(TextField), '');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      expect(sync.asked, ['rename Portable', 'rename ']);
      expect(field, findsOneWidget);

      await tapOn(tester, find.text(l10n.syncVisible));
      expect(_prefs(tester).syncVisible, isFalse);
      await tapOn(tester, find.text(l10n.syncAuto));
      expect(_prefs(tester).syncAuto, isFalse);
    },
  );

  testApp(
    'a device is unpaired once the user is sure',
    _phone,
    overrides: [fakeSync(() => start(syncState(devices: _devices)))],
    (tester) async {
      await _open(tester, l10n.settingsDevices);
      final remove = _label(l10n.onboardingRemoveGroup(phone.name));
      await tapOn(tester, remove);
      expect(find.text(l10n.syncRemoveTitle(phone.name)), findsOneWidget);
      expect(find.text(SyncLabels.removeText(others: true)), findsOneWidget);
      await tapOn(tester, find.text(l10n.commonCancel));
      expect(sync.asked, isEmpty);
      await tapOn(tester, remove);
      await tapOn(tester, find.text(l10n.syncRemoveConfirm));
      expect(sync.asked, ['remove tel']);
    },
  );

  testApp(
    'a new device is let in after its code was compared',
    _phone,
    overrides: [fakeSync(() => start(syncState()))],
    (tester) async {
      await _open(tester, l10n.settingsDevices);
      await tapOn(tester, _label(l10n.syncAdd));
      expect(sync.asked, ['host']);
      expect(find.text(l10n.syncPreparing), findsOneWidget);

      sync.showHosting(offer(const PairingWaiting()));
      await settle(tester);
      expect(find.byType(QrCodeView), findsOneWidget);
      expect(_label(l10n.syncQr), findsOneWidget);
      expect(find.text('192.168.1.24:47800'), findsOneWidget);
      expect(find.textContaining('4827-9153', findRichText: true), findsOne);
      expect(find.text(l10n.syncWaiting), findsOneWidget);

      sync.showHosting(offer(const PairingCompare(tablet, '482917')));
      await settle(tester);
      expect(find.text(l10n.syncAsks(tablet.name)), findsOneWidget);
      expect(find.text('482\u00A0917'), findsOneWidget);
      expect(_label('4 8 2 9 1 7'), findsOneWidget);
      await tapOn(tester, find.text(l10n.syncRefuse));
      expect(sync.asked.last, 'refuse');
      expect(_button(tester, l10n.syncAccept).onTap, isNull);

      sync.showHosting(
        offer(
          const PairingWaiting(lastProblem: SyncProblem.refused),
          attemptsLeft: 4,
        ),
      );
      await settle(tester);
      expect(find.textContaining('Encore 4 essais'), findsOneWidget);

      sync.showHosting(offer(const PairingCompare(tablet, '103002')));
      await settle(tester);
      await tapOn(tester, find.text(l10n.syncAccept));
      expect(sync.asked.last, 'accept 103002');
      expect(_button(tester, l10n.syncAccept).onTap, isNull);
      sync.showHosting(
        offer(const PairingCompare(tablet, '103002', asked: false)),
      );
      await settle(tester);
      expect(find.text(l10n.syncAccept), findsNothing);
      expect(find.text(l10n.syncConfirmThere(tablet.name)), findsOneWidget);

      // It left before the end: nothing else shows until the user says so.
      sync.showHosting(
        offer(
          const PairingWaiting(
            lastProblem: SyncProblem.connectionLost,
            held: true,
          ),
          attemptsLeft: 3,
        ),
      );
      await settle(tester);
      expect(find.text(l10n.syncHeld), findsOneWidget);
      expect(find.text(l10n.syncWaiting), findsNothing);
      await reveal(tester, find.text(l10n.syncReopen));
      await tapOn(tester, find.text(l10n.syncReopen));
      expect(sync.asked.last, 'reopen');
      sync.showHosting(offer(PairingAccepted(pairedWith(tablet))));
      await settle(tester);
      expect(find.byType(PairPanel), findsNothing);
      expect(find.text(l10n.syncJoined(tablet.name)), findsOneWidget);
      expect(sync.asked.last, 'stopHosting');
      // The end of the exchange must not close anything else.
      sync.showHosting(offer(PairingDone(pairedWith(tablet))));
      await settle(tester);
      expect(find.text(l10n.syncThisDevice.toUpperCase()), findsOneWidget);
      // The confirmation goes away on its own.
      await tester.pump(const Duration(seconds: 3));
    },
  );

  testApp(
    'an offer that cannot be made or no longer holds can be made again',
    _phone,
    prefs: const {'sync_visible': 'false'},
    overrides: [fakeSync(() => start(syncState()))],
    (tester) async {
      await _open(tester, l10n.settingsDevices);
      await tapOn(tester, _label(l10n.syncAdd));
      expect(find.text(l10n.syncHidden), findsOneWidget);
      sync.showHosting(offer(const PairingWaiting(), addresses: const []));
      await settle(tester);
      expect(find.text(l10n.syncNoNetwork), findsOneWidget);
      await tapOn(tester, find.text(l10n.commonRetry));
      sync.showHosting(
        offer(const PairingWaiting(), addresses: const []),
        problem: SyncProblem.cannotListen,
      );
      await settle(tester);
      expect(find.text(l10n.syncCannotListen), findsOneWidget);

      for (final problem in SyncProblem.values) {
        sync.showHosting(offer(PairingFailed(problem)));
        await settle(tester);
        expect(find.text(SyncLabels.hostProblem(problem)), findsOneWidget);
      }
      await tapOn(tester, find.text(l10n.syncNewCode));
      expect(sync.asked, ['host', 'host', 'host']);

      await tapOn(tester, _label(l10n.commonClose));
      expect(sync.asked.last, 'stopHosting');
      expect(find.byType(PairPanel), findsNothing);
    },
  );

  for (final locks in [true, false]) {
    testApp(
      'leaving the app ${locks ? 'closes' : 'keeps'} the offer '
      '${locks ? 'when it locks' : 'when it does not lock'}',
      _phone,
      overrides: [fakeSync(() => start(syncState()))],
      (tester) async {
        await _open(tester, l10n.settingsDevices);
        if (locks) {
          final prefs = ProviderScope.containerOf(
            tester.element(find.byType(Scaffold).first),
          ).read(preferencesProvider.notifier);
          await tester.runAsync(() => prefs.set('lock_hash', 'x'));
        }
        await tapOn(tester, _label(l10n.syncAdd));
        for (final state in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
        await settle(tester);
        expect(find.byType(PairPanel), locks ? findsNothing : findsOneWidget);
        expect(sync.asked.contains('stopHosting'), locks);
      },
    );
  }

  testApp('the security section says how the exchanges are encrypted', _phone, (
    tester,
  ) async {
    await _open(tester, l10n.settingsSecurity);
    expect(find.text(l10n.syncEncryptedDesc), findsOneWidget);
    expect(find.text(l10n.syncEncryptedTag), findsOneWidget);
  });

  testApp(
    'erasing or restoring says what becomes of the other devices',
    _phone,
    overrides: [fakeSync(() => start(syncState(devices: _devices)))],
    (tester) async {
      await _open(tester, l10n.settingsDevices);
      expect(find.textContaining(l10n.settingsRestoreDevices), findsOneWidget);
      await tapOn(tester, _label(l10n.settingsBackHome));
      await tapOn(tester, find.text(l10n.settingsData));
      await tapOn(tester, find.text(l10n.settingsDeleteBudgetCta));
      expect(
        find.textContaining(l10n.settingsDeleteBudgetDevices),
        findsOneWidget,
      );
    },
  );

  for (final locale in AppLocalizations.supportedLocales) {
    testApp(
      'the sidebar follows the devices, in words it does not cut ($locale)',
      _desktop,
      platform: TargetPlatform.linux,
      locale: locale,
      overrides: [fakeSync(() => start(syncState()))],
      (tester) async {
        Future<void> expectLine(String line, List<DeviceStatus> devices) async {
          sync.show(syncState(devices: devices));
          await settle(tester);
          expect(find.text(line), findsOneWidget);
          expect(
            tester
                .renderObject<RenderParagraph>(
                  find.descendant(
                    of: find.text(line),
                    matching: find.byType(RichText),
                  ),
                )
                .didExceedMaxLines,
            isFalse,
            reason: line,
          );
          expect(
            tester.getSemantics(
              _label(l10n.settingsSwitchBudget('Budget perso')),
            ),
            isSemantics(value: line),
          );
        }

        await expectLine(l10n.syncOnlyHere, const []);
        await expectLine(l10n.syncRunning, [
          deviceStatus(phone, syncing: true, problem: SyncProblem.timeout),
        ]);
        await expectLine(SyncLabels.upToDate(null), _devices);
        await expectLine(l10n.syncFar, [_devices[1]]);
        await expectLine(l10n.syncFar, [
          deviceStatus(phone, problem: SyncProblem.unreachable),
        ]);
        await expectLine(l10n.syncFailing, [
          _devices[0],
          deviceStatus(tablet, near: false, problem: SyncProblem.wrongKey),
        ]);
        await expectLine(l10n.syncBehind, [deviceStatus(phone, waiting: 1)]);
        await expectLine(l10n.syncOtherOpen, [
          deviceStatus(phone, problem: SyncProblem.otherBudget),
        ]);
      },
    );
  }

  for (final (size, platform) in [
    (const Size(320, 640), TargetPlatform.android),
    (const Size(768, 1024), TargetPlatform.android),
    (_desktop, TargetPlatform.linux),
  ]) {
    testApp(
      'the devices fit ${size.width.round()} px in a larger text',
      size,
      platform: platform,
      overrides: [fakeSync(() => start(syncState(devices: _devices)))],
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await settle(tester);
        await tapOn(
          tester,
          find.text(size.width < 600 ? 'Plus' : 'Réglages').last,
        );
        await tapOn(tester, find.text(l10n.settingsDevices).last);
        sync.show(
          syncState(
            devices: [
              deviceStatus(phone, problem: SyncProblem.sameDevice),
              deviceStatus(
                tablet,
                lastSync: _daysAgo,
                waiting: 2,
                problem: SyncProblem.otherBudget,
              ),
            ],
            problem: SyncProblem.cannotListen,
          ),
        );
        await settle(tester);
        await reveal(tester, find.text(l10n.syncAuto));
        await settle(tester);
        await tapOn(tester, _label(l10n.syncAdd).last);
        const two = [
          SyncAddress('192.168.100.124'),
          SyncAddress('172.31.255.254', 50123),
        ];
        sync.showHosting(offer(const PairingWaiting(), addresses: two));
        await settle(tester);
        sync.showHosting(
          offer(const PairingCompare(tablet, '482917'), addresses: two),
        );
        await settle(tester);
        // In sight without scrolling: nothing else says that it came.
        expect(find.text(l10n.syncAccept).hitTestable(), findsOneWidget);
        sync.showHosting(
          offer(
            const PairingCompare(tablet, '482917', asked: false),
            addresses: two,
          ),
        );
        await settle(tester);
        for (final problem in SyncProblem.values) {
          sync.showHosting(
            offer(
              PairingWaiting(lastProblem: problem, held: true),
              addresses: two,
            ),
          );
          await settle(tester);
        }
      },
    );
  }
}
