import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/import/classify.dart';
import 'package:pecule/import/statement.dart';
import 'package:pecule/theme/pecule_theme.dart';
import 'package:pecule/ui/budget/keypad.dart';
import 'package:pecule/ui/budget/move_sheet.dart';

import 'harness.dart';

const _phone = Size(390, 844);
const _desktop = Size(1280, 824);

Future<void> _type(WidgetTester tester, String keys) async {
  for (final key in keys.split('')) {
    await tapOn(
      tester,
      find.descendant(of: find.byType(AmountKeypad), matching: find.text(key)),
    );
  }
}

/// A budget without categories, where the bank took [lines].
Future<void> Function(BudgetRepository) _bankOnly(List<int> lines) =>
    (repo) async {
      await repo.createGroup('Quotidien', position: 0);
      final id = await repo.createAccount(
        'Courant',
        kind: 'cash',
        balance: 0,
        today: DateTime(2026, 12, 1),
      );
      final account = (await repo.load()).accounts.singleWhere(
        (a) => a.id == id,
      );
      await repo.importStatement(account, [
        for (final (i, amount) in lines.indexed)
          ImportRow(
            StatementLine(
              date: '2026-12-${10 + i}',
              amount: amount,
              label: 'CARTE $i',
            ),
            LineStatus.fresh,
          ),
      ], pending: true);
    };

