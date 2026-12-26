import 'dart:convert';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/app/bank_return.dart';
import 'package:pecule/app/bank_sync.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/import/bank_api.dart';
import 'package:pecule/import/bank_sync.dart';
import 'package:pecule/import/statement.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/ui/bank/bank_app.dart';
import 'package:pecule/ui/bank/bank_flow.dart';
import 'package:pecule/ui/labels.dart';

import '../bank_fake.dart';
import 'harness.dart';

const _phone = Size(390, 844);
const _desktop = Size(1280, 800);

Finder _field(String text) => find.widgetWithText(TextField, text);

StatementLine _line(String date, int amount, String label) =>
    StatementLine(date: date, amount: amount, label: label);

/// Connects the demo budget's current account to Banque Populaire, synced
/// twelve minutes before the test's clock.
Future<String> _connected(
  BudgetRepository repo, {
  DateTime? validUntil,
  String since = '2026-12-01',
}) async {
  await testDevice.saveBankApp(testBankApp);
  final data = await repo.load();
  final courant = data.accounts.firstWhere((a) => a.name == 'Compte courant');
  final id = await repo.connectBank(
    bank: const BankInfo(
      name: 'Banque Populaire',
      country: 'FR',
      maxConsentDays: 180,
    ),
    session: BankSession(
      id: 'session-0',
      validUntil: validUntil ?? DateTime.utc(2027, 6, 18),
      accounts: testAccounts,
    ),
    plans: [
      BankLinkPlan(
        account: testAccounts.first,
        target: IntoAccount(courant.id),
        since: since,
      ),
    ],
    today: DateTime(2026, 12, 20),
  );
  await repo.recordBankSync(
    id,
    BankLogEntry(
      at: DateTime(2026, 12, 19, 23, 48),
      bank: 'Banque Populaire',
      connection: id,
      added: 3,
    ),
    succeeded: true,
  );
  return id;
}

