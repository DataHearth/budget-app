import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pecule/ui/widgets.dart';

import 'harness.dart';

const _phone = Size(390, 844);

/// A phone long enough to build a whole account at once: its list is lazy,
/// and what sits above the transactions would push some out of reach.
const _tallPhone = Size(390, 1600);
const _desktop = Size(1280, 824);

void main() {
  testApp('bank lines are approved, filed and merged', _phone, (tester) async {
    expect(find.widgetWithText(CountBadge, '5'), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel('Opérations à valider'));
    expect(find.text('5 opérations en attente'), findsOneWidget);

    await tapOn(tester, find.text('Valider 3 prêtes'));
    expect(find.text('2 opérations en attente'), findsOneWidget);
    expect(find.text('CB SNCF INTERNET PARIS'), findsOneWidget);
    expect(find.text('Catégorie à choisir'), findsOneWidget);
    expect(find.text('Doublon possible'), findsOneWidget);

    await tapOn(tester, find.text('Catégoriser'));
    expect(find.text('Catégorie pour SNCF Connect'), findsOneWidget);
    await tapOn(tester, find.text('Transport et carburant'));
    expect(find.text('Catégorie à choisir'), findsNothing);
    await tapOn(tester, find.text('Valider'));
    expect(find.text('1 opération en attente'), findsOneWidget);

    await tapOn(tester, find.text('Fusionner'));
    expect(find.text('Tout est validé'), findsOneWidget);

    await tapOn(tester, find.bySemanticsLabel('Retour'));
    await tapOn(tester, find.text('Compte courant'));
    expect(find.text('Boulangerie'), findsOneWidget);
    expect(find.bySemanticsLabel('Dépointer Boulangerie'), findsOneWidget);
  });

  testApp('a suspected duplicate counts once until both are kept', _tallPhone, (
    tester,
  ) async {
    await tapOn(tester, find.text('Comptes'));
    await tapOn(tester, find.text('Compte courant'));
    expect(find.text('Boulangerie'), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel('Retour aux comptes'));

    await tapOn(tester, find.text('Budget'));
    await tapOn(tester, find.bySemanticsLabel('Opérations à valider'));
    await tester.scrollUntilVisible(find.text('Tout garder'), 200);
    await tapOn(tester, find.text('Tout garder'));
    await scrollToTop(tester);
    expect(find.text('4 opérations en attente'), findsOneWidget);

    await tapOn(tester, find.bySemanticsLabel('Retour'));
    await tapOn(tester, find.text('Compte courant'));
    expect(find.text('Boulangerie'), findsNWidgets(2));
  });

  testApp('a rejected bank line comes back with undo', _phone, (tester) async {
    await tapOn(tester, find.bySemanticsLabel('Opérations à valider'));
    final reject = find.bySemanticsLabel('Rejeter SNCF Connect');
    await tester.scrollUntilVisible(reject, 200);
    await tapOn(tester, reject);
    await scrollToTop(tester);
    expect(find.text('4 opérations en attente'), findsOneWidget);

    await tapOn(
      tester,
      find.byWidgetPredicate(
        (w) => w is Tooltip && (w.message ?? '').contains('Rejet de SNCF'),
      ),
    );
    expect(find.text('5 opérations en attente'), findsOneWidget);
  });

  testApp('the selected line is filed from the detail pane', _desktop, (
    tester,
  ) async {
    await tapOn(tester, find.text('À valider'));
    expect(find.text('5 opérations en attente'), findsOneWidget);
    expect(find.text('Valider 3 prêtes'), findsOneWidget);

    await tapOn(tester, find.text('SNCF Connect'));
    expect(find.text('Première opération avec ce tiers.'), findsOneWidget);
    await tapOn(tester, find.text('Transport et carburant'));
    expect(find.text('Valider 4 prêtes'), findsOneWidget);

    await tapOn(tester, find.text('Boulangerie'));
    expect(find.text('VOTRE SAISIE'), findsOneWidget);
    await tapOn(tester, find.text('Fusionner'));
    expect(find.text('4 opérations en attente'), findsOneWidget);
  }, platform: TargetPlatform.linux);

  testApp('an account says what it asks and leads to it', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.text('Comptes'));
    expect(find.bySemanticsLabel(RegExp('4 à valider')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('1 à valider')), findsOneWidget);

    await tapOn(tester, find.text('Visa Premier'));
    await tapOn(tester, find.text('1 opération à valider'));
    expect(find.text('1 opération en attente · Visa Premier'), findsOneWidget);
    expect(find.text('SNCF Connect'), findsOneWidget);
    expect(find.text('Free Mobile'), findsNothing);

    await tapOn(tester, find.text('Tous les comptes · 4 de plus'));
    expect(find.text('5 opérations en attente'), findsOneWidget);
  });

  testApp('an entry without a category is counted on its account', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.text('Comptes'));
    await tapOn(tester, find.text('Compte courant'));
    expect(find.text('4 opérations à valider'), findsOneWidget);
    expect(find.text('1 opération sans catégorie'), findsNothing);

    await tapOn(tester, find.text('Ajouter une opération'));
    await tester.enterText(find.widgetWithText(TextField, '0,00'), '24');
    await tester.enterText(
      find.widgetWithText(TextField, 'Nom du tiers'),
      'Marché',
    );
    await settle(tester);
    await tapOn(tester, find.text('Enregistrer'));
    await scrollToTop(tester);

    await tapOn(tester, find.text('1 opération sans catégorie'));
    expect(find.text('Marché'), findsOneWidget);
    expect(find.text('Free Mobile'), findsNothing);

    await tapOn(tester, find.bySemanticsLabel('Retour aux comptes'));
    expect(
      find.bySemanticsLabel(RegExp('4 à valider, 1 sans catégorie')),
      findsOneWidget,
    );
  });
}
