import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/app/providers.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/sync/discovery.dart';
import 'package:pecule/sync/exchange.dart';
import 'package:pecule/sync/pairing.dart';
import 'package:pecule/sync/problem.dart';
import 'package:pecule/ui/labels.dart';
import 'package:pecule/ui/sync/qr_reader.dart';

import 'harness.dart';
import 'sync_fake.dart';

const _phone = Size(390, 844);
const _desktop = Size(1280, 824);

const _offering = NearbyDevice(
  info: phone,
  host: '192.168.1.24',
  port: 47800,
  pairing: true,
);
const _idle = NearbyDevice(info: tablet, host: '192.168.1.31', port: 47800);

Finder _field(String hint) => find.widgetWithText(TextField, hint);

void _scan(WidgetTester tester, String text) =>
    tester.widget<QrReader>(find.byType(QrReader)).onRead(text);

void main() {
  late FakeSync sync;
  final overrides = [fakeSync(() => sync = FakeSync(syncState()))];

  testApp(
    'a scanned code leads to the budget',
    _phone,
    seed: false,
    overrides: overrides,
    (tester) async {
      await tapOn(tester, find.text(l10n.onboardingJoin));
      expect(sync.asked, ['look']);
      expect(find.text('2 sur 3'), findsOneWidget);
      // There is no camera here.
      expect(find.text(l10n.syncCameraMissing), findsOneWidget);
      expect(find.text(l10n.syncCameraMissingHint), findsOneWidget);

      _scan(tester, 'un code');
      sync.showJoining(const PairingWaiting());
      await settle(tester);
      expect(sync.asked.last, 'scanned un code');
      expect(find.byType(QrReader), findsNothing);
      expect(find.text(l10n.syncScanned), findsOneWidget);
      expect(find.text(l10n.syncConnecting), findsOneWidget);

      sync.showJoining(const PairingCompare(phone, '482917', asked: false));
      await settle(tester);
      expect(find.text('482\u00A0917'), findsOneWidget);
      expect(find.text(l10n.syncSameCode), findsNothing);
      expect(find.bySemanticsLabel(RegExp('4 8 2 9 1 7')), findsOneWidget);
      expect(find.text(l10n.syncVerify(phone.name)), findsOneWidget);

      sync.showJoining(PairingAccepted(pairedWith(phone)));
      await settle(tester);
      expect(find.text(l10n.syncReceivingStart), findsOneWidget);
      expect(find.text(l10n.commonCancel), findsNothing);
      sync.showJoining(
        PairingAccepted(
          pairedWith(phone),
          const SyncProgress(received: 500, toReceive: 2000),
        ),
      );
      await settle(tester);
      expect(find.text('25\u00A0% reçus'), findsOneWidget);

      sync.showJoining(PairingDone(pairedWith(phone)));
      await settle(tester);
      expect(find.text('3 sur 3'), findsOneWidget);
      expect(find.text(l10n.syncDoneTitle), findsOneWidget);
      expect(find.text(l10n.syncDoneText(phone.name)), findsOneWidget);
      expect(find.bySemanticsLabel(l10n.commonBack), findsNothing);
      expect(sync.asked.last, 'stopLooking');
      await tapOn(tester, find.text(l10n.onboardingOpen));
      expect(find.text('Plus'), findsOneWidget);
    },
  );

  testApp(
    'a code is not scanned again before the user asks',
    _phone,
    seed: false,
    overrides: overrides,
    (tester) async {
      await tapOn(tester, find.text(l10n.onboardingJoin));
      _scan(tester, 'un code');
      for (final problem in SyncProblem.values) {
        sync.showJoining(PairingFailed(problem));
        await settle(tester);
        expect(find.text(SyncLabels.joinProblem(problem)), findsOneWidget);
        expect(find.byType(QrReader), findsNothing);
      }
      await tapOn(tester, find.text(l10n.syncScanAgain));
      expect(find.byType(QrReader), findsOneWidget);

      _scan(tester, 'un autre');
      sync.showJoining(const PairingCompare(phone, '482917'));
      await settle(tester);
      await tapOn(tester, find.text(l10n.commonCancel));
      expect(sync.asked.last, 'cancelJoin');
      expect(find.byType(QrReader), findsNothing);
      expect(find.text(l10n.syncScanAgain), findsOneWidget);
    },
  );

  testApp(
    'a device found on the network is joined, or refuses',
    _desktop,
    platform: TargetPlatform.linux,
    seed: false,
    overrides: overrides,
    (tester) async {
      expect(find.text(l10n.onboardingJoinAddress), findsOneWidget);
      await tapOn(tester, find.text(l10n.onboardingJoin));
      expect(find.text(l10n.syncWayQr), findsNothing);
      expect(find.text(l10n.syncSearching), findsOneWidget);

      sync.show(syncState(nearby: [_idle]));
      await settle(tester);
      expect(find.text(SyncLabels.notOffering([tablet.name])), findsOneWidget);
      sync.show(syncState(nearby: [_idle, _offering]));
      await settle(tester);
      expect(find.text(l10n.syncSearching), findsNothing);
      expect(find.text(tablet.name), findsNothing);
      expect(find.text('Téléphone · 192.168.1.24'), findsOneWidget);
      await tapOn(tester, find.text(phone.name));
      expect(sync.asked.last, 'found tel');

      sync.showJoining(const PairingCompare(phone, '482917'));
      await settle(tester);
      expect(find.text('482\u00A0917'), findsOneWidget);
      // Anyone could have answered: this user has to compare too.
      expect(find.text(l10n.syncVerifyHere(phone.name)), findsOneWidget);
      expect(find.text(l10n.syncVerify(phone.name)), findsNothing);
      await tapOn(tester, find.text(l10n.syncSameCode));
      expect(sync.asked.last, 'confirm');
      sync.showJoining(const PairingCompare(phone, '482917', asked: false));
      await settle(tester);
      expect(find.text(l10n.syncSameCode), findsNothing);
      expect(find.text(l10n.syncVerify(phone.name)), findsOneWidget);
      sync.showJoining(const PairingRefused());
      await settle(tester);
      expect(
        find.text(SyncLabels.joinProblem(SyncProblem.refused)),
        findsOneWidget,
      );
      await tapOn(tester, find.text(phone.name));
      expect(sync.asked.where((a) => a == 'found tel'), hasLength(2));
    },
  );

  testApp(
    'an address and a code are checked before they are used',
    _phone,
    seed: false,
    overrides: overrides,
    (tester) async {
      await tapOn(tester, find.text(l10n.onboardingJoin));
      await tapOn(tester, find.text(l10n.syncWayAddress));
      expect(
        find.text(l10n.syncAddressBad(SyncLabels.addressHint)),
        findsNothing,
      );
      await tapOn(tester, find.text(l10n.syncJoinCta));
      expect(
        find.text(l10n.syncAddressBad(SyncLabels.addressHint)),
        findsOneWidget,
      );
      expect(find.text(l10n.syncCodeBad(SyncLabels.codeHint)), findsOneWidget);

      await tester.enterText(_field(SyncLabels.addressHint), '192.168.1.24');
      await tester.enterText(_field(SyncLabels.codeHint), '4827 915');
      await settle(tester);
      expect(
        find.text(l10n.syncAddressBad(SyncLabels.addressHint)),
        findsNothing,
      );
      expect(find.text(l10n.syncCodeBad(SyncLabels.codeHint)), findsOneWidget);
      await tapOn(tester, find.text(l10n.syncJoinCta));
      expect(sync.asked.where((a) => a.startsWith('typed')), isEmpty);
      await tester.enterText(_field('4827 915'), '4827 9153');
      await settle(tester);
      await tapOn(tester, find.text(l10n.syncJoinCta));
      expect(sync.asked.last, 'typed 192.168.1.24:47800 4827 9153');
    },
  );

  testApp(
    'back gives the join up, and lets a budget be created',
    _phone,
    seed: false,
    overrides: overrides,
    (tester) async {
      await tapOn(tester, find.text(l10n.onboardingJoin));
      _scan(tester, 'un code');
      sync.showJoining(const PairingCompare(phone, '482917'));
      await settle(tester);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(sync.asked.last, 'stopLooking');
      expect(find.text('1 sur 5'), findsOneWidget);
      sync.showJoining(null);

      // The step starts afresh.
      await tapOn(tester, find.text(l10n.onboardingJoin));
      expect(find.byType(QrReader), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel(l10n.commonBack));
      await setUpBudget(tester);
      expect(find.text('Plus'), findsOneWidget);
    },
  );

  testApp(
    'back erases a budget that was arriving, once the user is sure',
    _phone,
    seed: false,
    overrides: overrides,
    (tester) async {
      await tapOn(tester, find.text(l10n.onboardingJoin));
      sync.showJoining(PairingAccepted(pairedWith(phone)));
      await settle(tester);
      await tapOn(tester, find.bySemanticsLabel(l10n.commonBack));
      expect(find.text(l10n.syncStopTitle), findsOneWidget);
      await tapOn(tester, find.text(l10n.commonCancel));
      expect(sync.asked, isNot(contains('erase')));
      expect(find.text(l10n.syncReceiving), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel(l10n.commonBack));
      await tapOn(tester, find.text(l10n.syncStopConfirm));
      expect(sync.asked.last, 'erase');
      expect(find.text('1 sur 5'), findsOneWidget);
    },
  );

  testApp(
    'what arrived whole while the user was asked is kept',
    _phone,
    seed: false,
    overrides: overrides,
    (tester) async {
      await tapOn(tester, find.text(l10n.onboardingJoin));
      sync.showJoining(PairingAccepted(pairedWith(phone)));
      await settle(tester);
      await tapOn(tester, find.bySemanticsLabel(l10n.commonBack));
      sync.showJoining(PairingDone(pairedWith(phone)));
      await settle(tester);
      await tapOn(tester, find.text(l10n.syncStopConfirm));
      expect(sync.asked, isNot(contains('erase')));
      expect(find.text(l10n.syncDoneTitle), findsOneWidget);
    },
  );

  testApp(
    'a budget cut on its way still opens the app',
    _phone,
    seed: false,
    overrides: overrides,
    (tester) async {
      await tapOn(tester, find.text(l10n.onboardingJoin));
      sync.showJoining(
        PairingDone(pairedWith(phone), syncProblem: SyncProblem.connectionLost),
      );
      await settle(tester);
      expect(find.text(l10n.syncDoneTitle), findsNothing);
      expect(find.text(l10n.commonPairedDevices), findsOneWidget);
      expect(
        find.text(SyncLabels.exchangeProblem(SyncProblem.connectionLost)),
        findsOneWidget,
      );
      await tapOn(tester, find.text(l10n.onboardingOpen));
      expect(find.text('Plus'), findsOneWidget);
    },
  );

  testApp(
    'no second budget is created on a device paired meanwhile',
    _phone,
    seed: false,
    overrides: overrides,
    (tester) async {
      await tapOn(tester, find.text(l10n.onboardingCreate));
      await tapOn(tester, find.text(l10n.commonContinue));
      await tapOn(tester, find.text(l10n.commonContinue));
      final db = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      ).read(databaseProvider);
      await tester.runAsync(
        () => db
            .into(db.meta)
            .insert(
              MetaCompanion.insert(
                key: '${BudgetRepository.peerKey}tel',
                value: '{}',
              ),
            ),
      );
      await tapOn(tester, find.text(l10n.commonLater));
      expect(await tester.runAsync(() => db.select(db.ops).get()), isEmpty);
    },
  );

  for (final (size, platform) in [
    (const Size(320, 640), TargetPlatform.android),
    (const Size(800, 1000), TargetPlatform.android),
    (_desktop, TargetPlatform.linux),
  ]) {
    testApp(
      'joining fits ${size.width.round()} px in a larger text',
      size,
      platform: platform,
      seed: false,
      overrides: overrides,
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await settle(tester);
        await tapOn(tester, find.text(l10n.onboardingJoin));
        if (platform == TargetPlatform.android) {
          _scan(tester, 'un code');
          sync.showJoining(const PairingWaiting());
          await settle(tester);
          expect(find.text(l10n.syncConnecting).hitTestable(), findsOneWidget);
          sync.showJoining(const PairingCompare(phone, '482917'));
          await settle(tester);
          expect(find.text('482\u00A0917').hitTestable(), findsOneWidget);
          await tapOn(tester, find.text('Wi-Fi'));
        }
        for (final way in ['Wi-Fi', l10n.syncWayAddress]) {
          sync.show(syncState(nearby: [_offering, _idle]));
          await settle(tester);
          await tapOn(tester, find.text(way));
          for (final problem in SyncProblem.values) {
            sync.showJoining(PairingFailed(problem));
            await settle(tester);
          }
          sync.showJoining(const PairingCompare(phone, '482917'));
          await settle(tester);
          expect(find.text('482\u00A0917').hitTestable(), findsOneWidget);
        }
        sync.showJoining(
          PairingDone(pairedWith(phone), syncProblem: SyncProblem.sameDevice),
        );
        await settle(tester);
        await reveal(
          tester,
          find.text((l10n.syncAnywhere, l10n.syncAnywhereText).$1),
        );
        await settle(tester);
      },
    );
  }
}