void main() {
  late FakeBankApi api;
  late List<Uri> opened;
  late List<(Uri, String)> waited;
  late List<FakeBankReturn> backs;
  late BudgetRepository repo;

  setUp(() {
    api = FakeBankApi();
    opened = [];
    waited = [];
    backs = [];
  });

  List<Override> overrides() => [
    bankApiProvider.overrideWithValue((_) => api),
    linkOpenerProvider.overrideWithValue((uri) async {
      opened.add(uri);
      return true;
    }),
    bankKeyPickerProvider.overrideWithValue(
      () async => (name: 'pecule.pem', bytes: utf8.encode(testPem)),
    ),
  ];

  Future<BudgetData> load(WidgetTester tester) async =>
      (await tester.runAsync(repo.load))!;

  Future<void> openBank(WidgetTester tester) async {
    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(l10n.commonBankSync));
  }

  testApp(
    'the application is set, tested, then a bank is connected',
    _phone,
    (tester) async {
      await openBank(tester);
      expect(find.text(l10n.bankNotConfigured), findsOneWidget);

      await tapOn(tester, find.text(l10n.bankConfigure));
      expect(find.text(l10n.bankAppIntro), findsOneWidget);
      expect(find.text(l10n.bankNotSet), findsOneWidget);
      expect(find.text(bankReturnRelay), findsOneWidget);
      await tapOn(tester, find.text(l10n.bankTest));
      expect(find.text(l10n.bankIncomplete), findsOneWidget);
      expect(api.calls, isEmpty);

      await tapOn(
        tester,
        find.bySemanticsLabel('${l10n.bankFill} : ${l10n.bankAppId}'),
      );
      await tester.enterText(_field(BankLabels.appIdHint), testBankApp.id);
      await tapOn(tester, find.text(l10n.commonSave));
      expect(find.text(testBankApp.id), findsOneWidget);

      await tapOn(
        tester,
        find.bySemanticsLabel('${l10n.bankLoad} : ${l10n.bankKey}'),
      );
      expect(find.text('pecule.pem'), findsOneWidget);
      expect(find.text(l10n.bankKeyLoaded), findsOneWidget);

      await tapOn(
        tester,
        find.bySemanticsLabel('${l10n.commonEdit} : ${l10n.bankRedirect}'),
      );
      await tester.enterText(
        find.byType(TextField),
        'http://example.org/retour',
      );
      await tapOn(tester, find.text(l10n.commonSave));
      expect(find.text(l10n.bankBadRedirect), findsOneWidget);
      await tester.enterText(_field('http://example.org/retour'), testRedirect);
      await tapOn(tester, find.text(l10n.commonSave));
      expect(find.text(testRedirect), findsOneWidget);

      api.application_ = const BankApplication(
        name: 'Pécule',
        environment: BankEnvironment.sandbox,
        redirectUrls: ['https://ailleurs.example/'],
        active: true,
      );
      await tapOn(tester, find.text(l10n.bankTest));
      expect(find.text(l10n.bankTestRedirect), findsOneWidget);
      api.application_ = const BankApplication(
        name: 'Pécule',
        environment: BankEnvironment.sandbox,
        redirectUrls: [testRedirect],
        active: true,
      );
      await tapOn(tester, find.text(l10n.bankTest));
      expect(find.text(l10n.bankAccepted), findsOneWidget);
      expect(find.text(l10n.bankSandbox), findsOneWidget);

      await tapOn(tester, find.bySemanticsLabel(l10n.commonBack));
      expect(find.text(l10n.bankNoConnection), findsOneWidget);
      expect(find.text('Bac à sable · clé chargée'), findsOneWidget);

      // The bank.
      api.balances = {'uid-livret': 450000};
      api.lines = {
        'uid-courant': [_line('2026-12-14', -2360, 'CB CARREFOUR 14/12')],
      };
      await tapOn(tester, find.text(l10n.bankAddBank).first);
      expect(find.text(l10n.bankPickTitle), findsOneWidget);
      expect(find.text('Étape 1 sur 4'), findsOneWidget);
      expect(find.text('BNP Paribas'), findsOneWidget);
      await tester.enterText(_field(l10n.bankSearch), 'revo');
      await settle(tester);
      expect(find.text('BNP Paribas'), findsNothing);
      await tester.enterText(_field('revo'), 'zzz');
      await settle(tester);
      expect(find.text(l10n.bankNoBanks), findsOneWidget);
      await tester.enterText(_field('zzz'), '');
      await settle(tester);
      await tapOn(tester, find.text('Banque Populaire'));
      await tapOn(tester, find.text(l10n.commonContinue));

      // The consent, given on the bank's site.
      expect(find.text(l10n.bankConsentTitle), findsOneWidget);
      expect(find.text('Jusqu’à 180 jours, puis à renouveler'), findsOneWidget);
      await tapOn(tester, find.text('Continuer vers Banque Populaire'));
      expect(opened, [api.authUrl]);
      expect(api.lastRedirect, testRedirect);
      expect(
        api.lastValidUntil,
        DateTime(2026, 12, 20).add(const Duration(days: 180)),
      );
      expect(find.text(l10n.bankWaitingHead), findsOneWidget);
      expect(find.text('${api.authUrl}'), findsOneWidget);

      final state = api.lastState!;
      await tester.enterText(
        _field(BankLabels.returnHint),
        '$testRedirect?code=code-ok&state=autre',
      );
      await tapOn(tester, find.text(l10n.bankFinished));
      expect(find.text(l10n.bankReturnForeign), findsOneWidget);
      await tester.enterText(
        find.byType(TextField),
        '$testRedirect?error=access_denied&error_description=Refus&'
        'state=$state',
      );
      await tapOn(tester, find.text(l10n.bankFinished));
      expect(find.text(l10n.bankDenied('Refus')), findsOneWidget);
      await tester.enterText(
        find.byType(TextField),
        '$testRedirect?code=expired&state=$state',
      );
      await tapOn(tester, find.text(l10n.bankFinished));
      expect(
        find.text(BankLabels.flowProblem(BankProblem.rejected)),
        findsOneWidget,
      );
      await tester.enterText(
        find.byType(TextField),
        '$testRedirect?code=code-ok&state=$state',
      );
      await tapOn(tester, find.text(l10n.bankFinished));

      // Where each account goes.
      expect(find.text(l10n.bankMapTitle), findsOneWidget);
      expect(find.text(l10n.bankShared('Banque Populaire', 2)), findsOneWidget);
      expect(find.text(l10n.bankExisting('Compte courant')), findsOneWidget);
      expect(find.text(l10n.bankNewAccount), findsOneWidget);
      expect(find.text(formatCents(450000)), findsOneWidget);
      expect(find.text('FR76 •••• 4417 · Compte courant'), findsOneWidget);
      await tapOn(tester, find.text(l10n.bankConnectAccounts(2)));

      expect(find.text(l10n.bankConnected('Banque Populaire')), findsOneWidget);
      expect(find.text(l10n.bankAdded(1)), findsWidgets);
      final data = await load(tester);
      final livret = data.accounts.singleWhere((a) => a.name == 'Livret Bleu');
      expect(accountBalances(data)[livret.id], 450000);
      expect(data.bankLinks.length, 2);

      await tapOn(tester, find.text(l10n.commonOpenReview));
      expect(find.textContaining('6 opérations en attente'), findsOneWidget);
    },
    prepare: (r) async => repo = r,
    overrides: overrides(),
  );

  testApp(
    'a connection syncs, says when it fails, and is let go',
    _desktop,
    (tester) async {
      expect(find.text('Synchronisé il y a 12\u00A0min'), findsOneWidget);
      await tapOn(tester, find.text(l10n.commonBankSync).first);
      expect(find.text(BankLabels.status(BankStatus.connected)), findsWidgets);
      expect(find.text('Synchronisée il y a 12\u00A0min'), findsOneWidget);
      expect(
        find.text(l10n.bankValidUntil(longDate(DateTime(2027, 6, 18)))),
        findsOneWidget,
      );
      expect(
        find.text(l10n.bankDaysLeft(180, 180, bankRenewNotice)),
        findsNothing,
      );
      expect(find.text(l10n.bankExpiryText), findsNothing);
      expect(find.text('FR76 •••• 4417'), findsOneWidget);
      expect(find.text(l10n.bankAdded(3)), findsOneWidget);

      // The frequencies share the width of their block equally.
      final centers = [
        for (final f in BankFrequency.presets)
          tester.getCenter(find.text(BankLabels.frequencyShort(f))),
      ];
      expect(centers.map((c) => c.dy).toSet().length, 1);
      expect(
        centers[1].dx - centers[0].dx,
        moreOrLessEquals(centers[2].dx - centers[1].dx, epsilon: 1),
      );

      await tapOn(tester, find.text(l10n.bankWhatIfExpires));
      expect(find.text(l10n.bankExpiryText), findsOneWidget);

      api.lines = {
        'uid-courant': [_line('2026-12-20', -480, 'BOULANGERIE')],
      };
      await tapOn(tester, find.text(l10n.commonSync));
      expect(find.text(l10n.bankAdded(1)), findsWidgets);
      await tapOn(tester, find.text(l10n.commonToReview).first);
      expect(find.textContaining('6 opérations en attente'), findsOneWidget);

      await tapOn(tester, find.text(l10n.commonBankSync).first);
      api.fail = BankProblem.unreachable;
      await tapOn(tester, find.text(l10n.commonSync));
      expect(
        find.text(BankLabels.problem(BankProblem.unreachable)),
        findsWidgets,
      );
      expect(find.text(BankLabels.status(BankStatus.failing)), findsWidgets);
      api.fail = null;

      await tapOn(
        tester,
        find.text(BankLabels.frequencyShort(BankFrequency.daily)),
      );
      expect((await load(tester)).bankConnections.single.frequency, 'daily');

      await tapOn(tester, find.text(l10n.bankFrequencyCustom));
      await tester.enterText(find.byType(TextField).last, '10');
      await tapOn(tester, find.text(l10n.bankUnitMinutes));
      expect(find.text(l10n.bankFrequencyLimit), findsNothing);
      await tapOn(tester, find.text(l10n.commonSave));
      expect(find.text(l10n.bankFrequencyInvalid), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, '30');
      await settle(tester);
      expect(find.text(l10n.bankFrequencyLimit), findsOneWidget);
      await tapOn(tester, find.text(l10n.commonSave));
      expect((await load(tester)).bankConnections.single.frequency, 'every30m');
      await tapOn(tester, find.text(l10n.bankEveryMinutes(30)));
      await tester.enterText(find.byType(TextField).last, '1');
      await tapOn(tester, find.text(l10n.bankUnitWeeks));
      expect(find.text(l10n.bankFrequencyLimit), findsNothing);
      await tapOn(tester, find.text(l10n.commonSave));
      expect(find.text(l10n.commonEveryWeek), findsOneWidget);

      await tapOn(
        tester,
        find.bySemanticsLabel(l10n.bankImportOf('Compte courant')),
      );
      expect((await load(tester)).bankLinks.single.enabled, isFalse);

      await tapOn(
        tester,
        find.bySemanticsLabel(
          l10n.bankSinceOf(
            'Compte courant',
            dayMonthYear(parseDay('2026-12-01')),
          ),
        ),
      );
      await tapOn(tester, find.bySemanticsLabel('15 décembre 2026'));
      expect((await load(tester)).bankLinks.single.since, '2026-12-15');
      expect(
        find.text(l10n.bankSince(dayMonthYear(parseDay('2026-12-15')))),
        findsOneWidget,
      );

      await tapOn(tester, find.text(l10n.bankDisconnect));
      expect(
        find.text(l10n.bankDisconnectTitle('Banque Populaire')),
        findsOneWidget,
      );
      await tapOn(tester, find.text(l10n.bankDisconnectConfirm));
      expect(api.calls.last, 'close session-0');
      expect(find.text(l10n.bankNoConnection), findsOneWidget);

      await tapOn(
        tester,
        find.bySemanticsLabel('Annuler\u00A0: Déconnexion de Banque Populaire'),
      );
      expect(find.text(l10n.bankDisconnect), findsOneWidget);
      expect((await load(tester)).bankConnections.single.deleted, isFalse);
      // The bank ended the consent: the connection waits for a renewal.
      expect(find.text(BankLabels.status(BankStatus.expired)), findsWidgets);
      expect(find.text(l10n.bankClosedEntry), findsOneWidget);
    },
    platform: TargetPlatform.linux,
    prepare: (r) async {
      repo = r;
      await _connected(r);
    },
    overrides: overrides(),
  );

  testApp(
    'the frequencies hold on one line of a narrow phone',
    const Size(320, 700),
    (tester) async {
      await openBank(tester);
      final labels = [
        for (final f in BankFrequency.presets) BankLabels.frequencyShort(f),
        l10n.bankFrequencyCustom,
      ];
      final lines = {
        for (final label in labels) tester.getCenter(find.text(label)).dy,
      };
      expect(lines.length, 1);
    },
    prepare: _connected,
    overrides: overrides(),
  );

  testApp(
    'a phone syncs a due bank when it comes back, not from the background',
    _phone,
    (tester) async {
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
      clock = DateTime(2026, 12, 20, 9);
      await tester.pump(bankCheckEvery);
      await settle(tester);
      expect(api.calls, isEmpty);

      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(api.calls, isNotEmpty);
    },
    prepare: _connected,
    overrides: overrides(),
  );

  testApp(
    'a bank account is moved to an imported account, from the bank',
    _desktop,
    (tester) async {
      api.lines = {
        'uid-courant': [_line('2026-12-19', -480, 'BOULANGERIE')],
      };
      await tapOn(tester, find.text(l10n.commonBankSync).first);
      await tapOn(tester, find.text(l10n.bankChangeAccount));
      await tapOn(tester, find.text('Joint YNAB').last);
      expect(find.text(l10n.bankReplacedTitle('Compte courant')), findsOne);
      // Closed without an answer, nothing changes.
      await tester.tapAt(const Offset(5, 5));
      await settle(tester);
      var data = await load(tester);
      String nameOf(String? id) =>
          data.accounts.firstWhere((a) => a.id == id).name;
      expect(nameOf(data.bankLinks.single.accountId), 'Compte courant');

      await tapOn(tester, find.text(l10n.bankChangeAccount));
      await tapOn(tester, find.text('Joint YNAB').last);
      await tapOn(tester, find.text(l10n.commonKeep));
      data = await load(tester);
      expect(nameOf(data.bankLinks.single.accountId), 'Joint YNAB');
      expect(data.bankLinks.single.since, '2026-12-01');
      expect(
        data.accounts.firstWhere((a) => a.name == 'Compte courant').deleted,
        isFalse,
      );
      expect(
        nameOf(
          data.transactions
              .singleWhere((t) => t.bankLabel == 'BOULANGERIE')
              .accountId,
        ),
        'Joint YNAB',
      );

      await tapOn(tester, find.text(l10n.bankChangeAccount));
      await tapOn(tester, find.text(l10n.bankNoAccount));
      expect((await load(tester)).bankLinks.single.accountId, isNull);
      expect(find.text(l10n.bankUnlinked), findsOneWidget);
      expect(find.text(l10n.bankPickAccount), findsOneWidget);
    },
    platform: TargetPlatform.linux,
    prepare: (r) async {
      repo = r;
      await r.createAccount('Joint YNAB', kind: 'cash');
      await _connected(r);
    },
    overrides: overrides(),
  );

  testApp(
    'an imported account takes its bank account, from its own menu',
    _phone,
    (tester) async {
      api.lines = {
        'uid-courant': [_line('2026-12-19', -480, 'BOULANGERIE')],
      };
      await tapOn(tester, find.text('Comptes'));
      await tapOn(tester, find.text('Joint YNAB'));
      await tapOn(tester, find.bySemanticsLabel(l10n.accountsManage));
      await tapOn(tester, find.text(l10n.accountsLinkBank));
      await tapOn(tester, find.text('Banque Populaire · Compte courant'));
      await tapOn(tester, find.text(l10n.commonDelete));

      final data = await load(tester);
      final joint = data.accounts.firstWhere((a) => a.name == 'Joint YNAB');
      expect(data.bankLinks.single.accountId, joint.id);
      expect(
        data.accounts.where((a) => a.name == 'Compte courant' && !a.deleted),
        isEmpty,
      );
      expect(
        data.transactions
            .singleWhere((t) => t.bankLabel == 'BOULANGERIE')
            .accountId,
        joint.id,
      );
      await tapOn(tester, find.bySemanticsLabel(l10n.accountsManage));
      expect(find.text('Banque Populaire · Compte courant'), findsWidgets);
    },
    prepare: (r) async {
      repo = r;
      await r.createAccount('Joint YNAB', kind: 'cash');
      await _connected(r);
    },
    overrides: overrides(),
  );

  testApp(
    'without a bank, the menu of an account offers to connect one',
    _phone,
    (tester) async {
      await tapOn(tester, find.text('Comptes'));
      await tapOn(tester, find.text('Compte courant'));
      await tapOn(tester, find.bySemanticsLabel(l10n.accountsManage));
      expect(find.text(l10n.accountsLinkBank), findsNothing);
      await tapOn(tester, find.text(l10n.commonConnectBank));
      expect(find.text(l10n.bankNotConfigured), findsOneWidget);
    },
    prepare: (r) async => repo = r,
    overrides: overrides(),
  );

  testApp(
    'each account says how far back the bank goes, and is read once',
    _phone,
    (tester) async {
      await openBank(tester);
      await tapOn(tester, find.text(l10n.bankAddBank).first);
      await tapOn(tester, find.text('Banque Populaire'));
      await tapOn(tester, find.text(l10n.commonContinue));
      await tapOn(tester, find.text('Continuer vers Banque Populaire'));
      await tester.enterText(
        find.byType(TextField),
        '$testRedirect?code=code-ok&state=${api.lastState}',
      );
      await tapOn(tester, find.text(l10n.bankFinished));
      expect(
        find.text(l10n.bankHistorySince(dayMonthYear(parseDay('2026-10-14')))),
        findsOneWidget,
      );
      expect(find.text(l10n.bankHistoryNone), findsOneWidget);

      // The calendar stops at that day.
      await tapOn(
        tester,
        find.bySemanticsLabel(
          l10n.bankSinceOf(
            'Compte courant',
            dayMonthYear(parseDay('2026-12-01')),
          ),
        ),
      );
      final back = find.bySemanticsLabel(l10n.commonPreviousMonth);
      await tapOn(tester, back);
      await tapOn(tester, back);
      await tapOn(tester, back);
      expect(find.bySemanticsLabel('14 octobre 2026'), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel('13 octobre 2026'));
      expect(find.bySemanticsLabel('14 octobre 2026'), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel('15 octobre 2026'));

      await tapOn(tester, find.text(l10n.bankConnectAccounts(2)));
      expect(find.text(l10n.bankAdded(1)), findsWidgets);
      expect(api.calls.where((c) => c.startsWith('transactions')), isEmpty);
      final data = await load(tester);
      expect(
        [
          for (final t in data.transactions)
            if (t.bankLabel == 'VIEUX' || t.bankLabel == 'RECENT') t.bankLabel,
        ],
        ['RECENT'],
      );
    },
    prepare: (r) async {
      repo = r;
      await testDevice.saveBankApp(testBankApp);
      api.lines = {
        'uid-courant': [
          _line('2026-11-20', -77701, 'RECENT'),
          _line('2026-10-14', -77702, 'VIEUX'),
        ],
      };
    },
    overrides: overrides(),
  );

  testApp(
    'transactions the bank does not give are not blamed on the code',
    _phone,
    (tester) async {
      await openBank(tester);
      await tapOn(tester, find.text(l10n.bankAddBank).first);
      await tapOn(tester, find.text('Banque Populaire'));
      await tapOn(tester, find.text(l10n.commonContinue));
      await tapOn(tester, find.text('Continuer vers Banque Populaire'));
      await tester.enterText(
        find.byType(TextField),
        '$testRedirect?code=code-ok&state=${api.lastState}',
      );
      await tapOn(tester, find.text(l10n.bankFinished));
      // A history that cannot be read says nothing.
      expect(find.text(l10n.bankHistoryLoading), findsNothing);
      expect(find.text(l10n.bankHistoryNone), findsNothing);
      api.fail = BankProblem.rejected;
      await tapOn(tester, find.text(l10n.bankConnectAccounts(2)));
      expect(find.text(l10n.bankMapRejected), findsOneWidget);
      expect(find.text(l10n.bankFlowRejected), findsNothing);
      expect((await load(tester)).bankConnections, isEmpty);

      api.fail = null;
      await tapOn(tester, find.text(l10n.bankConnectAccounts(2)));
      expect(find.text(l10n.bankConnected('Banque Populaire')), findsOneWidget);
    },
    prepare: (r) async {
      repo = r;
      await testDevice.saveBankApp(testBankApp);
      api.historyFail = BankProblem.unreachable;
    },
    overrides: overrides(),
  );

  testApp(
    'an imported account is proposed for the bank account of its balance',
    _phone,
    (tester) async {
      await openBank(tester);
      await tapOn(tester, find.text(l10n.bankAddBank).first);
      await tapOn(tester, find.text('Banque Populaire'));
      await tapOn(tester, find.text(l10n.commonContinue));
      await tapOn(tester, find.text('Continuer vers Banque Populaire'));
      await tester.enterText(
        find.byType(TextField),
        '$testRedirect?code=code-ok&state=${api.lastState}',
      );
      await tapOn(tester, find.text(l10n.bankFinished));
      expect(find.text(l10n.bankExisting('Mes économies')), findsOneWidget);
      // Its opening balance holds what came before the 10th.
      expect(
        find.text(l10n.bankSince(dayMonthYear(parseDay('2026-12-10')))),
        findsOneWidget,
      );
    },
    prepare: (r) async {
      repo = r;
      await testDevice.saveBankApp(testBankApp);
      await r.createAccount(
        'Mes économies',
        kind: 'cash',
        balance: 450000,
        today: DateTime(2026, 12, 10),
      );
      api.balances = {'uid-livret': 450000};
    },
    overrides: overrides(),
  );

  testApp(
    'a consent close to its end is renewed, keeping the links',
    _desktop,
    (tester) async {
      await tapOn(tester, find.text(l10n.commonBankSync).first);
      expect(find.text(BankLabels.status(BankStatus.renewSoon)), findsWidgets);
      expect(
        find.text(
          '12${l10n.bankDaysLeft(12, 12, bankRenewNotice)}',
          findRichText: true,
        ),
        findsOneWidget,
      );

      await tapOn(tester, find.text(l10n.bankRenew));
      expect(find.text(l10n.bankConsentTitle), findsOneWidget);
      expect(find.text('Étape 2 sur 4'), findsOneWidget);
      await tapOn(tester, find.text('Continuer vers Banque Populaire'));
      await tester.enterText(
        find.byType(TextField),
        '$testRedirect?code=code-ok&state=${api.lastState}',
      );
      await tapOn(tester, find.text(l10n.bankFinished));
      expect(find.text(l10n.bankExisting('Compte courant')), findsOneWidget);
      // The account linked before keeps its first day; the other starts at
      // the beginning of the month.
      Finder inFlow(String text) =>
          find.descendant(of: find.byType(BankFlow), matching: find.text(text));
      expect(
        inFlow(l10n.bankSince(dayMonthYear(parseDay('2026-11-15')))),
        findsOneWidget,
      );
      expect(
        inFlow(l10n.bankSince(dayMonthYear(parseDay('2026-12-01')))),
        findsOneWidget,
      );

      await tapOn(
        tester,
        find.bySemanticsLabel(
          l10n.flowSelect(
            l10n.bankDestination('Livret Bleu'),
            l10n.bankNewAccount,
          ),
        ),
      );
      await tapOn(tester, find.text(l10n.bankSkip));
      await tapOn(tester, find.text(l10n.bankConnectAccounts(1)));
      expect(find.text(l10n.bankRenewed('Banque Populaire')), findsOneWidget);
      await tapOn(tester, find.text(l10n.commonClose));

      final data = await load(tester);
      expect(data.bankConnections.single.sessionId, 'session-1');
      expect(data.bankLinks.where((l) => !l.deleted).length, 1);
      expect(find.text(BankLabels.status(BankStatus.connected)), findsWidgets);
    },
    platform: TargetPlatform.linux,
    prepare: (r) async {
      repo = r;
      await _connected(
        r,
        validUntil: DateTime.utc(2027, 1, 1),
        since: '2026-11-15',
      );
    },
    overrides: overrides(),
  );

  testApp(
    'an expired consent pauses the sync',
    _phone,
    (tester) async {
      await openBank(tester);
      expect(find.text(BankLabels.status(BankStatus.expired)), findsOneWidget);
      expect(find.text(l10n.bankExpiredText), findsOneWidget);
      expect(
        find.text(l10n.bankEndedOn(longDate(DateTime(2026, 12, 10)))),
        findsOneWidget,
      );
      api.calls.clear();
      await tapOn(tester, find.text(l10n.commonSync));
      expect(api.calls, isEmpty);
    },
    prepare: (r) async {
      repo = r;
      await _connected(r, validUntil: DateTime.utc(2026, 12, 10, 12));
    },
    overrides: overrides(),
  );

  testApp(
    'connecting a bank is offered where accounts are added',
    _phone,
    (tester) async {
      await tapOn(tester, find.text('Comptes'));
      await tapOn(tester, find.bySemanticsLabel('Ajouter un compte'));
      await tapOn(tester, find.text(l10n.commonConnectBank));
      expect(find.text(l10n.bankPickTitle), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel(l10n.commonClose));
      expect(find.text(l10n.bankNoConnection), findsOneWidget);
    },
    prepare: (r) async {
      repo = r;
      await testDevice.saveBankApp(testBankApp);
    },
    overrides: overrides(),
  );

  testApp(
    'with nothing left to review, the register leads to bank sync',
    _phone,
    (tester) async {
      await tapOn(tester, find.text('Comptes'));
      expect(find.textContaining(RegExp('^Synchronisé|^Jamais')), findsOne);
      await tapOn(tester, find.text('Compte courant'));
      expect(find.text('Banque Populaire · Compte courant'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^À valider')), findsNothing);
      await tapOn(tester, find.bySemanticsLabel('Retour aux comptes'));
      await tapOn(tester, find.text('À valider'));
      expect(find.text('Tout est validé'), findsOneWidget);
      expect(
        find.textContaining('Aucune opération en attente.'),
        findsOneWidget,
      );
      await tapOn(tester, find.text(l10n.commonBankSync));
      expect(find.text('Banque Populaire'), findsWidgets);
      expect(find.text(l10n.bankDisconnect), findsOneWidget);
    },
    seed: false,
    prepare: (r) async {
      repo = r;
      final courant = await r.createAccount('Compte courant', kind: 'cash');
      await r.saveTransaction(
        TransactionInput(
          accountId: courant,
          date: '2026-12-18',
          amount: -480,
          payee: 'Boulangerie',
        ),
      );
      await _connected(r);
    },
    overrides: overrides(),
  );

  /// A bank connected on another device, whose key stayed there.
  Future<void> fromElsewhere(BudgetRepository r) async {
    repo = r;
    await r.connectBank(
      bank: const BankInfo(name: 'Banque Populaire', country: 'FR'),
      session: BankSession(
        id: 'session-0',
        validUntil: DateTime.utc(2027, 6, 18),
        accounts: testAccounts,
      ),
      plans: const [],
      today: DateTime(2026, 12, 20),
    );
  }

  testApp(
    'a bank that came without its key is told once, then on its screen',
    _phone,
    (tester) async {
      expect(find.text(l10n.bankKeyMissingTitle), findsOneWidget);
      expect(
        find.text(l10n.bankKeyMissingText('Banque Populaire')),
        findsOneWidget,
      );
      await tapOn(tester, find.text(l10n.commonLater));
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(find.text(l10n.bankKeyMissingTitle), findsNothing);

      await tapOn(tester, find.text('Plus'));
      expect(find.text(l10n.bankKeyMissingHere), findsOneWidget);
      await tapOn(tester, find.text(l10n.commonBankSync));
      expect(find.text(l10n.bankKeyMissing), findsWidgets);
      expect(find.text(l10n.bankKeyMissingNote), findsOneWidget);
      await tapOn(tester, find.text(l10n.bankKeyAdd));
      expect(find.text(l10n.bankAppIntro), findsOneWidget);

      await tester.runAsync(() => testDevice.saveBankApp(testBankApp));
      await settle(tester);
      await tapOn(tester, find.bySemanticsLabel(l10n.commonBack));
      expect(find.text(l10n.bankKeyMissing), findsNothing);
      expect(api.calls, isEmpty);
    },
    prepare: fromElsewhere,
    overrides: overrides(),
  );

  testApp(
    'the key a bank came without is filled in from the notice',
    _desktop,
    (tester) async {
      await tapOn(tester, find.text(l10n.bankKeyAdd));
      expect(find.text(l10n.bankAppIntro), findsOneWidget);
    },
    prepare: fromElsewhere,
    overrides: overrides(),
  );

  testApp(
    'a key removed from this device is not announced as missing',
    _phone,
    (tester) async {
      expect(find.text(l10n.bankKeyMissingTitle), findsNothing);
    },
    prepare: (r) async {
      await _connected(r);
      await testDevice.saveBankApp(const BankAppSettings());
    },
    overrides: overrides(),
  );

  testApp(
    'the browser coming back to this device finishes the consent',
    _phone,
    (tester) async {
      await openBank(tester);
      await tapOn(tester, find.text(l10n.bankAddBank).first);
      await tapOn(tester, find.text('Banque Populaire'));
      await tapOn(tester, find.text(l10n.commonContinue));
      await tapOn(tester, find.text('Continuer vers Banque Populaire'));
      expect(api.lastRedirect, bankReturnRelay);
      expect(waited, [(Uri.parse(bankReturnRelay), api.lastState)]);
      expect(find.textContaining(l10n.bankReturnAlone), findsOneWidget);

      // Given up, then started again: a new wait.
      await tapOn(tester, find.text(l10n.commonCancel));
      expect(backs.single.closed, isTrue);
      await tapOn(tester, find.text('Continuer vers Banque Populaire'));
      expect(backs.length, 2);

      backs.last.comeBack(
        Uri.parse('/bank?code=code-ok&state=${api.lastState}'),
      );
      await settle(tester);
      expect(find.text(l10n.bankMapTitle), findsOneWidget);
      expect(backs.last.closed, isTrue);
    },
    prepare: (r) => testDevice.saveBankApp(
      BankAppSettings(id: testBankApp.id, pem: testPem, keyName: 'pecule.pem'),
    ),
    overrides: [
      ...overrides(),
      bankReturnProvider.overrideWithValue((redirect, {required state}) async {
        waited.add((redirect, state));
        backs.add(FakeBankReturn());
        return backs.last;
      }),
    ],
  );

  testApp(
    'connecting before the application is set opens the application',
    _phone,
    (tester) async {
      await tapOn(tester, find.text('Comptes'));
      await tapOn(tester, find.bySemanticsLabel('Ajouter un compte'));
      await tapOn(tester, find.text(l10n.commonConnectBank));
      expect(find.text(l10n.bankAppIntro), findsOneWidget);
      expect(find.text(l10n.bankPickTitle), findsNothing);
      expect(api.calls, isEmpty);
    },
    overrides: overrides(),
  );

  /// The consent of `session-0`, left by a budget deleted.
  Future<void> kept(BudgetRepository r) async {
    repo = r;
    await testDevice.saveBankApp(testBankApp);
    await testDevice.keepBankConsents([
      BankConsent(
        sessionId: 'session-0',
        bank: api.bankList.first,
        validUntil: api.validUntil,
      ),
      BankConsent(
        sessionId: 'expired',
        bank: api.bankList.last,
        validUntil: DateTime.utc(2026, 12, 19),
      ),
    ]);
  }

  testApp(
    'the consent of a deleted budget is taken up without the bank',
    _phone,
    (tester) async {
      await tapOn(tester, find.text('Comptes'));
      await tapOn(tester, find.bySemanticsLabel('Ajouter un compte'));
      await tapOn(tester, find.text(l10n.commonConnectBank));
      expect(find.text(l10n.bankPickTitle), findsNothing);
      expect(find.text('Revolut'), findsNothing);
      await tapOn(tester, find.text(l10n.bankKeptResume));
      expect(find.text(l10n.bankMapTitle), findsOneWidget);
      await tapOn(tester, find.text(l10n.bankConnectAccounts(2)));
      expect(find.text(l10n.bankConnected('Banque Populaire')), findsOne);
      expect(opened, isEmpty);
      expect(api.calls, contains('resume session-0'));
      final connection = (await load(tester)).bankConnections.single;
      expect(connection.sessionId, 'session-0');

      await tapOn(tester, find.text(l10n.commonClose));
      expect(find.text(l10n.bankKeptResume), findsNothing);
    },
    prepare: kept,
    overrides: overrides(),
  );

  testApp(
    'a consent the bank no longer honours is asked for again',
    _desktop,
    (tester) async {
      api.honours = false;
      await tapOn(tester, find.text(l10n.commonBankSync).first);
      await tapOn(tester, find.text(l10n.bankKeptResume));
      expect(find.text(l10n.bankKeptLapsed('Banque Populaire')), findsOne);
      expect(find.text('Continuer vers Banque Populaire'), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel(l10n.commonClose).last);
      expect(find.text(l10n.bankKeptResume), findsNothing);
    },
    prepare: kept,
    overrides: overrides(),
  );

  testApp(
    'a consent kept is withdrawn at the bank, or stays when it cannot be',
    _phone,
    (tester) async {
      await openBank(tester);
      Future<void> withdraw() async {
        await tapOn(tester, find.text(l10n.bankKeptWithdraw));
        await tapOn(tester, find.text(l10n.bankKeptWithdraw).last);
      }

      api.fail = BankProblem.unreachable;
      await withdraw();
      expect(find.text(l10n.bankTestUnreachable), findsOneWidget);
      expect(find.text(l10n.bankKeptResume), findsOneWidget);

      api.fail = null;
      await withdraw();
      expect(api.calls.last, 'close session-0');
      expect(find.text(l10n.bankKeptResume), findsNothing);
    },
    prepare: kept,
    overrides: overrides(),
  );

  for (final (name, size) in [
    ('a 320 px wide phone', const Size(320, 640)),
    ('a 600 px wide rail', const Size(600, 900)),
  ]) {
    testApp(
      'every bank state fits $name',
      size,
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await settle(tester);
        if (size.width < 600) {
          await openBank(tester);
        } else {
          await tapOn(tester, find.text('Banque'));
        }
        Future<void> scrollDown() async {
          for (var i = 0; i < 4; i++) {
            await tester.drag(
              find.byType(Scrollable).last,
              const Offset(0, -500),
            );
            await settle(tester);
          }
        }

        await scrollDown();
        await tapOn(tester, find.text(l10n.bankAppTitle).first);
        await scrollDown();
        await tapOn(tester, find.bySemanticsLabel(l10n.commonBack));

        api.balances = {'uid-courant': 247237, 'uid-livret': 450000};
        await tapOn(tester, find.text(l10n.bankAddBank).first);
        await tapOn(tester, find.text('Banque Populaire').last);
        await tapOn(tester, find.text(l10n.commonContinue));
        await scrollDown();
        await tapOn(tester, find.text('Continuer vers Banque Populaire'));
        await tester.enterText(
          find.byType(TextField),
          '$testRedirect?code=code-ok&state=${api.lastState}',
        );
        await settle(tester);
        await tapOn(tester, find.text(l10n.bankFinished));
        expect(find.text(l10n.bankMapTitle), findsOneWidget);
        await scrollDown();
        await tapOn(tester, find.text(l10n.bankConnectAccounts(2)));
        expect(find.text(l10n.bankConnected('Banque Populaire')), findsOne);
      },
      prepare: (r) async {
        repo = r;
        await _connected(r);
      },
      overrides: overrides(),
    );
  }
}
