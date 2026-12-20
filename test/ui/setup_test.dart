import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/core/money.dart';

import 'harness.dart';

const _phone = Size(390, 844);
const _desktop = Size(1280, 824);

Future<void> _setUp(WidgetTester tester) async {
  await tapOn(tester, find.text('Créer un budget sur cet appareil'));
  await tapOn(tester, find.text('Continuer'));
  await tapOn(tester, find.text('Ouvrir mon budget'));
}

Future<void> _categories(WidgetTester tester) async {
  await tapOn(tester, find.text('Plus'));
  await tapOn(tester, find.text('Catégories'));
}

/// A text field, found by its hint or by what it holds.
Finder _field(String text) => find.widgetWithText(TextField, text);

void main() {
  testApp('a new device sets the budget up with the groups kept', _phone, (
    tester,
  ) async {
    expect(find.text('Pécule'), findsOneWidget);
    await tapOn(tester, find.text('Créer un budget sur cet appareil'));
    expect(find.text('2 sur 3'), findsOneWidget);

    await tapOn(tester, find.bySemanticsLabel('Retirer Loisirs'));
    expect(find.text('Loisirs'), findsNothing);
    await tapOn(tester, find.text('Continuer'));
    expect(find.text('Votre budget est prêt'), findsOneWidget);

    await tapOn(tester, find.text('Ouvrir mon budget'));
    expect(find.text('TOUT EST ATTRIBUÉ'), findsOneWidget);
    expect(
      find.text(
        'Aucune catégorie pour l’instant. Créez-les dans les réglages.',
      ),
      findsOneWidget,
    );

    await _categories(tester);
    expect(find.widgetWithText(TextField, 'Charges fixes'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Loisirs'), findsNothing);
  }, seed: false);

  testApp(
    'the setup fits a desktop window',
    _desktop,
    (tester) async {
      expect(find.text('LE FONCTIONNEMENT DE PÉCULE'), findsOneWidget);
      await _setUp(tester);
      expect(find.text('Ajouter un compte'), findsOneWidget);
    },
    seed: false,
    platform: TargetPlatform.linux,
  );

  testApp('a cash account brings its balance to assign', _phone, (
    tester,
  ) async {
    await _setUp(tester);
    await tapOn(tester, find.text('Comptes'));
    expect(find.text('Aucun compte pour l’instant'), findsOneWidget);

    await tapOn(tester, find.text('Ajouter un compte'));
    // Connecting a bank is offered first; this account is kept by hand.
    expect(find.text('Connecter une banque'), findsOneWidget);
    await tapOn(tester, find.text('Compte manuel'));
    await tapOn(tester, find.text('Créer le compte'));
    expect(find.text('Donnez un nom au compte.'), findsOneWidget);

    await tester.enterText(_field('Compte joint'), 'Compte joint');
    await tester.enterText(_field('0,00'), '1500');
    await settle(tester);
    await tapOn(tester, find.text('Créer le compte'));

    expect(find.text('Compte joint'), findsOneWidget);
    expect(find.text('Compte courant · Manuel'), findsOneWidget);
    expect(find.text(formatCents(150000)), findsWidgets);

    await tapOn(tester, find.text('Budget'));
    expect(find.text('RESTE À ATTRIBUER'), findsOneWidget);
    expect(find.text(formatCents(150000)), findsOneWidget);
  }, seed: false);

  testApp(
    'what is owed on a card is a debt and stays out of the budget',
    _phone,
    (tester) async {
      await _setUp(tester);
      await tapOn(tester, find.text('Comptes'));
      await tapOn(tester, find.text('Ajouter un compte'));
      await tapOn(tester, find.text('Compte manuel'));
      await tester.enterText(_field('Compte joint'), 'Visa');
      await tapOn(tester, find.text('Carte de crédit'));
      await tester.enterText(_field('0,00'), '200');
      await settle(tester);
      await tapOn(tester, find.text('Créer le compte'));

      expect(find.text('CRÉDIT'), findsOneWidget);
      expect(find.text(formatCents(-20000)), findsWidgets);
      expect(find.text(formatCents(20000)), findsOneWidget);

      await tapOn(tester, find.text('Budget'));
      expect(find.text(formatCents(0)), findsWidgets);
      expect(find.text(formatCents(-20000)), findsNothing);
    },
    seed: false,
  );

  testApp('a category is created in a group and renamed in place', _phone, (
    tester,
  ) async {
    await _setUp(tester);
    await _categories(tester);
    expect(
      find.text('Aucune catégorie dans ce groupe pour l’instant.'),
      findsNWidgets(4),
    );

    await tapOn(
      tester,
      find.bySemanticsLabel('Ajouter une catégorie dans Quotidien'),
    );
    expect(find.text('Nouvelle catégorie'), findsOneWidget);
    await tester.enterText(_field('Nouvelle catégorie'), 'Courses');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);

    await tapOn(tester, find.text('Budget'));
    expect(find.text('Courses'), findsOneWidget);
  }, seed: false);

  testApp('deleting a category frees what it was assigned', _phone, (
    tester,
  ) async {
    expect(find.text(formatCents(18400)), findsOneWidget);
    await _categories(tester);
    await tapOn(tester, find.bySemanticsLabel('Supprimer Loyer'));
    expect(find.text('Supprimer Loyer ?'), findsOneWidget);
    await tapOn(tester, find.text('Supprimer'));
    expect(find.widgetWithText(TextField, 'Loyer'), findsNothing);

    // Loyer held 720 € assigned and 720 € spent: the spending still counts.
    await tapOn(tester, find.text('Budget'));
    expect(find.text('Loyer'), findsNothing);
    expect(find.text(formatCents(18400)), findsOneWidget);

    await _categories(tester);
    await tapOn(tester, find.bySemanticsLabel(RegExp('^Annuler')));
    expect(find.widgetWithText(TextField, 'Loyer'), findsOneWidget);
  });

  testApp('deleting a group takes its categories with it', _phone, (
    tester,
  ) async {
    await _categories(tester);
    await tapOn(
      tester,
      find.bySemanticsLabel('Supprimer le groupe Charges fixes'),
    );
    await tapOn(tester, find.text('Supprimer'));
    expect(find.widgetWithText(TextField, 'Charges fixes'), findsNothing);
    expect(find.widgetWithText(TextField, 'Loyer'), findsNothing);

    await tapOn(tester, find.text('Budget'));
    expect(find.text('CHARGES FIXES'), findsNothing);
  });

  testApp('deleting an account takes its money out of the budget', _phone, (
    tester,
  ) async {
    await _setUp(tester);
    await tapOn(tester, find.text('Comptes'));
    await tapOn(tester, find.text('Ajouter un compte'));
    await tapOn(tester, find.text('Compte manuel'));
    await tester.enterText(_field('Compte joint'), 'Livret');
    await tester.enterText(_field('0,00'), '300');
    await settle(tester);
    await tapOn(tester, find.text('Créer le compte'));

    await tapOn(
      tester,
      find.byWidgetPredicate(
        (w) => w is Tooltip && w.message == 'Supprimer Livret',
      ),
    );
    await tapOn(tester, find.text('Supprimer'));
    expect(find.text('Livret'), findsNothing);
    expect(find.text('Aucun compte pour l’instant'), findsOneWidget);

    await tapOn(tester, find.text('Budget'));
    expect(find.text('TOUT EST ATTRIBUÉ'), findsOneWidget);

    await tapOn(tester, find.text('Comptes'));
    await tapOn(tester, find.bySemanticsLabel(RegExp('^Annuler')));
    expect(find.text('Livret'), findsOneWidget);
    expect(find.text(formatCents(30000)), findsWidgets);
  }, seed: false);
}
