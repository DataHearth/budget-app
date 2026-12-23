import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/app/app_switcher.dart';
import 'package:pecule/app/backup.dart';
import 'package:pecule/app/bank_sync.dart';
import 'package:pecule/app/sealed_backup.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart' show AppDatabase;
import 'package:pecule/data/journal.dart';
import 'package:pecule/import/rules.dart';
import 'package:pecule/theme/pecule_theme.dart';
import 'package:pecule/ui/panel.dart';
import 'package:pecule/ui/labels.dart';
import 'package:pecule/ui/review/review_parts.dart';
import 'package:pecule/ui/settings/lock.dart';
import 'package:pecule/ui/settings/settings_screen.dart';
import 'package:pecule/ui/settings/settings_widgets.dart';
import 'package:pecule/ui/stats/stats_export.dart';
import 'package:pecule/ui/widgets.dart';

import 'harness.dart';

const _phone = Size(390, 844);
const _tablet = Size(900, 800);
const _desktop = Size(1280, 800);

Finder _label(Pattern label) => find.bySemanticsLabel(label);

/// A switch row, read as its label then its description.
Finder _toggle(String label) =>
    _label(RegExp('^${RegExp.escape(label)}(\n|\$)'));

/// A field of the lock, which shows no text to find it by.
Finder _code(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (w) => w is Semantics && w.properties.label == label,
  ),
  matching: find.byType(TextField),
);

/// The tab bar's entry: on the Plus tab, "Budget" also names a section.
Finder _tab(String name) => find.text(name).last;

Finder _field(String text) => find.widgetWithText(TextField, text);

Finder _undo(String label) => _label(Prefs.undo(label));

Finder _inDialog(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(Dialog));

Future<void> _open(WidgetTester tester, String section) async {
  await tapOn(tester, find.text('Plus'));
  await tapOn(tester, find.text(section));
}

Future<void> _submit(WidgetTester tester, Finder field, String text) async {
  await tester.enterText(field, text);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await settle(tester);
}

/// Lets file reads and writes, which run outside the fake clock, go on
/// until [finder] finds something, moving that clock on little enough for a
/// toast to stay up. A loaded machine takes its time over them.
Future<void> _io(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 1000 && finder.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 10));
  }
}

/// Drags a handle, by the mouse, [dy] pixels up or down.
Future<void> _drag(WidgetTester tester, String handle, double dy) async {
  final gesture = await tester.startGesture(
    tester.getCenter(_label(handle)),
    kind: PointerDeviceKind.mouse,
  );
  await tester.pump(const Duration(milliseconds: 50));
  for (var i = 0; i < 10; i++) {
    await gesture.moveBy(Offset(0, dy / 10));
    await tester.pump(const Duration(milliseconds: 50));
  }
  await gesture.up();
  // The drop animates, then the write runs outside the fake clock.
  for (var i = 0; i < 3; i++) {
    await settle(tester);
  }
}

