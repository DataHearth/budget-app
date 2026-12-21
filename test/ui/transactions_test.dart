import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/budget/settings.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/data/budget_repository.dart';

import 'harness.dart';

const _phone = Size(390, 844);

/// A phone long enough to build a whole account at once: its list is lazy,
/// and what sits above the transactions would push some out of reach.
const _tallPhone = Size(390, 1600);
const _desktop = Size(1280, 824);

/// A text field, found by its hint or by what it holds.
Finder _field(String text) => find.widgetWithText(TextField, text);

Future<void> _openAccount(WidgetTester tester, String name) async {
  await tapOn(tester, find.text('Comptes'));
  await tapOn(tester, find.text(name));
}

void main() {
  testApp('an expense is entered and lands in its account', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.bySemanticsLabel('Nouvelle opération'));
    expect(find.text('Nouvelle opération'), findsOneWidget);
    await tapOn(tester, find.text('Enregistrer'));
    expect(find.text('Saisissez un montant.'), findsOneWidget);

    await typeAmount(tester, '12,34');
    await pickPayee(tester, 'Marché');
    await openField(tester, 'Catégorie');
    await tapOn(tester, find.text('Courses'));
    expect(find.text('Courses'), findsOneWidget);
    await tapOn(tester, find.text('Enregistrer'));
    expect(find.text('Nouvelle opération'), findsNothing);

    await _openAccount(tester, 'Compte courant');
    expect(find.text('Marché'), findsOneWidget);
    expect(find.text(formatCents(-1234)), findsOneWidget);
  });

  late BudgetRepository repo;

  testApp(
    'the category list shows what each holds in the budget month of the day',
    _phone,
    (tester) async {
      final data = (await tester.runAsync(repo.load))!;
      int restaurants(Month month) => computeBudget(data, month).categories
          .firstWhere((l) => l.category.name == 'Restaurants')
          .available;
      // Overspent in December, which ends on the 17th; nothing carries over.
      expect(restaurants(const Month(2026, 12)), lessThan(0));
      expect(restaurants(const Month(2027, 1)), 0);

      await tapOn(tester, find.bySemanticsLabel('Nouvelle opération'));
      await openField(tester, 'Catégorie');
      expect(find.text('Restaurants'), findsWidgets);
      expect(
        find.text(formatCents(restaurants(const Month(2026, 12)))),
        findsNothing,
      );
    },
    prepare: (r) async {
      repo = r;
      await r.setSetting(SettingKey.monthStart, 'payday:18', label: 'Mois');
    },
  );

  testApp(
    'filing a line shows what categories hold in its budget month',
    _tallPhone,
    (tester) async {
      final data = (await tester.runAsync(repo.load))!;
      int restaurants(Month month) => computeBudget(data, month).categories
          .firstWhere((l) => l.category.name == 'Restaurants')
          .available;
      final november = restaurants(const Month(2026, 11));
      final december = restaurants(const Month(2026, 12));
      expect(november, isNot(december));

      await tapOn(tester, find.bySemanticsLabel('Opérations à valider'));
      // Dated the 14th, it belongs to November, which ends on that day.
      await tapOn(tester, find.bySemanticsLabel('Catégoriser SNCF Connect'));
      Finder inPicker(String text) => find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(text),
      );
      expect(inPicker(formatCents(november)), findsOneWidget);
      expect(inPicker(formatCents(december)), findsNothing);
    },
    prepare: (r) async {
      repo = r;
      await r.setSetting(SettingKey.monthStart, 'other:15', label: 'Mois');
    },
  );

  var opening = 0;
  testApp('an operation is pointed, then filtered out', _tallPhone, (
    tester,
  ) async {
    await _openAccount(tester, 'Livret A');
    expect(find.text('Aucune opération pour l’instant.'), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel('Retour aux comptes'));

    await tapOn(tester, find.text('Compte courant'));
    expect(find.text(formatCents(-6130)), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel('Pointer EDF'));
    expect(find.bySemanticsLabel('Dépointer EDF'), findsOneWidget);
    await scrollToTop(tester);
    // The cleared balance, from the opening balance on.
    expect(find.text(formatCents(opening - 6130)), findsOneWidget);

    await scrollToTop(tester);
    await tapOn(tester, find.textContaining('Non pointées'));
    expect(find.text('EDF'), findsNothing);

    await scrollToTop(tester);
    await tester.enterText(_field('Tiers, note ou catégorie'), 'introuvable');
    await settle(tester);
    expect(find.text('Aucune opération ne correspond.'), findsOneWidget);
    await tapOn(tester, find.text('Effacer les filtres'));
    expect(find.text('EDF'), findsOneWidget);
  }, prepare: (repo) async => opening = await demoOpening(repo));

  testApp('an operation is changed, deleted, and brought back', _tallPhone, (
    tester,
  ) async {
    await _openAccount(tester, 'Compte courant');
    await tapOn(tester, find.text('EDF'));
    expect(find.text('Modifier l’opération'), findsOneWidget);
    await typeAmount(tester, '5');
    await tapOn(tester, find.text('Enregistrer'));
    expect(find.text(formatCents(-500)), findsOneWidget);

    await tapOn(tester, find.text('EDF'));
    await tapOn(tester, find.text('Supprimer l’opération'));
    expect(find.text('Supprimer cette opération ?'), findsOneWidget);
    await tapOn(tester, find.text('Conserver'));
    expect(find.text('Modifier l’opération'), findsOneWidget);
    await tapOn(tester, find.text('Supprimer l’opération'));
    await tapOn(tester, find.text('Supprimer'));
    expect(find.text('EDF'), findsNothing);

    await scrollToTop(tester);
    await tapOn(
      tester,
      find.byWidgetPredicate(
        (w) => w is Tooltip && (w.message ?? '').contains('EDF'),
      ),
    );
    expect(find.text('EDF'), findsOneWidget);
  });

  testApp('a transfer moves money without touching the budget', _phone, (
    tester,
  ) async {
    expect(find.text(formatCents(18400)), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel('Nouvelle opération'));
    await tapOn(tester, find.text('Virement'));
    await typeAmount(tester, '100');
    await tapOn(tester, find.text('Enregistrer'));
    expect(find.text('Choisissez deux comptes différents.'), findsOneWidget);

    await openField(tester, 'Compte de destination');
    await tapOn(tester, find.text('Livret A'));
    await tapOn(tester, find.text('Enregistrer'));
    expect(find.text(formatCents(18400)), findsOneWidget);

    await _openAccount(tester, 'Livret A');
    expect(find.textContaining('Compte courant → Livret A'), findsOneWidget);
    expect(find.text('Virement'), findsOneWidget);
    expect(find.text(formatCents(10000, plus: true)), findsOneWidget);
  });

  testApp(
    'the sidebar opens an account and the form saves several in a row',
    _desktop,
    (tester) async {
      await tapOn(tester, find.text('Livret A'));
      expect(find.text('SOLDE COURANT'), findsOneWidget);

      await tapOn(tester, find.text('Nouvelle opération').first);
      await tapOn(tester, find.text('Entrée'));
      await tester.enterText(_field('0,00'), '250');
      await tester.enterText(_field('Nom du tiers'), 'Intérêts');
      await settle(tester);
      await tapOn(tester, find.text('Enregistrer et nouvelle'));
      expect(find.textContaining('Opération enregistrée'), findsOneWidget);
      await tapOn(tester, find.text('Annuler'));

      expect(find.text('Intérêts'), findsOneWidget);
      expect(find.text('Revenu · à attribuer'), findsOneWidget);
      expect(find.text(formatCents(25000)), findsWidgets);
    },
    platform: TargetPlatform.linux,
  );

  testApp('without an account, the form asks for one first', _phone, (
    tester,
  ) async {
    await setUpBudget(tester);
    await tapOn(tester, find.bySemanticsLabel('Nouvelle opération'));
    expect(find.text('Ajoutez d’abord un compte'), findsOneWidget);
    await tapOn(tester, find.text('Ajouter un compte'));
    expect(find.text('Créer le compte'), findsOneWidget);
  }, seed: false);

  testApp('spending without a category is flagged until it gets one', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.bySemanticsLabel('Nouvelle opération'));
    await typeAmount(tester, '24');
    await pickPayee(tester, 'Marché');
    await tapOn(tester, find.text('Enregistrer'));

    expect(find.text('1 opération sans catégorie'), findsOneWidget);
    expect(find.text('Déjà retirée du reste à attribuer'), findsOneWidget);
    expect(find.text(formatCents(16000)), findsOneWidget);

    await tapOn(tester, find.text('1 opération sans catégorie'));
    expect(find.text('Tous les comptes'), findsOneWidget);
    expect(find.text('Marché'), findsOneWidget);
    expect(find.text('EDF'), findsNothing);
    await tapOn(tester, find.bySemanticsLabel('Catégoriser Marché'));
    await tapOn(tester, find.text('Courses').last);
    expect(find.text('Aucune opération ne correspond.'), findsOneWidget);

    await tapOn(tester, find.text('Budget'));
    await scrollToTop(tester);
    expect(find.text('1 opération sans catégorie'), findsNothing);
    expect(find.text(formatCents(18400)), findsOneWidget);
  });
}
