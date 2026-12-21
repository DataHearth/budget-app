import 'dart:convert';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/app/bank_sync.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/import/bank_api.dart';
import 'package:pecule/import/bank_sync.dart';
import 'package:pecule/import/statement.dart';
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
  await repo.saveBankApp(testBankApp);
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
  late BudgetRepository repo;

  setUp(() {
    api = FakeBankApi();
    opened = [];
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
    await tapOn(tester, find.text(Prefs.bank));
  }

  testApp(
    'the application is set, tested, then a bank is connected',
    _phone,
    (tester) async {
      await openBank(tester);
      expect(find.text(BankLabels.notConfigured), findsOneWidget);

      await tapOn(tester, find.text(BankLabels.configure));
      expect(find.text(BankLabels.appIntro), findsOneWidget);
      expect(find.text(BankLabels.notSet), findsNWidgets(2));
      await tapOn(tester, find.text(BankLabels.test));
      expect(find.text(BankLabels.incomplete), findsOneWidget);
      expect(api.calls, isEmpty);

      await tapOn(
        tester,
        find.bySemanticsLabel('${BankLabels.fill} : ${BankLabels.appId}'),
      );
      await tester.enterText(_field(BankLabels.appIdHint), testBankApp.id);
      await tapOn(tester, find.text(BankLabels.save));
      expect(find.text(testBankApp.id), findsOneWidget);

      await tapOn(
        tester,
        find.bySemanticsLabel('${BankLabels.load} : ${BankLabels.key}'),
      );
      expect(find.text('pecule.pem'), findsOneWidget);
      expect(find.text(BankLabels.keyLoaded), findsOneWidget);

      await tapOn(
        tester,
        find.bySemanticsLabel('${BankLabels.fill} : ${BankLabels.redirect}'),
      );
      await tester.enterText(
        _field(BankLabels.redirectHint),
        'http://example.org/retour',
      );
      await tapOn(tester, find.text(BankLabels.save));
      expect(find.text(BankLabels.badRedirect), findsOneWidget);
      await tester.enterText(_field('http://example.org/retour'), testRedirect);
      await tapOn(tester, find.text(BankLabels.save));
      expect(find.text(testRedirect), findsOneWidget);

      api.application_ = const BankApplication(
        name: 'Pécule',
        environment: BankEnvironment.sandbox,
        redirectUrls: ['https://ailleurs.example/'],
        active: true,
      );
      await tapOn(tester, find.text(BankLabels.test));
      expect(find.text(BankLabels.testRedirect), findsOneWidget);
      api.application_ = const BankApplication(
        name: 'Pécule',
        environment: BankEnvironment.sandbox,
        redirectUrls: [testRedirect],
        active: true,
      );
      await tapOn(tester, find.text(BankLabels.test));
      expect(find.text(BankLabels.accepted), findsOneWidget);
      expect(find.text(BankLabels.sandbox), findsOneWidget);

      await tapOn(tester, find.bySemanticsLabel(BankLabels.back));
      expect(find.text(BankLabels.noConnection), findsOneWidget);
      expect(find.text('Bac à sable · clé chargée'), findsOneWidget);

      // The bank.
      api.balances = {'uid-livret': 450000};
      api.lines = {
        'uid-courant': [_line('2026-12-14', -2360, 'CB CARREFOUR 14/12')],
      };
      await tapOn(tester, find.text(BankLabels.addBank).first);
      expect(find.text(BankLabels.pickTitle), findsOneWidget);
      expect(find.text('Étape 1 sur 4'), findsOneWidget);
      expect(find.text('BNP Paribas'), findsOneWidget);
      await tester.enterText(_field(BankLabels.search), 'revo');
      await settle(tester);
      expect(find.text('BNP Paribas'), findsNothing);
      await tester.enterText(_field('revo'), 'zzz');
      await settle(tester);
      expect(find.text(BankLabels.noBanks), findsOneWidget);
      await tester.enterText(_field('zzz'), '');
      await settle(tester);
      await tapOn(tester, find.text('Banque Populaire'));
      await tapOn(tester, find.text(BankLabels.next));

      // The consent, given on the bank's site.
      expect(find.text(BankLabels.consentTitle), findsOneWidget);
      expect(find.text('Jusqu’à 180 jours, puis à renouveler'), findsOneWidget);
      await tapOn(tester, find.text('Continuer vers Banque Populaire'));
      expect(opened, [api.authUrl]);
      expect(api.lastRedirect, testRedirect);
      expect(
        api.lastValidUntil,
        DateTime(2026, 12, 20).add(const Duration(days: 180)),
      );
      expect(find.text(BankLabels.waitingHead), findsOneWidget);
      expect(find.text('${api.authUrl}'), findsOneWidget);

      final state = api.lastState!;
      await tester.enterText(
        _field(BankLabels.returnHint),
        '$testRedirect?code=code-ok&state=autre',
      );
      await tapOn(tester, find.text(BankLabels.finished));
      expect(find.text(BankLabels.returnForeign), findsOneWidget);
      await tester.enterText(
        find.byType(TextField),
        '$testRedirect?error=access_denied&error_description=Refus&'
        'state=$state',
      );
      await tapOn(tester, find.text(BankLabels.finished));
      expect(find.text(BankLabels.denied('Refus')), findsOneWidget);
      await tester.enterText(
        find.byType(TextField),
        '$testRedirect?code=expired&state=$state',
      );
      await tapOn(tester, find.text(BankLabels.finished));
      expect(
        find.text(BankLabels.flowProblem(BankProblem.rejected)),
        findsOneWidget,
      );
      await tester.enterText(
        find.byType(TextField),
        '$testRedirect?code=code-ok&state=$state',
      );
      await tapOn(tester, find.text(BankLabels.finished));

      // Where each account goes.
      expect(find.text(BankLabels.mapTitle), findsOneWidget);
      expect(
        find.text(BankLabels.shared('Banque Populaire', 2)),
        findsOneWidget,
      );
      expect(find.text(BankLabels.existing('Compte courant')), findsOneWidget);
      expect(find.text(BankLabels.newAccount), findsOneWidget);
      expect(find.text(formatCents(450000)), findsOneWidget);
      expect(find.text('FR76 •••• 4417 · Compte courant'), findsOneWidget);
      await tapOn(tester, find.text(BankLabels.connectAccounts(2)));

      expect(
        find.text(BankLabels.connected('Banque Populaire')),
        findsOneWidget,
      );
      expect(find.text(BankLabels.added(1)), findsWidgets);
      final data = await load(tester);
      final livret = data.accounts.singleWhere((a) => a.name == 'Livret Bleu');
      expect(accountBalances(data)[livret.id], 450000);
      expect(data.bankLinks.length, 2);

      await tapOn(tester, find.text(BankLabels.openReview));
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
      await tapOn(tester, find.text(Prefs.bank).first);
      expect(find.text(BankLabels.status(BankStatus.connected)), findsWidgets);
      expect(find.text('Synchronisée il y a 12\u00A0min'), findsOneWidget);
      expect(
        find.text(BankLabels.validUntil(DateTime(2027, 6, 18))),
        findsOneWidget,
      );
      expect(find.text(BankLabels.daysLeft(180, 180)), findsNothing);
      expect(find.text(BankLabels.expiryText), findsOneWidget);
      expect(find.text('FR76 •••• 4417'), findsOneWidget);
      expect(find.text(BankLabels.added(3)), findsOneWidget);

      // The frequencies share the width of their block equally.
      final centers = [
        for (final f in BankFrequency.values)
          tester.getCenter(find.text(BankLabels.frequencyName(f))),
      ];
      expect(centers.map((c) => c.dy).toSet().length, 1);
      expect(
        centers[1].dx - centers[0].dx,
        moreOrLessEquals(centers[2].dx - centers[1].dx, epsilon: 1),
      );

      await tapOn(tester, find.text(BankLabels.whatIfExpires));
      expect(find.text(BankLabels.expiryText), findsNothing);

      api.lines = {
        'uid-courant': [_line('2026-12-20', -480, 'BOULANGERIE')],
      };
      await tapOn(tester, find.text(BankLabels.sync));
      expect(find.text(BankLabels.added(1)), findsWidgets);
      await tapOn(tester, find.text(BankLabels.toReview).first);
      expect(find.textContaining('6 opérations en attente'), findsOneWidget);

      await tapOn(tester, find.text(Prefs.bank).first);
      api.fail = BankProblem.unreachable;
      await tapOn(tester, find.text(BankLabels.sync));
      expect(
        find.text(BankLabels.problem(BankProblem.unreachable)),
        findsWidgets,
      );
      expect(find.text(BankLabels.status(BankStatus.failing)), findsWidgets);
      api.fail = null;

      await tapOn(
        tester,
        find.text(BankLabels.frequencyName(BankFrequency.daily)),
      );
      expect((await load(tester)).bankConnections.single.frequency, 'daily');

      await tapOn(
        tester,
        find.bySemanticsLabel(BankLabels.importOf('Compte courant')),
      );
      expect((await load(tester)).bankLinks.single.enabled, isFalse);

      await tapOn(
        tester,
        find.bySemanticsLabel(
          BankLabels.sinceOf('Compte courant', '2026-12-01'),
        ),
      );
      await tapOn(tester, find.bySemanticsLabel('15 décembre 2026'));
      expect((await load(tester)).bankLinks.single.since, '2026-12-15');
      expect(find.text(BankLabels.since('2026-12-15')), findsOneWidget);

      await tapOn(tester, find.text(BankLabels.disconnect));
      expect(
        find.text(BankLabels.disconnectTitle('Banque Populaire')),
        findsOneWidget,
      );
      await tapOn(tester, find.text(BankLabels.disconnectConfirm));
      expect(api.calls.last, 'close session-0');
      expect(find.text(BankLabels.noConnection), findsOneWidget);

      await tapOn(
        tester,
        find.bySemanticsLabel('Annuler\u00A0: Déconnexion de Banque Populaire'),
      );
      expect(find.text(BankLabels.disconnect), findsOneWidget);
      expect((await load(tester)).bankConnections.single.deleted, isFalse);
      // The bank ended the consent: the connection waits for a renewal.
      expect(find.text(BankLabels.status(BankStatus.expired)), findsWidgets);
      expect(find.text(BankLabels.closedEntry), findsOneWidget);
    },
    platform: TargetPlatform.linux,
    prepare: (r) async {
      repo = r;
      await _connected(r);
    },
    overrides: overrides(),
  );

  testApp(
    'a consent close to its end is renewed, keeping the links',
    _desktop,
    (tester) async {
      await tapOn(tester, find.text(Prefs.bank).first);
      expect(find.text(BankLabels.status(BankStatus.renewSoon)), findsWidgets);
      expect(
        find.text('12${BankLabels.daysLeft(12, 12)}', findRichText: true),
        findsOneWidget,
      );

      await tapOn(tester, find.text(BankLabels.renew));
      expect(find.text(BankLabels.consentTitle), findsOneWidget);
      expect(find.text('Étape 2 sur 4'), findsOneWidget);
      await tapOn(tester, find.text('Continuer vers Banque Populaire'));
      await tester.enterText(
        find.byType(TextField),
        '$testRedirect?code=code-ok&state=${api.lastState}',
      );
      await tapOn(tester, find.text(BankLabels.finished));
      expect(find.text(BankLabels.existing('Compte courant')), findsOneWidget);
      // The account linked before keeps its first day; the other starts at
      // the beginning of the month.
      Finder inFlow(String text) =>
          find.descendant(of: find.byType(BankFlow), matching: find.text(text));
      expect(inFlow(BankLabels.since('2026-11-15')), findsOneWidget);
      expect(inFlow(BankLabels.since('2026-12-01')), findsOneWidget);

      await tapOn(
        tester,
        find.bySemanticsLabel(
          FlowLabels.select(
            BankLabels.destination('Livret Bleu'),
            BankLabels.newAccount,
          ),
        ),
      );
      await tapOn(tester, find.text(BankLabels.skip));
      await tapOn(tester, find.text(BankLabels.connectAccounts(1)));
      expect(find.text(BankLabels.renewed('Banque Populaire')), findsOneWidget);
      await tapOn(tester, find.text(BankLabels.close));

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
      expect(find.text(BankLabels.expiredText), findsOneWidget);
      expect(
        find.text(BankLabels.endedOn(DateTime(2026, 12, 10))),
        findsOneWidget,
      );
      api.calls.clear();
      await tapOn(tester, find.text(BankLabels.sync));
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
      await tapOn(tester, find.text(BankLabels.connectChoice));
      expect(find.text(BankLabels.pickTitle), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel(BankLabels.close));
      expect(find.text(BankLabels.noConnection), findsOneWidget);
    },
    prepare: (r) async {
      repo = r;
      await r.saveBankApp(testBankApp);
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
      await tapOn(tester, find.text(BankLabels.title));
      expect(find.text('Banque Populaire'), findsWidgets);
      expect(find.text(BankLabels.disconnect), findsOneWidget);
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

  testApp(
    'connecting before the application is set opens the application',
    _phone,
    (tester) async {
      await tapOn(tester, find.text('Comptes'));
      await tapOn(tester, find.bySemanticsLabel('Ajouter un compte'));
      await tapOn(tester, find.text(BankLabels.connectChoice));
      expect(find.text(BankLabels.appIntro), findsOneWidget);
      expect(find.text(BankLabels.pickTitle), findsNothing);
      expect(api.calls, isEmpty);
    },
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
        await tapOn(tester, find.text(BankLabels.appTitle).first);
        await scrollDown();
        await tapOn(tester, find.bySemanticsLabel(BankLabels.back));

        api.balances = {'uid-courant': 247237, 'uid-livret': 450000};
        await tapOn(tester, find.text(BankLabels.addBank).first);
        await tapOn(tester, find.text('Banque Populaire').last);
        await tapOn(tester, find.text(BankLabels.next));
        await scrollDown();
        await tapOn(tester, find.text('Continuer vers Banque Populaire'));
        await tester.enterText(
          find.byType(TextField),
          '$testRedirect?code=code-ok&state=${api.lastState}',
        );
        await settle(tester);
        await tapOn(tester, find.text(BankLabels.finished));
        expect(find.text(BankLabels.mapTitle), findsOneWidget);
        await scrollDown();
        await tapOn(tester, find.text(BankLabels.connectAccounts(2)));
        expect(find.text(BankLabels.connected('Banque Populaire')), findsOne);
      },
      prepare: (r) async {
        repo = r;
        await _connected(r);
      },
      overrides: overrides(),
    );
  }
}