void main() {
  testApp('the Plus tab leads to every tool and section', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.text('Plus'));
    expect(find.text('Budget perso'), findsOneWidget);
    expect(find.text(Prefs.onlyHere), findsOneWidget);
    expect(find.text(Prefs.reviewDesc(5)), findsOneWidget);
    expect(_label(RegExp('^À valider, 5 opérations')), findsOneWidget);
    expect(find.text('Prochaine\u00A0: ACME SAS le 28 déc.'), findsOneWidget);
    expect(find.text(Prefs.footer), findsOneWidget);
    for (final s in SettingsSection.values) {
      expect(find.text(s.title), findsWidgets);
    }
    expect(find.text('5 groupes · 18 catégories'), findsOneWidget);
    expect(find.text('23 tiers · 5 règles'), findsOneWidget);

    // Without a connection, the bank sync entry says so, and leads to it.
    expect(find.text(BankLabels.noConnection), findsOneWidget);
    await tapOn(tester, find.text(Prefs.bank));
    expect(find.text(BankLabels.notConfigured), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel(BankLabels.back));
    expect(find.text(Prefs.footer), findsOneWidget);

    await tapOn(tester, find.text(Prefs.review));
    expect(find.text('5 opérations en attente'), findsOneWidget);

    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(Prefs.scheduled));
    expect(_label(Planned.add), findsOneWidget);

    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(Prefs.importFile));
    expect(find.text('Étape 1 sur 4 · Choisir le fichier'), findsOneWidget);
  });

  testApp('the budget is renamed and its amounts change currency', _phone, (
    tester,
  ) async {
    expect(find.text(formatCents(18400)), findsOneWidget);
    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(Prefs.budgetSummary));
    expect(find.text(Prefs.budget), findsWidgets);
    await _submit(tester, _field('Budget perso'), 'Budget du foyer');

    await tapOn(tester, _label('Devise\u00A0: EUR — euro (€). Modifier'));
    await tapOn(tester, find.text('CHF — franc suisse'));
    await tapOn(
      tester,
      _label('Format des nombres\u00A0: 1\u202F234,56. Modifier'),
    );
    await tapOn(tester, find.text('1,234.56'));
    expect(_undo(Prefs.numbersLabel), findsOneWidget);

    await tapOn(tester, _label(Prefs.backHome));
    expect(find.text('Budget du foyer'), findsOneWidget);
    await tapOn(tester, _tab('Budget'));
    expect(find.text('184.00\u00A0CHF'), findsOneWidget);

    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(Prefs.budgetSummary));
    await tapOn(tester, _undo(Prefs.numbersLabel));
    await tapOn(tester, _label(RegExp('^Annuler')));
    await tapOn(tester, _tab('Budget'));
    expect(find.text('184,00\u00A0€'), findsOneWidget);
  });

  testApp('the budget month and the week can start on another day', _phone, (
    tester,
  ) async {
    expect(find.text('Décembre 2026'), findsOneWidget);
    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(Prefs.budgetSummary));
    expect(find.text('Votre jour de paie'), findsNothing);
    await tapOn(tester, _label('${Prefs.monthStart}\u00A0: Le 1er. Modifier'));
    await tapOn(tester, find.text('Jour de paie'));
    expect(_undo(Prefs.monthStart), findsOneWidget);
    await tapOn(tester, _label('Votre jour de paie\u00A0: Le 25. Modifier'));
    await tapOn(tester, find.text('Le 26'));
    await tapOn(tester, _tab('Budget'));
    expect(find.text('Décembre 2026'), findsOneWidget);
    expect(find.text('26 nov.\u00A0– 25 déc.'), findsOneWidget);

    // From the 18th, the 20 December already belongs to January.
    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(Prefs.budgetSummary));
    await tapOn(tester, _label('Votre jour de paie\u00A0: Le 26. Modifier'));
    await tapOn(tester, find.text('Le 18'));
    await tapOn(tester, _tab('Budget'));
    expect(find.text('Janvier 2027'), findsOneWidget);
    expect(find.text('18 déc.\u00A0– 17 janv.'), findsOneWidget);

    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(Prefs.language));
    await tapOn(tester, _label('${Prefs.weekStart}\u00A0: Lundi. Modifier'));
    await tapOn(tester, find.text('Dimanche'));
    expect(_undo(Prefs.weekStart), findsOneWidget);
    expect(firstWeekday, DateTime.sunday);

    await tapOn(tester, _undo(Prefs.weekStart));
    expect(firstWeekday, DateTime.monday);
  });

  testApp('display choices apply to the whole app', _phone, (tester) async {
    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(find.byType(Meter), findsWidgets);
    await _open(tester, Prefs.display);

    await tapOn(tester, find.text('Sombre'));
    expect(app().themeMode, ThemeMode.dark);
    await tapOn(tester, _label('Violet'));
    expect(
      app().theme!.extension<PeculeColors>()!.accent,
      PeculeColors.of(Brightness.light, accent: PeculeAccent.violet).accent,
    );
    await tapOn(tester, find.text('Grande'));
    expect(
      MediaQuery.of(tester.element(find.text(Prefs.textSize))).textScaler
          .scale(10),
      closeTo(11, 0.001),
    );
    // Density is a desktop choice.
    expect(find.text(Prefs.density), findsNothing);

    await tapOn(tester, _toggle(Prefs.bars));
    await tapOn(tester, _tab('Budget'));
    expect(find.byType(Meter), findsNothing);
  });

  testApp('the app opens where chosen, amounts hidden if asked', _phone, (
    tester,
  ) async {
    expect(find.text(Stats.title), findsWidgets);
    await tapOn(tester, _tab('Budget'));
    expect(_label('Afficher les montants'), findsOneWidget);
  }, prefs: const {'start': 'reports', 'hide_amounts': 'true'});

  testApp(
    'a compact desktop is denser',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      double control() =>
          Theme.of(tester.element(find.text(Prefs.density)))
              .extension<PeculeMetrics>()!
              .controlHeight;
      await tapOn(tester, find.text(Prefs.title));
      await tapOn(tester, find.text(Prefs.display).first);
      expect(control(), 34);
      await tapOn(tester, find.text('Compacte'));
      expect(control(), 30);
    },
  );

  testApp('categories are hidden, shown again and moved', _phone, (
    tester,
  ) async {
    await _open(tester, Prefs.categories);
    expect(
      tester.getTopLeft(find.text(Prefs.dragTouch)).dy,
      greaterThan(tester.getBottomLeft(find.text(Prefs.addGroup)).dy),
    );
    await tapOn(tester, _label('Masquer Loyer'));
    expect(_field('Loyer'), findsNothing);
    expect(_undo('Masquage de Loyer'), findsOneWidget);
    await tapOn(tester, _tab('Budget'));
    expect(find.text('Loyer'), findsNothing);

    await _open(tester, Prefs.categories);
    await tester.scrollUntilVisible(
      find.text(Prefs.hidden),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tapOn(tester, find.text(Prefs.hidden));
    await tapOn(tester, _label('Afficher Loyer'));
    await scrollToTop(tester);
    expect(_field('Loyer'), findsOneWidget);

    await tapOn(tester, _label(Prefs.moveAria('Électricité')));
    await tapOn(tester, find.text('Loisirs').last);
    expect(_undo('Déplacement de Électricité vers Loisirs'), findsOneWidget);
    await tester.scrollUntilVisible(
      _field('Électricité'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    final loisirs = tester.getTopLeft(_field('Loisirs')).dy;
    expect(tester.getTopLeft(_field('Électricité')).dy, greaterThan(loisirs));
  });

  testApp(
    'categories and groups are reordered by their handles',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text(Prefs.title));
      await tapOn(tester, find.text(Prefs.categories).first);
      expect(find.text(Prefs.dragPointer), findsOneWidget);
      double top(String name) => tester.getTopLeft(_field(name)).dy;
      expect(top('Assurances'), greaterThan(top('Loyer')));

      await _drag(tester, 'Réordonner Assurances', -180);
      expect(_undo('Ordre des catégories'), findsOneWidget);
      expect(top('Assurances'), lessThan(top('Loyer')));

      expect(top('Quotidien'), greaterThan(top('Charges fixes')));
      await _drag(tester, 'Réordonner Quotidien', -330);
      expect(_undo('Ordre des groupes'), findsOneWidget);
      expect(top('Quotidien'), lessThan(top('Charges fixes')));
    },
  );

  testApp(
    'a rule reads the label its way, on an account, within amounts',
    _phone,
    (tester) async {
      await _open(tester, Prefs.payees);
      await tapOn(tester, find.text('SNCF Connect'));
      await tapOn(tester, find.text(Prefs.addRule));
      await tapOn(
        tester,
        _label(
          '${Prefs.ruleWhen}\u00A0: ${Prefs.ruleKind(RuleKind.contains)}. Modifier',
        ),
      );
      await tapOn(tester, find.text(Prefs.ruleKind(RuleKind.regex)));
      PrimaryButton save() => tester.widget(find.byType(PrimaryButton));

      await tester.enterText(_field(Prefs.expressionHint), '(');
      await settle(tester);
      expect(find.text(Prefs.badExpression), findsOneWidget);
      expect(save().onTap, isNull);
      const expression = r'^CB SNCF .* PARIS$';
      await tester.enterText(_field('('), expression);
      await settle(tester);
      expect(find.text(Prefs.badExpression), findsNothing);
      expect(find.text(Prefs.ruleCatches(2)), findsOneWidget);

      // The line came on the card: another account catches nothing.
      await tapOn(
        tester,
        _label('${Prefs.ruleAccount}\u00A0: ${Prefs.anyAccount}. Modifier'),
      );
      await tapOn(tester, find.text('Compte courant').last);
      expect(find.text(Prefs.ruleCatches(0)), findsOneWidget);
      await tapOn(
        tester,
        _label('${Prefs.ruleAccount}\u00A0: Compte courant. Modifier'),
      );
      await tapOn(tester, find.text('Visa Premier').last);
      expect(find.text(Prefs.ruleCatches(2)), findsOneWidget);

      // 64 € is under the minimum, then between the bounds.
      // Both bounds are hinted as optional, the minimum first.
      await tester.enterText(_field(Prefs.optional).first, '100');
      await settle(tester);
      expect(find.text(Prefs.ruleCatches(0)), findsOneWidget);
      await tester.enterText(_field(Prefs.optional).last, '50');
      await settle(tester);
      expect(find.text(Prefs.badBounds), findsOneWidget);
      expect(save().onTap, isNull);
      await tester.enterText(_field(Prefs.optional).last, 'abc');
      await settle(tester);
      expect(find.text(Prefs.badAmount), findsOneWidget);
      expect(save().onTap, isNull);
      await tester.enterText(_field(Prefs.optional).last, '100');
      await tester.enterText(_field(Prefs.optional).first, '50');
      await settle(tester);
      expect(find.text(Prefs.ruleCatches(2)), findsOneWidget);

      await tapOn(tester, find.text(Prefs.save));
      final summary = [
        Prefs.ruleText(RuleKind.regex, expression),
        Prefs.ruleOn('Visa Premier'),
        Prefs.ruleAmount(formatCents(5000), formatCents(10000)),
      ].join(' · ');
      expect(find.text(summary), findsOneWidget);

      // Deleted from its own panel.
      await tapOn(tester, _label(Prefs.editRule(summary)));
      await tapOn(tester, find.text(Prefs.deleteRule));
      expect(find.text(summary), findsNothing);
      expect(find.text(Prefs.noRules), findsOneWidget);
    },
    // A second line under the same label: the preview counts lines, not
    // labels.
    prepare: (repo) async {
      final card = (await repo.watch().first).accounts.singleWhere(
        (a) => a.name == 'Visa Premier',
      );
      await repo.saveTransaction(
        TransactionInput(
          accountId: card.id,
          date: '2026-12-02',
          amount: -7200,
          payee: 'CB SNCF INTERNET PARIS',
          pending: true,
          bankLabel: 'CB SNCF INTERNET PARIS',
        ),
      );
    },
  );

  testApp('a rule names and files the bank lines waiting', _phone, (
    tester,
  ) async {
    await _open(tester, Prefs.payees);
    expect(
      find.text('Courses · libellé contient «\u00A0CARREFOUR CITY\u00A0»'),
      findsOneWidget,
    );
    await tester.enterText(_field(Prefs.searchPayee).first, 'zzz');
    await settle(tester);
    expect(find.text(Prefs.noMatch), findsOneWidget);
    await tapOn(tester, find.text(Prefs.clearSearch));
    expect(find.text('SNCF Connect'), findsOneWidget);

    await tapOn(tester, find.text('SNCF Connect'));
    expect(find.text(Prefs.autoCategory.toUpperCase()), findsOneWidget);
    expect(find.text(Prefs.noRules), findsOneWidget);
    await tapOn(tester, find.text(Prefs.addRule));
    await tester.enterText(_field(Prefs.patternHint), 'SNCF');
    await settle(tester);
    expect(find.text(Prefs.ruleCatches(1)), findsOneWidget);
    expect(find.text('CB SNCF INTERNET PARIS'), findsOneWidget);
    await tapOn(tester, find.text(Prefs.save));
    await tapOn(
      tester,
      _label('${Prefs.fileUnder}\u00A0: ${Prefs.noDefault}. Modifier'),
    );
    await tapOn(tester, find.text('Transport et carburant'));
    await tapOn(tester, _label(Prefs.close).last);
    expect(
      find.text('Transport et carburant · libellé contient «\u00A0SNCF\u00A0»'),
      findsOneWidget,
    );

    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(Prefs.review));
    // The demo's rules filed their own lines.
    Finder card(String payee) =>
        find.ancestor(of: find.text(payee), matching: find.byType(ReviewCard));
    Finder inCard(String payee, String text) =>
        find.descendant(of: card(payee), matching: find.text(text));
    expect(inCard('Carrefour City', 'Courses'), findsOneWidget);
    expect(inCard('Carrefour City', Prefs.ruleReason), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('SNCF Connect'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(inCard('SNCF Connect', 'Transport et carburant'), findsOneWidget);
    expect(inCard('SNCF Connect', Prefs.ruleReason), findsOneWidget);
    expect(inCard('SNCF Connect', 'CB SNCF INTERNET PARIS'), findsOneWidget);
  });

  testApp('payees are merged and deleted, and come back', _phone, (
    tester,
  ) async {
    await _open(tester, Prefs.payees);
    await tapOn(tester, find.text('Lidl'));
    await tapOn(tester, find.text(Prefs.mergeWith));
    expect(find.text(Prefs.mergeTitle('Lidl')), findsOneWidget);
    await tapOn(tester, find.text('Carrefour').last);
    expect(find.text('Lidl'), findsNothing);
    expect(_undo('Fusion de Lidl avec Carrefour'), findsOneWidget);

    await tapOn(tester, find.text('Proton'));
    await tapOn(tester, find.text(Prefs.delete));
    expect(find.text(Prefs.deletePayeeTitle('Proton')), findsOneWidget);
    await tapOn(tester, find.text(Prefs.delete).last);
    expect(find.text('Proton'), findsNothing);

    await tapOn(tester, _label(RegExp('^Annuler')));
    expect(find.text('Proton'), findsOneWidget);
  });

  testApp('a payee left out is no longer suggested', _phone, (tester) async {
    Future<void> type() async {
      await tapOn(tester, _label('Nouvelle opération'));
      await openField(tester, 'Tiers');
      await tester.enterText(
        _field('Rechercher ou saisir un nouveau tiers'),
        'Bio',
      );
      await settle(tester);
    }

    await type();
    expect(find.text('Biocoop'), findsOneWidget);
    await tapOn(tester, _label('Fermer'));
    await tapOn(tester, _label('Annuler'));

    await _open(tester, Prefs.payees);
    await tapOn(tester, find.text('Biocoop'));
    await tapOn(tester, _toggle(Prefs.suggest));
    await tapOn(tester, _label(Prefs.close).last);
    await type();
    expect(find.text('Biocoop'), findsNothing);
  });

  testApp(
    'a desktop merges checked payees and details one beside the list',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text(Prefs.title));
      await tapOn(tester, find.text(Prefs.payees).first);
      await tapOn(tester, find.text('EDF'));
      expect(find.text(Prefs.autoCategory.toUpperCase()), findsOneWidget);
      expect(_inDialog(Prefs.autoCategory.toUpperCase()), findsNothing);
      expect(_field('EDF'), findsWidgets);

      await tapOn(tester, _label(Prefs.selectPayee('Netflix')));
      expect(find.text(Prefs.mergeCount(2)), findsNothing);
      await tapOn(tester, _label(Prefs.selectPayee('Proton')));
      await tapOn(tester, find.text(Prefs.mergeCount(2)));
      await tapOn(tester, find.text('Netflix').last);
      expect(find.text('Proton'), findsNothing);
      expect(_undo('Fusion de Proton avec Netflix'), findsOneWidget);
    },
  );

  testApp(
    'an imported line caught by a rule takes its payee',
    _phone,
    picked: (
      name: 'releve.csv',
      bytes: Uint8List.fromList(
        latin1.encode(
          'Date;Libellé;Montant\r\n18/12/2026;CB LIDL TOULOUSE 18/12;-23,45\r\n',
        ),
      ),
    ),
    (tester) async {
      await tapOn(tester, find.text('Plus'));
      await tapOn(tester, find.text(Prefs.importFile));
      await tapOn(tester, find.text('Parcourir'));
      await tapOn(tester, find.text('Compte courant').first);
      await tapOn(tester, find.text('Continuer'));
      await tapOn(tester, find.text('Voir l’aperçu'));
      expect(find.text('Lidl'), findsOneWidget);
      await tapOn(tester, find.text(ImportLabels.importShort));
      await tapOn(tester, find.text('Ouvrir «\u00A0À valider\u00A0»'));
      final lidl = find.ancestor(
        of: find.text('CB LIDL TOULOUSE 18/12'),
        matching: find.byType(ReviewCard),
      );
      expect(
        find.descendant(of: lidl, matching: find.text('Lidl')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: lidl, matching: find.text('Courses')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: lidl, matching: find.text(Prefs.ruleReason)),
        findsOneWidget,
      );
    },
  );

  final saved = <(String, String)>[];
  testApp(
    'operations and a full backup are exported',
    _phone,
    (tester) async {
      saved.clear();
      await _open(tester, Prefs.data);
      expect(find.text(Prefs.ynabDesc), findsOneWidget);
      await tapOn(tester, _label('${Prefs.exportCta} : ${Prefs.exportCsv}'));
      expect(saved.single.$1, 'pecule-operations-2026-12-20.csv');
      expect(saved.single.$2, contains('Date;Compte;Tiers;Catégorie'));
      expect(
        saved.single.$2,
        contains('2026-12-15;Compte courant;La Table du Canal;Restaurants'),
      );
      expect(
        find.text(Prefs.exported('pecule-operations-2026-12-20.csv')),
        findsOneWidget,
      );

      await tapOn(tester, _label('${Prefs.exportCta} : ${Prefs.exportJson}'));
      final json = jsonDecode(saved.last.$2) as Map<String, Object?>;
      expect(json['format'], 'pecule-backup');
      expect((json['tables']! as Map)['payees'], hasLength(5));
    },
    overrides: [
      fileSaverProvider.overrideWithValue((name, content) async {
        saved.add((name, content));
        return name;
      }),
    ],
  );

  testApp('erasing the budget asks for its name, then starts over', _phone, (
    tester,
  ) async {
    await _open(tester, Prefs.data);
    await tapOn(tester, find.text(Prefs.deleteBudgetCta));
    expect(find.text(Prefs.deleteBudgetTitle('Budget perso')), findsOneWidget);
    await tapOn(tester, find.text(Prefs.deleteBudgetConfirm));
    expect(find.text(Prefs.deleteBudgetTitle('Budget perso')), findsOneWidget);

    await tester.enterText(_field('Budget perso'), 'Budget perso');
    await settle(tester);
    await tapOn(tester, find.text(Prefs.deleteBudgetConfirm));
    expect(find.text('Créer un budget sur cet appareil'), findsOneWidget);
  });

  testApp('a budget set up here, once erased, is set up again', _phone, (
    tester,
  ) async {
    await setUpBudget(tester);
    await _open(tester, Prefs.data);
    await tapOn(tester, find.text(Prefs.deleteBudgetCta));
    await tester.enterText(_field(Prefs.untitled), Prefs.untitled);
    await settle(tester);
    await tapOn(tester, find.text(Prefs.deleteBudgetConfirm));
    expect(find.text('Créer un budget sur cet appareil'), findsOneWidget);
  }, seed: false);

  late Directory backups;
  setUp(() async {
    backups = await Directory.systemTemp.createTemp('pecule-test-backups');
    addTearDown(() => backups.delete(recursive: true));
  });

  testApp('a backup is taken at launch and restored from the list', _phone, (
    tester,
  ) async {
    await _open(tester, Prefs.devices);
    await _io(tester, find.text('Aujourd’hui à 00:00'));
    expect(find.text('Aujourd’hui à 00:00'), findsOneWidget);
    final files = await tester.runAsync(() => listBackups(backups));
    expect(files!.single.path, endsWith('pecule-2026-12-20-000000.json'));

    await tapOn(tester, _label(Prefs.backHome));
    await tapOn(tester, find.text(Prefs.categories));
    await tapOn(tester, _label('Supprimer Loyer'));
    await tapOn(tester, find.text('Supprimer'));
    expect(_field('Loyer'), findsNothing);

    await tapOn(tester, _label(Prefs.backHome));
    await tapOn(tester, find.text(Prefs.devices));
    await tapOn(tester, find.text(Prefs.restoreCta));
    await _io(tester, find.text('pecule-2026-12-20-000000.json'));
    await tapOn(tester, find.text('pecule-2026-12-20-000000.json'));
    final title = find.text(
      Prefs.restoreTitle('pecule-2026-12-20-000000.json'),
    );
    await _io(tester, title);
    expect(title, findsOneWidget);
    await tapOn(tester, find.text(Prefs.restoreConfirm).last);
    await _io(tester, find.text(Prefs.restored));
    expect(find.text(Prefs.restored), findsOneWidget);
    expect(_undo('Restauration d’une sauvegarde'), findsOneWidget);

    clock = DateTime(2026, 12, 20, 9, 30);
    await tapOn(tester, find.text(Prefs.backupCta));
    await _io(tester, find.text(Prefs.backupDone));
    expect(find.text(Prefs.backupDone), findsOneWidget);
    expect(find.text('Aujourd’hui à 09:30'), findsOneWidget);
    expect(await tester.runAsync(() => listBackups(backups)), hasLength(2));

    await _open(tester, Prefs.categories);
    expect(_field('Loyer'), findsOneWidget);
  }, backups: () => backups);

  testApp('the copies of a deleted budget can still be restored', _phone, (
    tester,
  ) async {
    await _open(tester, Prefs.devices);
    await _io(tester, find.text('Aujourd’hui à 00:00'));
    const old = 'pecule-2026-01-02-000000.json';
    await tester.runAsync(() async {
      final folder = Directory('${backups.path}/pecule-1');
      await folder.create();
      final copy = (await listBackups(backups)).single;
      await copy.copy('${folder.path}/$old');
    });
    await tapOn(tester, find.text(Prefs.restoreCta));
    await _io(tester, find.text(old));
    expect(find.text(Prefs.restoreFrom(null)), findsOneWidget);
    await tapOn(tester, find.text(old));
    await _io(tester, find.text(Prefs.restoreTitle(old)));
    await tapOn(tester, find.text(Prefs.restoreConfirm).last);
    await _io(tester, find.text(Prefs.restored));
    expect(find.text(Prefs.restored), findsOneWidget);
  }, backups: () => backups);

  testApp(
    'a file that is not a backup is refused',
    _phone,
    (tester) async {
      await _open(tester, Prefs.devices);
      await tapOn(tester, find.text(Prefs.restoreCta));
      expect(find.text(Prefs.restoreNone), findsOneWidget);
      await tapOn(tester, find.text(Prefs.restoreOther));
      await _io(tester, find.text(Prefs.restoreBad));
      expect(find.text(Prefs.restoreBad), findsOneWidget);
    },
    overrides: [
      backupPickerProvider.overrideWithValue(
        () async => (name: 'x.json', bytes: Uint8List.fromList([1, 2])),
      ),
    ],
  );

  /// A key of the password « correct », cheap to derive again.
  Future<BackupKey> lightKey() => BackupKey.derive('correct', {
    'salt': 'c2Vs',
    'memory': 64,
    'iterations': 1,
    'parallelism': 1,
  });

  String? exported;

  testApp(
    'backups are encrypted with a password, the CSV export is not',
    _phone,
    (tester) async {
      Future<List<bool>> sealed() async => (await tester.runAsync(
        () async => [
          for (final f in await listBackups(backups))
            isSealed(readBackup(await f.readAsBytes())),
        ],
      ))!;

      Future<void> backUp() async {
        clock = clock.add(const Duration(hours: 1));
        await tapOn(tester, find.text(Prefs.devices));
        await tapOn(
          tester,
          find.descendant(
            of: find.widgetWithText(SettingRow, Prefs.backupNow),
            matching: find.byType(RowButton),
          ),
        );
        await _io(tester, find.text(Prefs.backupWhen(clock, clock)));
        await tapOn(tester, _label(Prefs.backHome));
      }

      await _open(tester, Prefs.security);
      expect(find.text(Prefs.backupPassword), findsNothing);
      await tapOn(tester, _toggle(Prefs.encryptBackups));
      expect(find.text(Prefs.setPasswordText), findsOneWidget);
      await tester.enterText(_code(Prefs.password), 'court');
      await tester.enterText(_code(Prefs.passwordAgain), 'court');
      await tapOn(tester, find.text(Prefs.passwordSave));
      expect(find.text(Prefs.passwordShort), findsOneWidget);
      await tester.enterText(_code(Prefs.password), 'mot de passe');
      await tapOn(tester, find.text(Prefs.passwordSave));
      expect(find.text(Prefs.passwordDiffers), findsOneWidget);
      await tester.enterText(_code(Prefs.passwordAgain), 'mot de passe');
      await tapOn(tester, find.text(Prefs.passwordSave));
      await _io(tester, find.text(Prefs.backupPassword));
      expect(find.text(Prefs.backupPassword), findsOneWidget);
      await tapOn(tester, _label(Prefs.backHome));

      await backUp();
      expect(await sealed(), [true, false]);

      await tapOn(tester, find.text(Prefs.data));
      expect(find.text(Prefs.exportJsonSealed), findsOneWidget);
      await tapOn(tester, _label('${Prefs.exportCta} : ${Prefs.exportJson}'));
      expect(isSealed(readBackup(utf8.encode(exported!))), isTrue);
      await tapOn(tester, _label('${Prefs.exportCta} : ${Prefs.exportCsv}'));
      expect(exported, contains(Prefs.csvHeader.first));
      await tapOn(tester, _label(Prefs.backHome));

      await tapOn(tester, find.text(Prefs.security));
      await tapOn(tester, _toggle(Prefs.encryptBackups));
      await tapOn(tester, find.text(Prefs.stopEncryptingConfirm));
      expect(find.text(Prefs.backupPassword), findsNothing);
      await tapOn(tester, _label(Prefs.backHome));
      await backUp();
      expect(await sealed(), [false, true, false]);
    },
    backups: () => backups,
    overrides: [
      fileSaverProvider.overrideWithValue((name, content) async {
        exported = content;
        return name;
      }),
    ],
  );

  PickedFile? sealedFile;

  testApp(
    'an encrypted backup asks for its password',
    _phone,
    (tester) async {
      Future<void> pick() async {
        await tapOn(tester, find.text(Prefs.restoreCta));
        await tapOn(tester, find.text(Prefs.restoreOther));
      }

      sealedFile = await tester.runAsync(() async {
        final db = AppDatabase(NativeDatabase.memory());
        final repo = BudgetRepository(db, await Journal.open(db));
        await repo.finishSetup(['Vacances']);
        final text = await backupText(await repo.snapshot(), await lightKey());
        await db.close();
        return (name: 'copie.json', bytes: utf8.encode(text));
      });
      await _open(tester, Prefs.devices);
      await pick();
      expect(find.text(Prefs.restoreSealedText), findsOneWidget);
      await tester.enterText(_code(Prefs.password), 'faux');
      await tapOn(tester, find.text(Prefs.restoreOpen));
      await _io(tester, find.text(Prefs.wrongPassword));
      expect(find.text(Prefs.wrongPassword), findsOneWidget);
      await tester.enterText(_code(Prefs.password), 'correct');
      await tapOn(tester, find.text(Prefs.restoreOpen));
      final title = find.text(Prefs.restoreTitle('copie.json'));
      await _io(tester, title);
      await tapOn(tester, find.text(Prefs.restoreConfirm).last);
      await _io(tester, find.text(Prefs.restored));
      expect(find.text(Prefs.restored), findsOneWidget);

      // Giving up leaves everything as it was.
      await pick();
      await tapOn(tester, _label(CommonLabels.close));
      expect(title, findsNothing);

      final whole = sealedFile!.bytes;
      sealedFile = (
        name: 'copie.json',
        bytes: Uint8List.sublistView(whole, 0, whole.length - 9),
      );
      await pick();
      expect(find.text(Prefs.restoreSealedText), findsNothing);
      expect(find.text(Prefs.restoreDamaged), findsOneWidget);
      await _open(tester, Prefs.categories);
      expect(_field('Vacances'), findsOneWidget);
    },
    overrides: [backupPickerProvider.overrideWithValue(() async => sealedFile)],
  );

  testApp('the app locks with a code when it comes back', _phone, (
    tester,
  ) async {
    await _open(tester, Prefs.security);
    expect(find.text(Prefs.lockAfter), findsNothing);
    await tapOn(tester, _toggle(Prefs.lock));
    await tester.enterText(_code(Prefs.code), '12');
    await tester.enterText(_code(Prefs.codeAgain), '12');
    await tapOn(tester, find.text(Prefs.codeSave));
    expect(find.text(Prefs.codeShort), findsOneWidget);
    await tester.enterText(_code(Prefs.code), '1234');
    await tester.enterText(_code(Prefs.codeAgain), '1235');
    await tapOn(tester, find.text(Prefs.codeSave));
    expect(find.text(Prefs.codeDiffers), findsOneWidget);
    await tester.enterText(_code(Prefs.codeAgain), '1234');
    await tapOn(tester, find.text(Prefs.codeSave));
    expect(find.text(Prefs.lockAfter), findsOneWidget);

    void away(Duration time) {
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
      clock = clock.add(time);
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }

    // Under the delay chosen, one minute, the app stays open.
    away(const Duration(seconds: 30));
    await settle(tester);
    expect(find.text(Prefs.locked), findsNothing);

    away(const Duration(minutes: 2));
    await settle(tester);
    expect(find.text(Prefs.locked), findsOneWidget);
    expect(find.text(Prefs.lockAfter), findsNothing);
    await tester.enterText(_code(Prefs.code), '9999');
    await tapOn(tester, find.text(Prefs.unlock));
    expect(find.text(Prefs.wrongCode), findsOneWidget);
    await tester.enterText(_code(Prefs.code), '1234');
    await tapOn(tester, find.text(Prefs.unlock));
    expect(find.text(Prefs.locked), findsNothing);
    expect(find.text(Prefs.lockAfter), findsOneWidget);

    await tapOn(tester, _toggle(Prefs.lock));
    await tester.enterText(_code(Prefs.code), '0000');
    await tapOn(tester, find.text(Prefs.removeConfirm));
    expect(find.text(Prefs.wrongCode), findsOneWidget);
    await tester.enterText(_code(Prefs.code), '1234');
    await tapOn(tester, find.text(Prefs.removeConfirm));
    expect(find.text(Prefs.lockAfter), findsNothing);
  });

  testApp(
    'the lock covers a panel left open, which is back once unlocked',
    _phone,
    (tester) async {
      Future<void> back() async {
        await tester.binding.handlePopRoute();
        await settle(tester);
      }

      await tester.enterText(_code(Prefs.code), '2468');
      await tapOn(tester, find.text(Prefs.unlock));
      await _open(tester, Prefs.security);
      await tapOn(tester, _toggle(Prefs.lock));
      expect(find.text(Prefs.removeCodeText), findsOneWidget);

      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await settle(tester);
      expect(find.text(Prefs.locked), findsOneWidget);
      expect(find.text(Prefs.removeCodeText), findsNothing);

      await back();
      expect(find.text(Prefs.locked), findsOneWidget);

      await tester.enterText(_code(Prefs.code), '2468');
      await tapOn(tester, find.text(Prefs.unlock));
      expect(find.text(Prefs.locked), findsNothing);
      expect(find.text(Prefs.removeCodeText), findsOneWidget);

      await back();
      expect(find.text(Prefs.removeCodeText), findsNothing);
    },
    prefs: {
      'lock_salt': 'sel',
      'lock_hash': lockDigest('2468', 'sel'),
      'lock_after': 'now',
    },
  );

  var asked = 0;
  late Future<bool> Function() biometrics;
  setUp(() => asked = 0);
  final biometricOverrides = [
    biometricPromptProvider.overrideWithValue(() {
      asked++;
      return biometrics();
    }),
  ];

  testApp(
    'biometrics are offered once the app locks, and tried when turned on',
    _phone,
    (tester) async {
      await _open(tester, Prefs.security);
      expect(find.text(Prefs.biometrics), findsNothing);
      await tapOn(tester, _toggle(Prefs.lock));
      await tester.enterText(_code(Prefs.code), '1234');
      await tester.enterText(_code(Prefs.codeAgain), '1234');
      await tapOn(tester, find.text(Prefs.codeSave));

      bool on() => tester
          .widget<ToggleRow>(find.widgetWithText(ToggleRow, Prefs.biometrics))
          .value;
      expect(on(), isFalse);
      biometrics = () async => false;
      await tapOn(tester, _toggle(Prefs.biometrics));
      expect(on(), isFalse);
      expect(find.text(Prefs.biometricsFailed), findsOneWidget);
      biometrics = () async => true;
      await tapOn(tester, _toggle(Prefs.biometrics));
      expect(on(), isTrue);
      expect(asked, 2);

      // A new code does not bring them back on its own.
      await tapOn(tester, _toggle(Prefs.lock));
      await tester.enterText(_code(Prefs.code), '1234');
      await tapOn(tester, find.text(Prefs.removeConfirm));
      await tapOn(tester, _toggle(Prefs.lock));
      await tester.enterText(_code(Prefs.code), '1234');
      await tester.enterText(_code(Prefs.codeAgain), '1234');
      await tapOn(tester, find.text(Prefs.codeSave));
      expect(on(), isFalse);
    },
    overrides: biometricOverrides,
    biometrics: true,
  );

  final code = {'lock_salt': 'sel', 'lock_hash': lockDigest('2468', 'sel')};
  final locked = {...code, 'lock_after': 'now', 'biometrics': 'true'};

  testApp(
    'biometrics are not offered on a device without any',
    _phone,
    (tester) async {
      await tester.enterText(_code(Prefs.code), '2468');
      await tapOn(tester, find.text(Prefs.unlock));
      await _open(tester, Prefs.security);
      expect(find.text(Prefs.lockAfter), findsOneWidget);
      expect(find.text(Prefs.biometrics), findsNothing);
    },
    prefs: locked,
    overrides: [biometricPromptProvider.overrideWithValue(() async => false)],
  );

  late Completer<bool> prompt;

  testApp(
    'biometrics unlock, once per lock, with the code as the fallback',
    _phone,
    (tester) async {
      void go(List<AppLifecycleState> states) =>
          states.forEach(tester.binding.handleAppLifecycleStateChanged);
      const leave = [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ];
      const comeBack = [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ];

      // The sheet of the system only takes the focus away.
      expect(asked, 1);
      go([AppLifecycleState.inactive]);
      prompt.complete(false);
      go([AppLifecycleState.resumed]);
      await settle(tester);
      expect(find.text(Prefs.locked), findsOneWidget);
      expect(asked, 1);

      prompt = Completer();
      await tapOn(tester, find.text(Prefs.biometrics));
      expect(asked, 2);
      prompt.complete(true);
      await settle(tester);
      expect(find.text(Prefs.locked), findsNothing);

      // Some prompts pause the app, and answer before it is back.
      prompt = Completer();
      go([...leave, ...comeBack]);
      await settle(tester);
      expect(find.text(Prefs.locked), findsOneWidget);
      expect(asked, 3);
      go(leave);
      prompt.complete(true);
      await settle(tester);
      go(comeBack);
      await settle(tester);
      expect(find.text(Prefs.locked), findsNothing);
      expect(asked, 3);

      prompt = Completer();
      go([...leave, ...comeBack]);
      await settle(tester);
      expect(asked, 4);
      await tester.enterText(_code(Prefs.code), '2468');
      await tapOn(tester, find.text(Prefs.unlock));
      expect(find.text(Prefs.locked), findsNothing);
      prompt.complete(false);
      await settle(tester);
      expect(find.text(Prefs.locked), findsNothing);
    },
    prepare: (_) async {
      prompt = Completer();
      biometrics = () => prompt.future;
    },
    prefs: locked,
    overrides: biometricOverrides,
    biometrics: true,
  );

  final hidden = <bool>[];
  var blocks = false;
  setUp(hidden.clear);
  final switcherOverrides = [
    appSwitcherHiderProvider.overrideWithValue((on) async => hidden.add(on)),
    switcherBlocksScreenshotsProvider.overrideWith((ref) => blocks),
  ];

  testApp('the content is hidden from the app switcher at will', _phone, (
    tester,
  ) async {
    await _open(tester, Prefs.security);
    expect(hidden, isEmpty);
    expect(
      find.text(Prefs.hideInSwitcherDesc(blocksScreenshots: false)),
      findsOneWidget,
    );
    await tapOn(tester, _toggle(Prefs.hideInSwitcher));
    expect(hidden, [true]);
    await tapOn(tester, _toggle(Prefs.hideInSwitcher));
    expect(hidden, [true, false]);
  }, overrides: switcherOverrides);

  testApp(
    'the content stays hidden after a restart, screenshots with it if need be',
    _phone,
    (tester) async {
      expect(hidden, [true]);
      await _open(tester, Prefs.security);
      expect(
        find.text(Prefs.hideInSwitcherDesc(blocksScreenshots: true)),
        findsOneWidget,
      );
    },
    prepare: (_) async => blocks = true,
    prefs: const {'hide_in_switcher': 'true'},
    overrides: switcherOverrides,
  );

  testApp(
    'a computer offers neither biometrics nor hiding from the switcher',
    _desktop,
    (tester) async {
      await tester.enterText(_code(Prefs.code), '2468');
      await tapOn(tester, find.text(Prefs.unlock));
      await tapOn(tester, find.text('Réglages'));
      await tapOn(tester, find.text(Prefs.security).first);
      expect(find.text(Prefs.lockAfter), findsOneWidget);
      expect(find.text(Prefs.biometrics), findsNothing);
      expect(find.text(Prefs.hideInSwitcher), findsNothing);
    },
    platform: TargetPlatform.linux,
    prefs: {...locked, 'biometrics': 'false'},
    biometrics: true,
  );

  testApp('the code fields keep the keyboard from learning the code', _phone, (
    tester,
  ) async {
    /// What the keyboard is told about the code field [label] once it is
    /// focused.
    Future<Map<Object?, Object?>> keyboardFor(String label) async {
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      tester.testTextInput.log.clear();
      await tester.tap(_code(label));
      await tester.pump();
      final attach = tester.testTextInput.log.lastWhere(
        (call) => call.method == 'TextInput.setClient',
      );
      return (attach.arguments as List)[1] as Map<Object?, Object?>;
    }

    void expectSecret(Map<Object?, Object?> config) {
      expect(config['obscureText'], isTrue);
      expect(config['autocorrect'], isFalse);
      expect(config['enableSuggestions'], isFalse);
      expect(config['enableIMEPersonalizedLearning'], isFalse);
      expect((config['inputType'] as Map)['name'], 'TextInputType.number');
    }

    await _open(tester, Prefs.security);
    await tapOn(tester, _toggle(Prefs.lock));
    expectSecret(await keyboardFor(Prefs.codeAgain));
    expectSecret(await keyboardFor(Prefs.code));
    await tester.enterText(_code(Prefs.code), '1234');
    await tester.enterText(_code(Prefs.codeAgain), '1234');
    await tapOn(tester, find.text(Prefs.codeSave));

    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
    clock = clock.add(const Duration(minutes: 2));
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    expect(find.text(Prefs.locked), findsOneWidget);
    expectSecret(await keyboardFor(Prefs.code));
    await tester.enterText(_code(Prefs.code), '1234');
    await tapOn(tester, find.text(Prefs.unlock));

    await tapOn(tester, _toggle(Prefs.lock));
    expect(find.text(Prefs.removeConfirm), findsOneWidget);
    expectSecret(await keyboardFor(Prefs.code));
  });

  testApp('a locked app opens on its lock screen', _phone, (tester) async {
    expect(find.text(Prefs.locked), findsOneWidget);
    expect(find.text(formatCents(18400)), findsNothing);
    await tester.enterText(_code(Prefs.code), '2468');
    await tapOn(tester, find.text(Prefs.unlock));
    expect(find.text(formatCents(18400)), findsOneWidget);
  }, prefs: code);

  final opened = <Uri>[];
  var opens = true;

  testApp(
    'about gives the version and opens the links',
    _phone,
    (tester) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      final pubspec = await tester.runAsync(
        () => File('pubspec.yaml').readAsString(),
      );
      expect(pubspec, contains('version: $appVersion+'));

      await _open(tester, Prefs.about);
      expect(find.text(appVersion), findsOneWidget);
      await tapOn(tester, _label('${Prefs.openLink} : ${Prefs.source}'));
      expect(opened, [Uri.parse(sourceUrl)]);
      expect(copied, isEmpty);
      expect(find.text(Prefs.linkCopied), findsNothing);

      // Nothing on the device opens it: the address is copied instead.
      opens = false;
      await tapOn(tester, _label('${Prefs.openLink} : ${Prefs.releases}'));
      expect(opened.last, Uri.parse(releasesUrl));
      expect(copied, [releasesUrl]);
      expect(find.text(Prefs.linkCopied), findsOneWidget);
    },
    overrides: [
      linkOpenerProvider.overrideWithValue((uri) async {
        opened.add(uri);
        return opens;
      }),
    ],
  );

  testApp('the language section offers French and the amount formats', _phone, (
    tester,
  ) async {
    await _open(tester, Prefs.language);
    expect(find.text(Prefs.french), findsOneWidget);
    expect(find.text(percent0(100)), findsOneWidget);
    await tapOn(
      tester,
      _label('Format des nombres\u00A0: 1\u202F234,56. Modifier'),
    );
    await tapOn(tester, find.text('1.234,56'));
    await tapOn(tester, _tab('Budget'));
    expect(find.text('184,00\u00A0€'), findsOneWidget);
    await tapOn(tester, _tab('Comptes'));
    expect(find.text('6.497,86\u00A0€'), findsWidgets);
  });

  testApp('a tablet lists the sections beside the one open', _tablet, (
    tester,
  ) async {
    await tapOn(tester, find.text('Réglages'));
    expect(_label(Prefs.sections), findsOneWidget);
    expect(find.text(Prefs.budgetSummary), findsOneWidget);
    await tapOn(tester, find.text(Prefs.categories));
    expect(find.text('5 groupes · 18 catégories'), findsOneWidget);
    expect(find.text(Prefs.dragTouch), findsOneWidget);
    // The hint ends the line of the buttons when there is room.
    expect(
      tester.getCenter(find.text(Prefs.dragTouch)).dy,
      closeTo(tester.getCenter(find.text(Prefs.addGroup)).dy, 1),
    );
    // The goal of each category shows on a wide screen.
    expect(find.text('720,00\u00A0€ chaque mois'), findsOneWidget);

    // Beside the list, a payee's detail would leave the names no room.
    await tapOn(tester, find.text(Prefs.payees));
    await tapOn(tester, find.text('EDF'));
    expect(_inDialog(Prefs.autoCategory.toUpperCase()), findsOneWidget);
    await tapOn(tester, _label(Prefs.close).last);
    expect(find.text(Prefs.autoCategory.toUpperCase()), findsNothing);
  });

  testApp('every section fits a 320 px wide phone', const Size(320, 640), (
    tester,
  ) async {
    await tapOn(tester, find.text('Plus'));
    for (final s in SettingsSection.values) {
      await scrollToTop(tester);
      await tapOn(tester, find.text(s.title).first);
      for (var i = 0; i < 4; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
        await settle(tester);
      }
      await tapOn(tester, _label(Prefs.backHome));
    }

    await tapOn(tester, find.text(Prefs.payees));
    await tapOn(tester, find.text('Carrefour City'));
    expect(find.text(Prefs.mergeWith), findsOneWidget);
    await tapOn(tester, _label(Prefs.close).last);
    await tapOn(tester, _label(Prefs.backHome));

    // Four options go on two lines rather than out of sight.
    await tapOn(tester, find.text(Prefs.display));
    // Scrolled down by hand: ensureVisible would also scroll an option
    // hidden sideways into view.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -1000));
    await settle(tester);
    expect(tester.getRect(find.text('Statistiques')).right, lessThan(304));
    await tapOn(tester, find.text('Statistiques'));
    await tapOn(tester, _tab('Budget'));
    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(Prefs.display));
    await tester.ensureVisible(find.text('Statistiques'));
    expect(
      tester.getSemantics(find.text('Statistiques')),
      isSemantics(isSelected: true),
    );
  });

  testApp(
    'setting up again after an erase does not ask for the code again',
    _phone,
    (tester) async {
      await tester.enterText(_code(Prefs.code), '2468');
      await tapOn(tester, find.text(Prefs.unlock));
      await _open(tester, Prefs.data);
      await tapOn(tester, find.text(Prefs.deleteBudgetCta));
      await tester.enterText(_field('Budget perso'), 'Budget perso');
      await settle(tester);
      await tapOn(tester, find.text(Prefs.deleteBudgetConfirm));
      await setUpBudget(tester);
      expect(find.text(Prefs.locked), findsNothing);
      expect(find.text('Plus'), findsOneWidget);
    },
    prefs: code,
  );

  testApp('the budget leads to its categories and back', _phone, (
    tester,
  ) async {
    await tester.scrollUntilVisible(
      find.text(manageCategories),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tapOn(tester, find.text(manageCategories));
    expect(_field('Loyer'), findsOneWidget);
    await tapOn(tester, _label(Prefs.backFrom));
    expect(find.text(formatCents(18400)), findsOneWidget);
  });

  testApp(
    'the desktop budget opens the categories from its tools',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      expect(find.text('Budget perso'), findsOneWidget);
      await tapOn(tester, _label(manageCategories));
      expect(find.text(Prefs.dragPointer), findsOneWidget);
    },
  );
}
