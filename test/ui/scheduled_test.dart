import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/budget/schedule.dart';
import 'package:pecule/budget/settings.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/ui/labels.dart';
import 'package:pecule/ui/widgets.dart';

import 'harness.dart';

const _phone = Size(390, 844);
const _narrow = Size(320, 640);
const _tallPhone = Size(390, 1600);
const _tablet = Size(1024, 768);
const _desktop = Size(1280, 800);

Finder _label(Pattern label) => find.bySemanticsLabel(label);

/// The title of the transaction form, when it reads [text].
Finder _title(String text) => find.descendant(
  of: find.byWidgetPredicate(
    (w) => w is Semantics && w.properties.header == true,
  ),
  matching: find.text(text),
);

/// Whether the text of [finder] is cut, by an ellipsis or by its box.
bool _clipped(WidgetTester tester, Finder finder) {
  final text = tester.renderObject<RenderParagraph>(finder);
  return text.getMaxIntrinsicWidth(double.infinity) > text.size.width + 0.5;
}

/// The row of [payee] in the phone's list, with its date and its note.
Finder _row(String payee) =>
    find.ancestor(of: find.text(payee), matching: find.byType(Tappable)).first;

Future<void> _openPhoneList(WidgetTester tester) async {
  await tapOn(tester, find.text('Comptes'));
  await tapOn(tester, find.text('Planifiées'));
}

Future<void> _sundays(BudgetRepository repo) =>
    repo.setSetting(SettingKey.weekStart, 'sunday', label: 'Semaine');

