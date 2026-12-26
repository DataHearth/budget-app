import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/app/providers.dart';
import 'package:pecule/budget/loans.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/ui/accounts/account_widgets.dart';
import 'package:pecule/ui/panel.dart';

import 'harness.dart';

const _phone = Size(390, 844);
const _tallPhone = Size(390, 1400);
const _tablet = Size(1024, 800);
const _desktop = Size(1280, 800);

double _top(WidgetTester tester, String text) =>
    tester.getTopLeft(find.text(text)).dy;

void main() {
  var opening = 0;
  testApp(
    'an account starts cleared at its opening balance',
    _tablet,
    (tester) async {
      int? fact(String label) => tester
          .widget<FactRow>(
            find.byWidgetPredicate((w) => w is FactRow && w.label == label),
          )
          .amount;
      await tapOn(tester, find.text(l10n.commonAccounts).first);
      expect(find.text(l10n.accountsOpen), findsOneWidget);
      expect(fact(l10n.accountsCleared), opening, reason: 'the demo');

      await tapOn(tester, find.text('Livret Bleu'));
      expect(fact(l10n.accountsCleared), 100000 - 4250);
      expect(fact(l10n.commonUncleared), 0);
    },
    prepare: (repo) async {
      opening = await demoOpening(repo);
      final id = await repo.createAccount(
        'Livret Bleu',
        kind: 'cash',
        balance: 100000,
        today: DateTime(2026, 12, 20),
      );
      await repo.saveTransaction(
        TransactionInput(
          accountId: id,
          date: '2026-12-20',
          amount: -4250,
          payee: 'Boulangerie',
          cleared: true,
        ),
      );
    },
  );

  testApp(
    'an opening balance an earlier version left uncleared is cleared',
    _tablet,
    (tester) async {
      await tapOn(tester, find.text(l10n.commonAccounts).first);
      await tapOn(tester, find.text('Livret Bleu'));
      expect(
        tester
            .widget<FactRow>(
              find.byWidgetPredicate(
                (w) => w is FactRow && w.label == l10n.accountsCleared,
              ),
            )
            .amount,
        150025 - 4250,
      );
    },
    prepare: (repo) async {
      final id = await repo.createAccount(
        'Livret Bleu',
        kind: 'cash',
        balance: 150025,
        today: DateTime(2026, 12, 1),
      );
      final opening = (await repo.load()).transactions.singleWhere(
        (t) => t.accountId == id,
      );
      await repo.setCleared(opening, false);
      await repo.saveTransaction(
        TransactionInput(
          accountId: id,
          date: '2026-12-20',
          amount: -4250,
          payee: 'Boulangerie',
          cleared: true,
        ),
      );
    },
  );

  testApp(
    'the phone leads to what waits, what is planned and imports',
    _phone,
    (tester) async {
      await tapOn(tester, find.text('Comptes'));
      expect(find.text('5 lignes bancaires en attente'), findsOneWidget);
      expect(find.textContaining('Prochaine'), findsOneWidget);

      await tapOn(tester, find.text('Planifiées'));
      expect(find.bySemanticsLabel('Retour aux comptes'), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel('Retour aux comptes'));

      await tapOn(tester, find.text('Importer un fichier'));
      expect(find.text('Étape 1 sur 4 · Choisir le fichier'), findsOneWidget);
    },
  );

  testApp('a pinned account comes first, in the list and the sidebar', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.text('Comptes'));
    expect(_top(tester, 'Compte courant'), lessThan(_top(tester, 'Livret A')));
    expect(find.textContaining('Manuel'), findsWidgets);

    await tapOn(tester, find.bySemanticsLabel('Épingler Livret A'));
    expect(find.bySemanticsLabel('Désépingler Livret A'), findsOneWidget);
    expect(_top(tester, 'Livret A'), lessThan(_top(tester, 'Compte courant')));

    await tapOn(tester, find.bySemanticsLabel('Désépingler Livret A'));
    expect(_top(tester, 'Compte courant'), lessThan(_top(tester, 'Livret A')));
  });

  testApp('an account is renamed, never to nothing', _phone, (tester) async {
    await tapOn(tester, find.text('Comptes'));
    await tapOn(tester, find.text('Livret A'));
    await tapOn(tester, find.bySemanticsLabel('Gérer le compte'));
    await tapOn(tester, find.text('Renommer le compte'));

    final field = find.byType(TextField).last;
    await tester.enterText(field, '  ');
    await tapOn(tester, find.text('Enregistrer'));
    expect(find.text('Donnez un nom au compte.'), findsOneWidget);

    await tester.enterText(field, ' Vacances ');
    await tapOn(tester, find.text('Enregistrer'));
    expect(find.text('Renommer le compte'), findsNothing);
    expect(find.text('Vacances'), findsOneWidget);

    await tapOn(tester, find.bySemanticsLabel('Retour aux comptes'));
    expect(find.text('Vacances'), findsOneWidget);
    expect(find.text('Livret A'), findsNothing);
  });

  testApp(
    'an account at zero is closed, out of the lists, and reopened',
    _tallPhone,
    (tester) async {
      await tapOn(tester, find.text('Comptes'));
      await tapOn(tester, find.text('Compte courant'));
      await tapOn(tester, find.bySemanticsLabel('Gérer le compte'));
      expect(
        find.text('Ramenez son solde à zéro pour le clôturer.'),
        findsOneWidget,
      );
      await tapOn(tester, find.text('Clôturer le compte'));
      expect(find.text('Gérer le compte'), findsOneWidget);
      await tester.tapAt(const Offset(195, 40));
      await settle(tester);
      await tapOn(tester, find.bySemanticsLabel('Retour aux comptes'));

      await tapOn(tester, find.text('Livret A'));
      await tapOn(tester, find.bySemanticsLabel('Gérer le compte'));
      await tapOn(tester, find.text('Clôturer le compte'));
      expect(find.text('Livret A'), findsNothing);
      expect(find.text('Comptes clôturés'.toUpperCase()), findsOneWidget);
      expect(find.text('Rouvrir'), findsNothing);

      await tapOn(tester, find.bySemanticsLabel('Nouvelle opération'));
      await tapOn(tester, find.text('Compte'));
      expect(find.text('Livret A'), findsNothing);
      await tapOn(tester, find.text('Visa Premier').last);
      await tapOn(tester, find.bySemanticsLabel('Annuler'));

      await tapOn(tester, find.text('Comptes clôturés'.toUpperCase()));
      expect(find.textContaining('Clôturé en décembre 2026'), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel('Rouvrir Livret A'));
      expect(find.text('Livret A'), findsOneWidget);
      expect(find.text('Comptes clôturés'.toUpperCase()), findsNothing);
    },
  );

  testApp('a tablet previews the account selected beside the list', _tablet, (
    tester,
  ) async {
    await tapOn(tester, find.text('Comptes'));
    expect(find.bySemanticsLabel('Compte sélectionné'), findsOneWidget);
    expect(find.text('Ouvrir les opérations'), findsOneWidget);
    expect(find.text('Dernières opérations'.toUpperCase()), findsOneWidget);
    expect(find.text('La Table du Canal'), findsOneWidget);

    await tapOn(tester, find.text('Livret A'));
    expect(find.text('Aucune opération pour l’instant.'), findsOneWidget);
    expect(find.text('La Table du Canal'), findsNothing);

    await tapOn(tester, find.text('PEA'));
    expect(find.text('Non, suivi seulement'), findsOneWidget);
    expect(find.text('Importer'), findsNothing);

    await tapOn(tester, find.text('Visa Premier'));
    await tapOn(tester, find.text('Vérifier'));
    expect(find.text('Vérifier le solde de Visa Premier'), findsOneWidget);
    expect(find.text('Oui, c’est le même'), findsOneWidget);
    await tapOn(tester, find.text('Annuler et revenir aux opérations'));
    expect(find.text('Steam'), findsOneWidget);
    expect(find.text('Ouvrir les opérations'), findsNothing);

    await tapOn(tester, find.bySemanticsLabel('Retour aux comptes'));
    await tapOn(tester, find.text('Ouvrir les opérations'));
    expect(find.text('Nouvelle opération'), findsOneWidget);
    expect(find.text('La Table du Canal'), findsOneWidget);
  });

  for (final size in const [Size(820, 1180), Size(768, 1024)]) {
    testApp('a narrow tablet keeps the header in its width', size, (
      tester,
    ) async {
      await tapOn(tester, find.text('Comptes'));
      expect(find.bySemanticsLabel(RegExp('^Annuler')), findsOneWidget);
      // The buttons keep their names for screen readers and tooltips.
      expect(find.text('Importer un fichier'), findsNothing);
      expect(find.bySemanticsLabel('Importer un fichier'), findsOneWidget);
      expect(find.bySemanticsLabel('Ajouter un compte'), findsOneWidget);
      expect(find.text('Dettes'.toUpperCase()), findsOneWidget);
      expect(find.bySemanticsLabel('Compte sélectionné'), findsOneWidget);
    });
  }

  testApp(
    'a tablet too narrow for the preview opens the account instead',
    const Size(600, 960),
    (tester) async {
      await tapOn(tester, find.text('Comptes'));
      expect(find.bySemanticsLabel(RegExp('^Annuler')), findsOneWidget);
      expect(find.text('Patrimoine net'.toUpperCase()), findsOneWidget);
      expect(find.text('Dettes'.toUpperCase()), findsNothing);
      expect(find.bySemanticsLabel('Compte sélectionné'), findsNothing);

      await tapOn(tester, find.text('Compte courant'));
      expect(find.bySemanticsLabel('Vérifier le solde'), findsOneWidget);
      expect(find.text('Ouvrir les opérations'), findsNothing);
    },
  );

  testApp(
    'a desktop lists each family as a table, opened with a double click',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text('Tous les comptes'));
      for (final column in ['Compte', 'Type', 'Synchro', 'Vérifié']) {
        expect(find.text(column.toUpperCase()), findsOneWidget);
      }
      expect(find.text('Jamais'), findsNWidgets(5));
      expect(find.bySemanticsLabel('Compte sélectionné'), findsOneWidget);

      await tapOn(tester, find.text('Visa Premier').last);
      expect(find.text('Steam'), findsOneWidget);
      // Reaching the account scrolled the sidebar past its top.
      await scrollToTop(tester);
      expect(find.text('Nouvelle opération').hitTestable(), findsOneWidget);

      final row = find.text('Livret A').last;
      await tester.tap(row);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(row);
      await settle(tester);
      expect(find.text('Vérifier le solde'), findsOneWidget);
      expect(find.text('Aucune opération pour l’instant.'), findsOneWidget);
      expect(find.text(formatCents(0)), findsWidgets);

      await tapOn(tester, find.bySemanticsLabel('Gérer le compte'));
      await tapOn(tester, find.text('Clôturer le compte'));
      expect(find.text('1 compte clôturé masqué'), findsOneWidget);
      expect(find.text('Livret A'), findsNothing);
      await tapOn(tester, find.text('Afficher'));
      expect(find.text('Livret A'), findsOneWidget);
      expect(find.text('Masquer'), findsOneWidget);
    },
  );

  testApp('a loan is given a rate, an insurance and a reduction', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.text('Comptes'));
    await tapOn(tester, find.bySemanticsLabel('Ajouter un compte').first);
    await tapOn(tester, find.text('Compte manuel'));
    Finder field(String label) => find.descendant(
      of: find.widgetWithText(LabeledField, label),
      matching: find.byType(TextField),
    );
    expect(field(l10n.accountsLoanRate), findsNothing);
    await tester.enterText(field(l10n.commonName), 'Moto');
    await tapOn(tester, find.text('Prêt'));
    await tester.enterText(field(l10n.accountsBalanceToday), '10000');
    await tester.enterText(field(l10n.accountsLoanRate), 'beaucoup');
    await tapOn(tester, find.text('Créer le compte'));
    expect(find.text(l10n.accountsLoanRateInvalid), findsOneWidget);
    await tester.enterText(field(l10n.accountsLoanRate), '5,9');
    await tester.enterText(field(l10n.accountsLoanInsurance), '17,40');
    await tapOn(tester, find.text('Créer le compte'));

    await tester.scrollUntilVisible(
      find.text('Moto'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tapOn(tester, find.text('Moto'));
    expect(find.text(interestPayee), findsNothing);
    final container = ProviderScope.containerOf(
      tester.element(find.text('Moto').first),
    );
    await tester.runAsync(() async {
      final repo = await container.read(repositoryProvider.future);
      final data = await repo.load();
      await repo.saveTransaction(
        TransactionInput(
          accountId: data.accounts.singleWhere((a) => a.name == 'Moto').id,
          date: '2026-12-20',
          amount: 50000,
          payee: 'Mensualité',
        ),
      );
    });
    await settle(tester);
    // 5.9 % a year of 10 000,00, taken out with no launch in between.
    expect(find.text(interestPayee), findsOneWidget);
    expect(find.textContaining(formatCents(4917)), findsWidgets);
    expect(find.text(insurancePayee), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel('Gérer le compte'));
    await tapOn(tester, find.text(l10n.accountsLoanTerms));
    expect(find.text('5,9'), findsOneWidget);
    expect(find.text('17,40'), findsOneWidget);
    await tester.enterText(field(l10n.accountsLoanOther), '-2');
    await tapOn(tester, find.text('Enregistrer'));
    await tapOn(tester, find.bySemanticsLabel('Gérer le compte'));
    await tapOn(tester, find.text(l10n.accountsLoanTerms));
    expect(find.text('5,9'), findsOneWidget);
    expect(find.textContaining('2,00'), findsWidgets);
  });

  testApp('the manual step of a new account goes back to the choice', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.text('Comptes'));
    await tapOn(tester, find.bySemanticsLabel('Ajouter un compte').first);
    await tapOn(tester, find.text('Compte manuel'));
    expect(find.text('Compte manuel'), findsOneWidget);
    expect(find.text('Créer le compte'), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel('Retour'));
    expect(find.text('Connecter une banque'), findsOneWidget);
  });

  testApp(
    'the note of a new account keeps its gap above the buttons',
    const Size(412, 915),
    (tester) async {
      await tapOn(tester, find.text('Comptes'));
      await tapOn(tester, find.bySemanticsLabel('Ajouter un compte').first);
      await tapOn(tester, find.text('Compte manuel'));
      double buttonsTop() => tester
          .getRect(find.widgetWithText(SecondaryButton, l10n.commonCancel))
          .top;
      expect(
        buttonsTop() - tester.getRect(find.text(l10n.accountsCashHint)).bottom,
        greaterThanOrEqualTo(16),
      );

      // A tall keyboard leaves the form to scroll above the buttons.
      tester.view.viewInsets = const FakeViewPadding(bottom: 440);
      addTearDown(tester.view.resetViewInsets);
      await settle(tester);
      final form = find
          .descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(Scrollable),
          )
          .first;
      expect(
        buttonsTop() - tester.getRect(form).bottom,
        greaterThanOrEqualTo(16),
      );
    },
  );

  testApp(
    'a narrow tablet with a larger text keeps the dates on one line',
    const Size(768, 1024),
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tapOn(tester, find.text('Comptes').last);
      final preview = find.bySemanticsLabel('Compte sélectionné');
      Finder inPreview(String text) =>
          find.descendant(of: preview, matching: find.text(text));
      await tester.scrollUntilVisible(
        inPreview('Free Mobile'),
        200,
        scrollable: find
            .descendant(of: preview, matching: find.byType(Scrollable))
            .first,
      );
      await settle(tester);
      expect(
        tester.getSize(inPreview('15 déc.').first).height,
        tester.getSize(inPreview('Free Mobile')).height,
        reason: 'the date takes one line, as the payee beside it',
      );
      final date = tester.renderObject<RenderParagraph>(
        inPreview('15 déc.').first,
      );
      expect(
        date.size.width,
        greaterThanOrEqualTo(date.getMaxIntrinsicWidth(double.infinity)),
        reason: 'the date is whole, not cut at its column',
      );
    },
  );

  testApp('the preview lists a day in a stable order', _tablet, (tester) async {
    await tapOn(tester, find.text('Comptes'));
    await tapOn(tester, find.text('Livret A'));
    expect(
      topToBottom(
        tester,
        sameDay,
        of: find.bySemanticsLabel('Compte sélectionné'),
      ),
      sameDay,
    );
  }, prepare: enterSameDay);
}
