import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/app/providers.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/main.dart';
import 'package:pecule/ui/accounts/register_rows.dart';
import 'package:pecule/ui/labels.dart';
import 'package:pecule/ui/widgets.dart';

import 'harness.dart';

const _tallPhone = Size(390, 1600);
const _tablet = Size(1024, 800);
const _desktop = Size(1280, 1000);

Future<void> _openAccount(WidgetTester tester, String name) async {
  await tapOn(tester, find.text('Comptes'));
  await tapOn(tester, find.text(name).first);
}

Finder _field(String hint) => find.widgetWithText(TextField, hint);

Future<int> _balance(WidgetTester tester, String account) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(PeculeApp)),
  );
  final data = (await tester.runAsync(
    () async => (await container.read(repositoryProvider.future)).load(),
  ))!;
  final id = data.accounts.singleWhere((a) => a.name == account).id;
  return data.transactions
      .where((t) => !t.deleted && t.accountId == id)
      .fold<int>(0, (sum, t) => sum + t.amount);
}

void main() {
  testApp(
    'a 1000 px tablet keeps the toolbar in its width',
    const Size(1000, 800),
    (tester) async {
      await tapOn(tester, find.text('Comptes'));
      await tapOn(tester, find.text('Ouvrir les opérations'));
      expect(find.text('Importer un fichier'), findsOneWidget);
      expect(find.text('4 à valider'), findsOneWidget);
      expect(find.text('Pointé'.toUpperCase()), findsOneWidget);
    },
  );

  testApp('a narrow tablet shows the tools as icons', const Size(820, 1180), (
    tester,
  ) async {
    await tapOn(tester, find.text('Comptes'));
    await tapOn(tester, find.text('Ouvrir les opérations'));
    expect(find.text('Nouvelle opération'), findsOneWidget);
    expect(find.text('Importer un fichier'), findsNothing);
    expect(find.bySemanticsLabel('Importer un fichier'), findsOneWidget);
    expect(find.bySemanticsLabel('Rapprocher'), findsOneWidget);
    expect(find.bySemanticsLabel('4 à valider'), findsOneWidget);

    await tapOn(tester, find.bySemanticsLabel('4 à valider'));
    expect(find.bySemanticsLabel('4 à valider'), findsNothing);
  });

  testApp(
    'the menu of a row duplicates, marks, points and deletes',
    _tallPhone,
    (tester) async {
      await _openAccount(tester, 'Compte courant');
      expect(find.text('Compte manuel · Jamais rapproché'), findsOneWidget);
      expect(find.bySemanticsLabel('Marquées, 1'), findsNothing);

      await tapOn(tester, find.bySemanticsLabel('Actions pour EDF'));
      await tapOn(tester, find.text('Ajouter un marqueur'));
      await scrollToTop(tester);
      expect(find.bySemanticsLabel('Marquées, 1'), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel('Marquées, 1'));
      expect(find.text('EDF'), findsOneWidget);
      expect(find.text('Free'), findsNothing);
      await tapOn(tester, find.text('Toutes'));

      await tapOn(tester, find.bySemanticsLabel('Actions pour EDF'));
      await tapOn(tester, find.text('Dupliquer'));
      expect(find.text('EDF'), findsNWidgets(2));

      await tapOn(tester, find.bySemanticsLabel('Actions pour EDF').first);
      await tapOn(tester, find.text('Pointer'));
      expect(find.bySemanticsLabel('Dépointer EDF'), findsOneWidget);

      await tapOn(tester, find.bySemanticsLabel('Actions pour EDF').first);
      await tapOn(tester, find.text('Supprimer'));
      expect(find.text('EDF'), findsOneWidget);
      expect(find.bySemanticsLabel('Dépointer EDF'), findsNothing);
    },
  );

  var opening = 0;
  testApp(
    'reconciling locks what is pointed, and can be taken back',
    _tallPhone,
    (tester) async {
      await _openAccount(tester, 'Compte courant');
      await tapOn(tester, find.bySemanticsLabel('Pointer EDF'));
      await tapOn(tester, find.bySemanticsLabel('Pointer Free'));
      await scrollToTop(tester);

      await tapOn(tester, find.text('Rapprocher'));
      expect(find.text('Rapprocher Compte courant'), findsOneWidget);
      expect(find.text(formatCents(opening - 6130 - 2999)), findsWidgets);
      await tapOn(tester, find.text('Oui, c’est le même'));
      expect(find.text('Compte rapproché'), findsOneWidget);
      // The opening balance with them.
      expect(find.textContaining('3 opérations verrouillées'), findsOneWidget);

      await tapOn(tester, find.text('Annuler le rapprochement'));
      expect(find.text('Oui, c’est le même'), findsOneWidget);
      await tapOn(tester, find.text('Oui, c’est le même'));
      await tapOn(tester, find.text('Terminer'));
      expect(
        find.bySemanticsLabel('EDF rapprochée, verrouillée'),
        findsOneWidget,
      );
      await scrollToTop(tester);
      expect(
        find.text('Compte manuel · Rapproché aujourd’hui'),
        findsOneWidget,
      );

      await tapOn(tester, find.bySemanticsLabel('EDF rapprochée, verrouillée'));
      expect(
        find.bySemanticsLabel('EDF rapprochée, verrouillée'),
        findsOneWidget,
      );
      await tapOn(tester, find.bySemanticsLabel('Actions pour EDF'));
      expect(find.text('Dépointer'), findsNothing);
      expect(find.text('Pointer'), findsNothing);
    },
    prepare: (repo) async => opening = await demoOpening(repo),
  );

  testApp('a gap with the bank is closed by an adjustment', _tallPhone, (
    tester,
  ) async {
    await _openAccount(tester, 'Visa Premier');
    await tapOn(tester, find.text('Rapprocher'));
    await tapOn(tester, find.text('Non, il diffère'));
    expect(find.text('Écart\u00A0: à calculer'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '-12,50');
    await settle(tester);
    expect(
      find.text('Écart\u00A0: ${formatCents(-1250, plus: true)}'),
      findsOne,
    );
    await tapOn(tester, find.text('Créer l’ajustement'));
    expect(find.textContaining('1 opération verrouillée'), findsOneWidget);
    await tapOn(tester, find.text('Terminer'));
    expect(find.text('Ajustement de rapprochement'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Ajustement de rapprochement rapprochée, verrouillée',
      ),
      findsOneWidget,
    );
  });

  testApp(
    'the sidebar search opens all accounts, without what is only tracked',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text('Rechercher…'));
      expect(find.text('Tous les comptes'), findsNWidgets(2));
      expect(find.text('Tous les comptes du budget'), findsOneWidget);
      expect(find.text('Rapprocher'), findsNothing);
      expect(find.text('Le Petit Bistrot'), findsOneWidget);
      expect(find.text('La Table du Canal'), findsOneWidget);

      // The search has the focus: typing goes straight into it.
      tester.testTextInput.enterText('bistrot');
      await settle(tester);
      expect(find.text('Le Petit Bistrot'), findsOneWidget);
      expect(find.text('La Table du Canal'), findsNothing);
    },
  );

  testApp('a tablet opens the line selected beside the table', _tablet, (
    tester,
  ) async {
    await _openAccount(tester, 'Compte courant');
    await tapOn(tester, find.text('Ouvrir les opérations'));
    for (final column in ['Date', 'Tiers', 'Catégorie', 'Note', 'Montant']) {
      expect(find.text(column.toUpperCase()), findsOneWidget);
    }
    expect(find.bySemanticsLabel('Détail de l’opération'), findsNothing);

    await tapOn(tester, find.text('Free Mobile'));
    expect(find.bySemanticsLabel('Détail de l’opération'), findsOneWidget);
    expect(find.text('Importée de la banque'), findsOneWidget);
    expect(find.text('PRLV SEPA FREE MOBILE'), findsWidgets);

    await tapOn(tester, find.text('Marquer'));
    expect(find.text('Démarquer'), findsOneWidget);
    expect(find.bySemanticsLabel('Marquées, 1'), findsOneWidget);

    await tapOn(tester, find.bySemanticsLabel('Fermer le détail'));
    expect(find.bySemanticsLabel('Détail de l’opération'), findsNothing);
  });

  testApp(
    'a desktop edits an amount as it would be typed',
    const Size(1280, 2400),
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text('Compte courant').first);
      await tapOn(tester, find.text('ACME SAS'));
      // Without the narrow space of thousands, which the monospace font of
      // amounts would draw a digit wide.
      expect(_field('2950,00'), findsOneWidget);
    },
  );

  testApp(
    'a desktop edits a line in place and acts on the lines ticked',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text('Compte courant').first);
      expect(find.text('SORTIE'), findsOneWidget);
      expect(find.text('SOLDE'), findsNothing);
      final balance = find.text(
        formatCents(await _balance(tester, 'Compte courant')),
      );
      final shown = balance.evaluate().length;
      await tapOn(tester, find.text('Solde cumulé'));
      expect(find.text('SOLDE'), findsOneWidget);
      // The newest line ends where the account stands.
      expect(balance, findsNWidgets(shown + 1));

      await tapOn(tester, find.text('EDF'));
      expect(_field('EDF'), findsOneWidget);
      await tester.enterText(_field('EDF'), 'EDF Énergie');
      await settle(tester);
      await tapOn(tester, find.text('Enregistrer'));
      expect(find.text('EDF Énergie'), findsOneWidget);

      await tapOn(tester, find.bySemanticsLabel('Sélectionner Free'));
      await tapOn(tester, find.bySemanticsLabel('Sélectionner Biocoop'));
      expect(find.text('2 sélectionnées'), findsOneWidget);
      await tapOn(tester, find.text('Pointer'));
      expect(find.bySemanticsLabel('Dépointer Free'), findsOneWidget);
      expect(find.bySemanticsLabel('Dépointer Biocoop'), findsOneWidget);

      await tapOn(tester, find.text('Marquer'));
      expect(find.bySemanticsLabel('Marquées, 2'), findsOneWidget);

      await tapOn(tester, find.text('Supprimer'));
      expect(find.text('Free'), findsNothing);
      expect(find.text('Biocoop'), findsNothing);
      expect(find.text('2 sélectionnées'), findsNothing);
    },
  );

  testApp('the register lists a day in a stable order', _tallPhone, (
    tester,
  ) async {
    await _openAccount(tester, 'Livret A');
    expect(topToBottom(tester, sameDay), sameDay);
  }, prepare: enterSameDay);

  testApp(
    'an income without a category is edited in place with nothing chosen',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text('Compte courant').first);
      await tapOn(tester, find.text('Remboursement'));
      final cell = find.descendant(
        of: find.byType(InlineEditor),
        matching: find.bySemanticsLabel(RegisterLabels.category),
      );
      expect(
        find.descendant(
          of: find.byType(InlineEditor),
          matching: find.text(RegisterLabels.noCategory),
        ),
        findsOneWidget,
      );
      await tapOn(tester, cell);
      bool? toAssign() => tester
          .widget<Tappable>(
            find.ancestor(
              of: find.text(RegisterLabels.toAssign),
              matching: find.byType(Tappable),
            ),
          )
          .selected;
      expect(toAssign(), isFalse);

      await tapOn(tester, find.text(RegisterLabels.toAssign));
      expect(
        find.descendant(
          of: find.byType(InlineEditor),
          matching: find.text(RegisterLabels.inflow),
        ),
        findsOneWidget,
      );
      await tapOn(tester, cell);
      expect(toAssign(), isTrue);
    },
    prepare: (repo) async {
      final data = await repo.watch().first;
      final bank = data.accounts.singleWhere((a) => a.name == 'Compte courant');
      await repo.saveTransaction(
        TransactionInput(
          accountId: bank.id,
          date: '2026-12-19',
          amount: 4500,
          payee: 'Remboursement',
        ),
      );
    },
  );
}