void main() {
  testApp('the phone reaches it from the accounts and goes back', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.text('Comptes'));
    expect(find.text('Prochaine\u00A0: ACME SAS, 28 déc.'), findsOneWidget);
    await tapOn(tester, find.text('Planifiées'));

    expect(find.text('SOLDE · 30 PROCHAINS JOURS'), findsOneWidget);
    expect(find.text('8 opérations prévues d’ici le 19 janv.'), findsOneWidget);
    expect(find.text(formatCents(295000 - 109568, plus: true)), findsOneWidget);
    expect(find.text('SEMAINE DU 28 DÉC.'), findsOneWidget);
    expect(find.text('SEMAINE DU 4 JANV.'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await settle(tester);
    expect(find.text('PLUS TARD'), findsOneWidget);
    expect(find.text('Chaque année'), findsOneWidget);

    await tapOn(tester, _label('Retour aux comptes'));
    expect(find.text('Patrimoine net'.toUpperCase()), findsOneWidget);

    await tapOn(tester, find.text('Planifiées'));
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Patrimoine net'.toUpperCase()), findsOneWidget);
  });

  testApp('a line is entered now from its sheet, then undone', _tallPhone, (
    tester,
  ) async {
    await _openPhoneList(tester);
    await tapOn(tester, find.text('Netflix'));
    expect(find.text('Chaque mois · le 2'), findsOneWidget);
    expect(find.text('2 janv. 2027 · dans 13 jours'), findsOneWidget);
    expect(find.text('Saisie automatique, non pointée'), findsOneWidget);

    await tapOn(tester, find.text('Saisir maintenant'));
    expect(find.text('Saisir maintenant'), findsNothing);
    expect(
      find.descendant(of: _row('Netflix'), matching: find.text('Saisie')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _row('Netflix'), matching: find.text('FÉVR.')),
      findsOneWidget,
    );
    expect(_label('Annuler\u00A0: Saisie de Netflix'), findsOneWidget);

    await tapOn(tester, _label('Retour aux comptes'));
    await tapOn(tester, find.text('Compte courant'));
    expect(find.text('20 DÉC.'), findsOneWidget);
    expect(find.text('Netflix'), findsWidgets);

    await tapOn(tester, _label('Annuler\u00A0: Saisie de Netflix'));
    expect(find.text('20 DÉC.'), findsNothing);
  });

  // The panel the detail opens in keeps it clear of the gesture bar; the
  // detail adds nothing to that, as a sheet or as a dialog.
  for (final (size, sheet) in [
    (_phone, true),
    (const Size(768, 1024), false),
  ]) {
    testApp(
      'the detail clears the gesture bar once, as a '
      '${sheet ? 'sheet' : 'dialog'}',
      size,
      (tester) async {
        /// The panel, and the bottom of its last button.
        Future<(Rect, double)> detail(double bar) async {
          tester.view.padding = FakeViewPadding(top: 24, bottom: bar);
          tester.view.viewPadding = FakeViewPadding(top: 24, bottom: bar);
          await settle(tester);
          await tapOn(tester, find.text('Netflix').first);
          final panel = tester.getRect(
            sheet
                ? find.byType(BottomSheet)
                : find
                      .descendant(
                        of: find.byType(Dialog),
                        matching: find.byType(Material),
                      )
                      .first,
          );
          final delete = tester.getRect(find.text(l10n.commonDelete).last);
          await tester.tapAt(const Offset(10, 300));
          await settle(tester);
          return (panel, delete.bottom);
        }

        if (sheet) await _openPhoneList(tester);
        await tapOn(tester, find.text(l10n.commonScheduled).first);
        final (bare, bareButton) = await detail(0);
        final (barred, barredButton) = await detail(34);
        if (sheet) {
          expect(barredButton, bareButton - 34);
        } else {
          expect(barred.height, bare.height);
        }
      },
    );
  }

  testApp(
    'a line whose category was deleted shows and opens without it',
    _tallPhone,
    prepare: (repo) async {
      final rent = (await repo.watch().first).categories.singleWhere(
        (c) => c.name == 'Loyer',
      );
      await repo.deleteCategory(rent);
    },
    (tester) async {
      await _openPhoneList(tester);
      expect(
        find.descendant(
          of: _row('Propriétaire'),
          matching: find.text('Sans catégorie · Compte courant'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Loyer'), findsNothing);

      await tapOn(tester, find.text('Propriétaire'));
      await tapOn(tester, find.text('Modifier'));
      expect(find.textContaining('Loyer'), findsNothing);
    },
  );

  testApp('a line is skipped, or deleted and brought back', _tallPhone, (
    tester,
  ) async {
    await _openPhoneList(tester);
    await tapOn(tester, find.text('MAIF'));
    await tapOn(tester, find.text('Passer cette fois'));
    expect(
      find.descendant(of: _row('MAIF'), matching: find.text('Passée une fois')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _row('MAIF'), matching: find.text('FÉVR.')),
      findsOneWidget,
    );

    await tapOn(tester, find.text('EDF'));
    await tapOn(tester, find.text('Supprimer'));
    expect(find.text('EDF'), findsNothing);
    await tapOn(tester, _label('Annuler\u00A0: Suppression de EDF'));
    expect(find.text('EDF'), findsOneWidget);
  });

  testApp('a line is changed in the form, or deleted there', _tallPhone, (
    tester,
  ) async {
    await _openPhoneList(tester);
    await tapOn(tester, find.text('Propriétaire'));
    await tapOn(tester, find.text('Modifier'));
    expect(find.text('Opération planifiée'), findsOneWidget);
    expect(find.text('Chaque mois'), findsOneWidget);
    expect(find.text('Pointée'), findsNothing);
    await typeAmount(tester, '750');
    await tapOn(tester, find.text('Enregistrer'));
    expect(find.text(formatCents(-75000, plus: true)), findsOneWidget);

    await tapOn(tester, find.text('Propriétaire'));
    await tapOn(tester, find.text('Modifier'));
    await tapOn(tester, find.text('Supprimer l’opération'));
    expect(
      find.text(
        'Propriétaire · ${formatCents(-75000)}. Elle ne sera plus créée '
        'automatiquement.',
      ),
      findsOneWidget,
    );
    expect(find.text('Conserver'), findsOneWidget);
    await tapOn(tester, find.text('Supprimer'));
    expect(find.text('Propriétaire'), findsNothing);
  });

  testApp('a new one starts tomorrow, every month', _tallPhone, (tester) async {
    await _openPhoneList(tester);
    await tapOn(tester, _label('Nouvelle opération planifiée').first);
    expect(_title(l10n.scheduledAdd), findsOneWidget);
    expect(find.text('21 déc.'), findsOneWidget);
    expect(find.text('Chaque mois'), findsOneWidget);
    await openField(tester, 'Date');
    expect(
      find.text('Une date à venir enregistre une opération planifiée.'),
      findsOneWidget,
    );
    await tapOn(tester, _label('Fermer'));
    await typeAmount(tester, '9,99');
    await pickPayee(tester, 'Spotify');
    await tapOn(tester, find.text('Enregistrer'));

    expect(find.text('SEMAINE DU 21 DÉC.'), findsOneWidget);
    expect(
      find.descendant(of: _row('Spotify'), matching: find.text('Chaque mois')),
      findsOneWidget,
    );
    expect(find.text('9 opérations prévues d’ici le 19 janv.'), findsOneWidget);
  });

  testApp('a transaction dated later is planned, not entered', _phone, (
    tester,
  ) async {
    await tapOn(tester, _label('Nouvelle opération'));
    expect(_title(l10n.commonNewTransaction), findsOneWidget);
    expect(find.text('Pointée'), findsOneWidget);
    await typeAmount(tester, '40');
    await pickPayee(tester, 'Garage');
    await openField(tester, 'Date');
    expect(
      find.text('Une date à venir enregistre une opération planifiée.'),
      findsNothing,
    );
    await tapOn(tester, _label(longDate(DateTime(2026, 12, 22))));
    expect(find.text('22 déc.'), findsOneWidget);
    expect(find.text('Pointée'), findsNothing);
    expect(_title(l10n.scheduledAdd), findsOneWidget);
    await tapOn(tester, find.text('Jamais'));
    await tapOn(tester, find.text('Chaque mois'));
    expect(_title(l10n.scheduledAdd), findsOneWidget);
    await tapOn(tester, find.text('Chaque mois'));
    await tapOn(tester, find.text('Jamais'));
    await tapOn(tester, find.text('Enregistrer'));

    await _openPhoneList(tester);
    expect(
      find.descendant(
        of: _row('Garage'),
        matching: find.text('Une seule fois'),
      ),
      findsOneWidget,
    );
    await tapOn(tester, _label('Retour aux comptes'));
    await tapOn(tester, find.text('Compte courant'));
    expect(find.text('Garage'), findsNothing);
  });

  testApp('repeating from today enters today and plans the next', _phone, (
    tester,
  ) async {
    await tapOn(tester, _label('Nouvelle opération'));
    await typeAmount(tester, '30');
    await pickPayee(tester, 'Piscine');
    await tapOn(tester, find.text('Jamais'));
    await tapOn(tester, find.text('Chaque semaine'));
    await tapOn(tester, find.text('Enregistrer'));

    await _openPhoneList(tester);
    await tapOn(tester, find.text('Piscine'));
    expect(find.text('Chaque semaine · le dimanche'), findsOneWidget);
    expect(find.text('27 déc. 2026 · dans 7 jours'), findsOneWidget);
    Navigator.of(tester.element(find.text('Piscine').last)).pop();
    await settle(tester);
    await tapOn(tester, _label('Retour aux comptes'));
    await tapOn(tester, find.text('Compte courant'));
    expect(find.text('20 DÉC.'), findsOneWidget);
    expect(find.text('Piscine'), findsOneWidget);
  });

  testApp(
    'what fell due before launch is entered on its day',
    _tallPhone,
    prepare: (repo) async {
      final account = (await repo.watch().first).accounts.first;
      await repo.saveScheduled(
        TransactionInput(
          accountId: account.id,
          date: '2026-12-06',
          amount: -1500,
          payee: 'Laverie',
        ),
        every: Repeat.week,
        today: DateTime(2026, 12, 1),
      );
    },
    (tester) async {
      await tapOn(tester, find.text('Comptes'));
      await tapOn(tester, find.text('Compte courant'));
      await tester.enterText(
        find.widgetWithText(TextField, 'Tiers, note ou catégorie'),
        'Laverie',
      );
      await settle(tester);
      for (final day in ['6 DÉC.', '13 DÉC.', '20 DÉC.']) {
        expect(find.text(day), findsOneWidget);
      }
    },
  );

  testApp(
    'what falls due while in the background is entered on return',
    _tallPhone,
    (tester) async {
      await tapOn(tester, find.text('Comptes'));
      await tapOn(tester, find.text('Compte courant'));
      expect(find.text('ACME SAS'), findsNothing);

      clock = DateTime(2026, 12, 29, 8);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(find.text('ACME SAS'), findsOneWidget);
      expect(find.text('28 DÉC.'), findsOneWidget);
    },
  );

  testApp('a new day moves the open screen along', _phone, (tester) async {
    await _openPhoneList(tester);
    expect(find.text('8 opérations prévues d’ici le 19 janv.'), findsOneWidget);
    clock = DateTime(2026, 12, 21, 7);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    expect(find.text('8 opérations prévues d’ici le 20 janv.'), findsOneWidget);
  });

  testApp('days ahead are counted in calendar days', _tallPhone, (
    tester,
  ) async {
    // France moves to summer time on 28 March 2027.
    clock = DateTime(2027, 3, 20, 9);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    await _openPhoneList(tester);
    await tapOn(tester, find.text('Assurance moto'));
    expect(find.text('14 avr. 2027 · dans 25 jours'), findsOneWidget);
  });

  testApp('a 320 px wide phone shows every figure and action whole', _narrow, (
    tester,
  ) async {
    await _openPhoneList(tester);
    expect(
      _clipped(tester, find.text(formatCents(185432, plus: true))),
      isFalse,
    );
    await tapOn(tester, find.text('Netflix'));
    for (final label in ['Saisir maintenant', 'Passer cette fois']) {
      expect(_clipped(tester, find.text(label)), isFalse, reason: label);
    }
  });

  testApp('the register shows what is coming, folded', _phone, (tester) async {
    await tapOn(tester, find.text('Comptes'));
    await tapOn(tester, find.text('Compte courant'));
    expect(find.text('À venir'), findsOneWidget);
    expect(find.text('ACME SAS'), findsNothing);
    await tapOn(tester, find.text('À venir'));
    expect(find.text('ACME SAS'), findsOneWidget);
    expect(find.text('Propriétaire'), findsOneWidget);
    expect(find.text('Salle de sport'), findsNothing);
  });

  testApp(
    'the budget lists what is coming and leads to it',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      expect(find.text('À VENIR'), findsOneWidget);
      expect(find.text('ACME SAS'), findsOneWidget);
      await tapOn(tester, find.text('Tout voir'));
      expect(find.text('Opérations planifiées'), findsOneWidget);
    },
  );

  testApp('weeks of the list start on the day the budget says', _tallPhone, (
    tester,
  ) async {
    await _openPhoneList(tester);
    expect(find.text('SEMAINE DU 27 DÉC.'), findsOneWidget);
    expect(find.text('SEMAINE DU 28 DÉC.'), findsNothing);
  }, prepare: _sundays);

  testApp(
    'the desktop calendar starts its weeks on the day the budget says',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text('Planifiées'));
      final sunday = tester.getTopLeft(find.text('DIM.')).dx;
      final monday = tester.getTopLeft(find.text('LUN.')).dx;
      expect(sunday, lessThan(monday));
      // 1 December 2026 is a Tuesday: third column once weeks start on Sunday.
      final tuesday = tester.getTopLeft(find.text('MAR.')).dx;
      final first = tester.getTopLeft(find.text('1er déc.')).dx;
      expect((first - tuesday).abs(), lessThan(20));
    },
    prepare: _sundays,
  );

  testApp(
    'the desktop calendar jumps to months with lines',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text('Planifiées'));
      expect(find.text('Décembre 2026'), findsOneWidget);
      expect(find.text('Mois en cours'), findsNothing);

      await tapOn(tester, _label(RegExp('^Aller à janvier 2027')));
      expect(find.text('Janvier 2027'), findsOneWidget);
      expect(_label('Salle de sport, ${formatCents(-2990)}'), findsNothing);
      await tapOn(tester, _label('Voir 2 autres opérations du 5 janv.'));
      expect(_label('Salle de sport, ${formatCents(-2990)}'), findsOneWidget);
      await tapOn(tester, _label('Réduire la journée du 5 janv.'));
      expect(_label('Salle de sport, ${formatCents(-2990)}'), findsNothing);

      await tapOn(tester, _label(RegExp('^Aller à février 2027')));
      await tapOn(tester, _label('Mois précédent avec des opérations'));
      expect(find.text('Janvier 2027'), findsOneWidget);
      await tapOn(tester, find.text('Mois en cours'));
      expect(find.text('Décembre 2026'), findsOneWidget);

      // The grid runs into January, and shows its lines there too.
      await tapOn(tester, _label('Netflix, ${formatCents(-1349)}'));
      expect(find.text('Chaque mois · le 2'), findsOneWidget);

      await tapOn(tester, find.text('CALENDRIER'));
      expect(_label(RegExp('^ACME SAS, ')), findsNothing);
    },
  );

  testApp(
    'the desktop pane enters a line and says what happened',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text('Planifiées'));
      expect(find.text('PROCHAINES ÉCHÉANCES'), findsOneWidget);
      expect(find.text('28 janv. 2027'), findsOneWidget);
      await tapOn(tester, find.text('Saisir maintenant'));
      expect(
        find.text(
          'Saisie aujourd’hui sur Compte courant, prochaine échéance le '
          '28 janv.',
        ),
        findsOneWidget,
      );
      expect(find.text('Saisie'), findsOneWidget);

      await tapOn(tester, _label('Annuler\u00A0: Saisie de ACME SAS'));
      expect(find.text('Saisie'), findsNothing);
      expect(find.textContaining('Saisie aujourd’hui'), findsNothing);
      expect(find.text('28 déc. 2026 · dans 8 jours'), findsOneWidget);

      await tapOn(tester, find.text('Netflix').last);
      await tapOn(tester, find.text('Passer cette fois'));
      expect(find.text('Échéance passée, reportée au 2 févr.'), findsOneWidget);
    },
  );

  testApp(
    'several lines are skipped at once',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text('Planifiées'));
      for (final box in tester.renderObjectList<RenderBox>(
        find.byType(Checkbox),
      )) {
        expect(box.size.width, greaterThanOrEqualTo(18));
      }
      await tapOn(tester, _label('Sélectionner Netflix'));
      await tapOn(tester, _label('Sélectionner EDF'));
      expect(find.text('2 sélectionnées'), findsOneWidget);
      expect(find.text('30 JOURS'), findsNothing);
      await tapOn(tester, find.text('Passer'));
      expect(find.text('2 sélectionnées'), findsNothing);
      expect(find.text('30 JOURS'), findsOneWidget);
      expect(find.text('2 févr.'), findsOneWidget);
      expect(find.text('5 févr. 2027'), findsOneWidget);
      expect(_label('Annuler\u00A0: 2 échéances passées'), findsOneWidget);

      await tapOn(tester, _label('Tout sélectionner'));
      expect(find.text('9 sélectionnées'), findsOneWidget);
      await tapOn(tester, _label('Vider la sélection'));
      expect(find.text('9 sélectionnées'), findsNothing);
    },
  );

  testApp(
    'without lines the pane offers to plan one',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text('Planifiées'));
      for (var i = 0; i < 9; i++) {
        await tapOn(tester, find.text('Supprimer'));
      }
      expect(find.text('Aucune opération planifiée.'), findsOneWidget);
      await tapOn(tester, find.text('Planifier une opération').last);
      expect(find.text('21 décembre'), findsOneWidget);
      expect(
        find.text('Une date à venir enregistre une opération planifiée.'),
        findsOneWidget,
      );
      expect(find.text('Chaque mois'), findsOneWidget);
    },
  );

  testApp('the tablet lists lines without the calendar', _tablet, (
    tester,
  ) async {
    await tapOn(tester, find.text('Planifiées'));
    expect(find.text('Opérations planifiées'), findsOneWidget);
    expect(find.text('PROCHAINE DATE'), findsOneWidget);
    expect(find.text('CATÉGORIE'), findsOneWidget);
    expect(find.text('CALENDRIER'), findsNothing);
    expect(_label('Tout sélectionner'), findsNothing);
    await tapOn(tester, find.text('Free Mobile'));
    expect(find.text('Chaque mois · le 15'), findsOneWidget);
  });

  testApp(
    'narrower windows drop the cadence, then the category',
    const Size(1100, 800),
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text('Planifiées'));
      expect(find.text('ÉCHÉANCE'), findsOneWidget);
      expect(find.text('RÉPÉTITION'), findsNothing);
      expect(find.text('CATÉGORIE'), findsNothing);
      tester.view.physicalSize = const Size(1280, 800);
      await settle(tester);
      expect(find.text('RÉPÉTITION'), findsOneWidget);
      expect(find.text('CATÉGORIE'), findsOneWidget);
    },
  );

  testApp(
    'a narrow tablet keeps the pane, without the category',
    const Size(840, 900),
    (tester) async {
      await tapOn(tester, find.text('Planifiées'));
      expect(find.text('PROCHAINE DATE'), findsOneWidget);
      expect(find.text('CATÉGORIE'), findsNothing);
      expect(find.text('PROCHAINES ÉCHÉANCES'), findsOneWidget);
    },
  );
}
