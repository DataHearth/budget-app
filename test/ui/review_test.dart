import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pecule/ui/widgets.dart';

import 'harness.dart';

const _phone = Size(390, 844);

/// A phone long enough to build a whole register at once: its list is lazy,
/// and what sits above the transactions would push some out of reach.
const _tallPhone = Size(390, 1600);
const _desktop = Size(1280, 824);

Finder _undo(String label) => find.byWidgetPredicate(
  (w) => w is Tooltip && (w.message ?? '').contains(label),
);

void main() {
  testApp('bank lines are approved, filed and merged from their row', _phone, (
    tester,
  ) async {
    expect(find.widgetWithText(CountBadge, '5'), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel('Opérations à valider'));
    expect(find.text('Tous les comptes'), findsOneWidget);
    expect(find.bySemanticsLabel('À valider, 5'), findsOneWidget);
    expect(find.text('EDF'), findsNothing);

    await tapOn(tester, find.text('Valider 3 prêtes'));
    expect(find.bySemanticsLabel('À valider, 2'), findsOneWidget);
    expect(find.textContaining('CB SNCF INTERNET PARIS'), findsOneWidget);
    expect(find.bySemanticsLabel('Valider SNCF Connect'), findsNothing);

    await tapOn(tester, find.bySemanticsLabel('Catégoriser SNCF Connect'));
    expect(find.text('Catégorie pour SNCF Connect'), findsOneWidget);
    await tapOn(tester, find.text('Transport et carburant'));
    await tapOn(tester, find.bySemanticsLabel('Valider SNCF Connect'));
    expect(find.bySemanticsLabel('À valider, 1'), findsOneWidget);

    expect(find.textContaining('Doublon possible'), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel('Fusionner Boulangerie'));
    expect(find.text('Tout est validé.'), findsOneWidget);

    await tapOn(tester, find.bySemanticsLabel('Retour aux comptes'));
    await tapOn(tester, find.text('Compte courant'));
    expect(find.text('Boulangerie'), findsOneWidget);
    expect(find.bySemanticsLabel('Dépointer Boulangerie'), findsOneWidget);
  });

  testApp('a suspected duplicate is flagged until both are kept', _tallPhone, (
    tester,
  ) async {
    await tapOn(tester, find.text('Comptes'));
    await tapOn(tester, find.text('Compte courant'));
    expect(find.text('Boulangerie'), findsNWidgets(2));
    expect(find.textContaining('Doublon possible'), findsOneWidget);
    expect(find.bySemanticsLabel('À valider, 4'), findsOneWidget);

    await tapOn(tester, find.bySemanticsLabel('Garder les deux Boulangerie'));
    await scrollToTop(tester);
    expect(find.bySemanticsLabel('À valider, 3'), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel('À valider, 3'));
    expect(find.text('Boulangerie'), findsNothing);
    await tapOn(tester, find.text('Toutes'));
    expect(find.text('Boulangerie'), findsNWidgets(2));
    expect(find.textContaining('Doublon possible'), findsNothing);
  });

  testApp('a rejected bank line comes back with undo', _tallPhone, (
    tester,
  ) async {
    await tapOn(tester, find.bySemanticsLabel('Opérations à valider'));
    await tapOn(tester, find.bySemanticsLabel('Rejeter SNCF Connect'));
    await scrollToTop(tester);
    expect(find.bySemanticsLabel('À valider, 4'), findsOneWidget);
    expect(find.text('SNCF Connect'), findsNothing);

    await tapOn(tester, _undo('Rejet de SNCF'));
    expect(find.bySemanticsLabel('À valider, 5'), findsOneWidget);
  });

  testApp(
    'all accounts list every transaction, narrowed by filters',
    _desktop,
    (tester) async {
      await tapOn(tester, find.bySemanticsLabel(RegExp('^À valider, 5')));
      expect(find.text('Tous les comptes'), findsNWidgets(2));
      expect(find.text('EDF'), findsNothing);
      expect(find.text('CB SNCF INTERNET PARIS'), findsOneWidget);
      await tapOn(tester, find.text('Toutes'));
      expect(find.text('EDF'), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel('À valider, 5'));

      await tapOn(tester, find.text('Valider 3 prêtes'));
      expect(find.bySemanticsLabel('À valider, 2'), findsOneWidget);
      expect(find.widgetWithText(CountBadge, '2'), findsWidgets);
      expect(find.widgetWithText(CountBadge, '5'), findsNothing);
    },
    platform: TargetPlatform.linux,
  );

  testApp('accounts say what they ask and lead to it', _tallPhone, (
    tester,
  ) async {
    await tapOn(tester, find.text('Comptes'));
    expect(find.bySemanticsLabel(RegExp('4 à valider')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('1 à valider')), findsOneWidget);

    expect(find.text('5 lignes bancaires en attente'), findsOneWidget);
    await tapOn(tester, find.text('À valider'));
    expect(find.text('Tous les comptes'), findsOneWidget);
    expect(find.bySemanticsLabel('À valider, 5'), findsOneWidget);
    expect(find.text('SNCF Connect'), findsOneWidget);
    expect(find.text('Free Mobile'), findsOneWidget);

    await tapOn(tester, find.bySemanticsLabel('Retour aux comptes'));
    await tapOn(tester, find.text('Visa Premier'));
    await tapOn(tester, find.text('1 ligne bancaire à valider'));
    expect(find.text('1 ligne bancaire à valider'), findsNothing);
    expect(find.text('SNCF Connect'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^(Pointer|Dépointer) ')), findsOne);
  });

  testApp('an entry without a category is counted on its account', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.text('Comptes'));
    await tapOn(tester, find.text('Compte courant'));
    expect(find.text('4 lignes bancaires à valider'), findsOneWidget);
    expect(find.bySemanticsLabel('Sans catégorie, 1'), findsNothing);

    await tapOn(tester, find.text('Ajouter'));
    await tester.enterText(find.widgetWithText(TextField, '0,00'), '24');
    await tester.enterText(
      find.widgetWithText(TextField, 'Nom du tiers'),
      'Marché',
    );
    await settle(tester);
    await tapOn(tester, find.text('Enregistrer'));
    await scrollToTop(tester);

    await tapOn(tester, find.bySemanticsLabel('Sans catégorie, 1'));
    expect(find.text('Marché'), findsOneWidget);
    expect(find.text('Free Mobile'), findsNothing);

    await tapOn(tester, find.bySemanticsLabel('Retour aux comptes'));
    expect(
      find.bySemanticsLabel(RegExp('4 à valider, 1 sans catégorie')),
      findsOneWidget,
    );
  });
}