void main() {
  test('the keypad types two decimals and seven figures at most', () {
    var entry = '';
    for (final key in ['0', '0', '1', '2', ',', '5', '0', '9']) {
      entry = typeKey(entry, key);
    }
    expect(entry, '12,50');
    expect(typeKey('', ','), '0,');
    expect(typeKey('1,5', ','), '1,5');
    expect(typeKey('1234567', '8'), '1234567');
    expect(typeKey('12,5', eraseKey), '12,');
    expect(typeKey('', eraseKey), '');
  });

  testApp('auto-assign previews an option, then applies it', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.bySemanticsLabel('Attribution automatique'));
    expect(find.text('Choisir une option'), findsOneWidget);
    expect(find.text('Comme le mois dernier'), findsOneWidget);
    expect(
      find.text('Reprendre les montants attribués en novembre'),
      findsOneWidget,
    );

    await tapOn(tester, find.text('Remettre les montants à zéro'));
    // Every category but the card payment, and one already at zero.
    expect(find.text('16 CATÉGORIES MODIFIÉES'), findsOneWidget);
    expect(find.text('et 11 autres'), findsOneWidget);
    expect(find.text(formatCents(228700)), findsOneWidget);

    await tapOn(tester, find.text('Appliquer à 16 catégories'));
    expect(find.text('Appliquer à 16 catégories'), findsNothing);
    await scrollToTop(tester);
    expect(find.text(formatCents(228700)), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel('Attribution automatique'));
    // Nothing was spent in November: those two options now match.
    expect(find.text('Aucun changement'), findsNWidgets(3));
  });

  testApp(
    'the inspector completes the goals in one tap',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      expect(find.text('ATTRIBUTION AUTOMATIQUE'), findsOneWidget);
      await tapOn(tester, find.text('Compléter les objectifs'));
      expect(
        find.bySemanticsLabel(
          RegExp('Annuler : Attribution automatique : compléter les objectifs'),
        ),
        findsOneWidget,
      );

      await tapOn(tester, find.text('Moyenne attribuée'));
      expect(find.text('Options d’attribution automatique'), findsNothing);
      expect(find.text('Appliquer à', findRichText: false), findsNothing);
      expect(find.textContaining('Appliquer à'), findsOneWidget);
      await tapOn(tester, find.text('Annuler').last);
      expect(find.textContaining('Appliquer à'), findsNothing);
    },
  );

  testApp(
    'a move is listed, then given back',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text('Courses'));
      await tapOn(tester, find.text('Déplacer').first);
      await tapOn(tester, find.text('Choisir…'));
      await tapOn(tester, find.text('Abonnements').last);
      await tester.enterText(find.widgetWithText(TextField, '0,00'), '12');
      await settle(tester);
      await tapOn(tester, find.text('Déplacer ${formatCents(1200)}'));

      // Courses, still in the inspector, now lacks what it gave.
      final short = find.text('Compléter ce mois : ${formatCents(1200)}');
      expect(short, findsOneWidget);
      await scrollToTop(tester);
      await tapOn(tester, find.text('Derniers déplacements'));
      expect(find.text('Décembre 2026'), findsWidgets);
      expect(find.text('Courses'), findsWidgets);
      final undo = find.bySemanticsLabel(
        'Annuler le déplacement de ${formatCents(1200)} vers Abonnements',
      );
      expect(undo, findsOneWidget);
      await tapOn(tester, undo);
      expect(undo, findsNothing);
      await tapOn(tester, find.text('Terminé'));
      expect(short, findsNothing);
    },
  );

  testApp(
    'a month without moves says so',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.bySemanticsLabel('Mois suivant'));
      await tapOn(tester, find.text('Derniers déplacements'));
      expect(find.text('Janvier 2027'), findsWidgets);
      expect(find.text('Aucun déplacement ce mois-ci.'), findsOneWidget);
    },
  );

  testApp('the month panel copies the budget and keeps a note', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.bySemanticsLabel(RegExp('^Choisir un mois')));
    await tester.enterText(
      find.bySemanticsLabel(RegExp('Prime ce mois-ci')),
      'Prime de fin d’année',
    );
    await tapOn(tester, find.text('Terminé'));

    await tapOn(tester, find.bySemanticsLabel(RegExp('^Choisir un mois')));
    expect(find.text('Prime de fin d’année'), findsOneWidget);
    await tapOn(tester, find.text('Copier ce budget vers janvier 2027'));
    expect(find.text('Janvier 2027'), findsOneWidget);
    expect(find.text('Choisir un mois'), findsNothing);
    // January held only what was scheduled; it now has December's amounts.
    expect(find.text('Trop attribué'), findsNothing);
    expect(find.textContaining(formatCents(203090)), findsWidgets);

    await tapOn(tester, find.bySemanticsLabel(RegExp('^Choisir un mois')));
    expect(find.text('Prime de fin d’année'), findsNothing);
  });

  for (final (size, platform) in [
    (_phone, TargetPlatform.android),
    (_desktop, TargetPlatform.linux),
  ]) {
    testApp(
      'bank lines to review explain the money missing, ${size.width.toInt()} px',
      size,
      platform: platform,
      seed: false,
      prepare: _bankOnly([-1200, -1130]),
      (tester) async {
        final title = find.text('IL MANQUE');
        expect(title, findsOneWidget);
        final colors = tester.element(title).colors;
        expect(
          DefaultTextStyle.of(tester.element(title)).style.color,
          colors.warn,
        );
        expect(find.text('TROP ATTRIBUÉ'), findsNothing);
        expect(find.textContaining('Reprenez'), findsNothing);
        if (size == _phone) {
          expect(
            find.text('2 opérations à valider n’ont pas encore de catégorie'),
            findsOneWidget,
          );
        }
        await tapOn(tester, find.text('Vérifier'));
        expect(find.text('CARTE 0'), findsWidgets);
        expect(find.text('CARTE 1'), findsWidgets);
      },
    );
  }

  testApp(
    'a transaction without a category explains the money missing, once',
    _phone,
    seed: false,
    prepare: (repo) async {
      final id = await repo.createAccount(
        'Courant',
        kind: 'cash',
        balance: 0,
        today: DateTime(2026, 12, 1),
      );
      await repo.saveTransaction(
        TransactionInput(
          accountId: id,
          date: '2026-12-10',
          amount: -2330,
          payee: 'Boulanger',
        ),
      );
    },
    (tester) async {
      expect(find.text('IL MANQUE'), findsOneWidget);
      expect(find.text('1 opération sans catégorie'), findsOneWidget);
      await tapOn(tester, find.text('Vérifier'));
      expect(find.text('Boulanger'), findsOneWidget);
    },
  );

  testApp(
    'the money missing is told in English on a small screen in large letters',
    const Size(320, 640),
    seed: false,
    locale: const Locale('en', 'US'),
    prepare: _bankOnly([-2330]),
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await settle(tester);
      expect(find.text('SHORT BY'), findsOneWidget);
      expect(
        find.text('1 transaction to review has no category yet'),
        findsOneWidget,
      );
      expect(find.text('Review'), findsOneWidget);
    },
  );

  testApp('the cover panel says when nothing is overspent', _phone, (
    tester,
  ) async {
    for (final name in ['Restaurants', 'Maison']) {
      await tester.scrollUntilVisible(
        find.text(name),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tapOn(tester, find.text(name));
      await tapOn(tester, find.text('Couvrir'));
      await tapOn(tester, find.text('Reste à attribuer'));
      await tapOn(tester, find.bySemanticsLabel('Retour au budget'));
    }

    // Nothing else is overspent: no button leads there any more.
    showCover(tester.element(find.text('Maison')), categoryId: '');
    await settle(tester);
    expect(
      find.text('Aucune catégorie n’est dépassée ce mois-ci.'),
      findsOneWidget,
    );
    await tapOn(tester, find.text('Terminé'));
    expect(find.text('Couvrir un dépassement'), findsNothing);
  });

  testApp('the move panel takes its amount from the keypad', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.text('Courses'));
    await tapOn(tester, find.text('Déplacer'));
    expect(find.widgetWithText(TextField, '0,00'), findsNothing);
    await tapOn(tester, find.text('Choisir…'));
    // A card's payment category is filled by its spending, not by hand.
    expect(find.text('Visa Premier'), findsNothing);
    await tapOn(tester, find.text('Abonnements').last);
    await _type(tester, '12');
    await tapOn(tester, find.text('Déplacer ${formatCents(1200)}'));
    expect(find.text('Déplacer de l’argent'), findsNothing);
  });
}
