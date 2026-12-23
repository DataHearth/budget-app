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
import 'package:pecule/l10n/l10n.dart';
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

Finder _undo(String label) => _label(l10n.commonUndo(label));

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
    expect(find.text(l10n.settingsOnlyHere), findsOneWidget);
    expect(find.text(l10n.settingsReviewDesc(5)), findsOneWidget);
    expect(_label(RegExp('^À valider, 5 opérations')), findsOneWidget);
    expect(find.text('Prochaine\u00A0: ACME SAS le 28 déc.'), findsOneWidget);
    expect(find.text('$appName $appVersion'), findsOneWidget);
    for (final s in SettingsSection.values) {
      expect(find.text(s.title), findsWidgets);
    }
    expect(find.text('5 groupes · 18 catégories'), findsOneWidget);
    expect(find.text('23 tiers · 5 règles'), findsOneWidget);

    // Without a connection, the bank sync entry says so, and leads to it.
    expect(find.text(l10n.bankNoConnection), findsOneWidget);
    await tapOn(tester, find.text(l10n.commonBankSync));
    expect(find.text(l10n.bankNotConfigured), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel(l10n.commonBack));
    expect(find.text('$appName $appVersion'), findsOneWidget);

    await tapOn(tester, find.text(l10n.commonToReview));
    expect(find.text('5 opérations en attente'), findsOneWidget);

    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(l10n.commonScheduled));
    expect(_label(l10n.scheduledAdd), findsOneWidget);

    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(l10n.commonImportFile));
    expect(find.text('Étape 1 sur 4 · Choisir le fichier'), findsOneWidget);
  });

  testApp('the budget is renamed and its amounts change currency', _phone, (
    tester,
  ) async {
    expect(find.text(formatCents(18400)), findsOneWidget);
    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(l10n.settingsBudgetSummary));
    expect(find.text(l10n.commonBudget), findsWidgets);
    await _submit(tester, _field('Budget perso'), 'Budget du foyer');

    await tapOn(tester, _label('Devise\u00A0: EUR — euro (€). Modifier'));
    await tapOn(tester, find.text('CHF — franc suisse'));
    await tapOn(
      tester,
      _label('Format des nombres\u00A0: 1\u202F234,56. Modifier'),
    );
    await tapOn(tester, find.text('1,234.56'));
    expect(_undo(l10n.commonNumberFormat), findsOneWidget);

    await tapOn(tester, _label(l10n.settingsBackHome));
    expect(find.text('Budget du foyer'), findsOneWidget);
    await tapOn(tester, _tab('Budget'));
    expect(find.text('184.00\u00A0CHF'), findsOneWidget);

    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(l10n.settingsBudgetSummary));
    await tapOn(tester, _undo(l10n.commonNumberFormat));
    await tapOn(tester, _label(RegExp('^Annuler')));
    await tapOn(tester, _tab('Budget'));
    expect(find.text('184,00\u00A0€'), findsOneWidget);
  });

  testApp('the budget month and the week can start on another day', _phone, (
    tester,
  ) async {
    expect(find.text('Décembre 2026'), findsOneWidget);
    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(l10n.settingsBudgetSummary));
    expect(find.text('Votre jour de paie'), findsNothing);
    await tapOn(
      tester,
      _label('${l10n.commonMonthStart}\u00A0: Le 1er. Modifier'),
    );
    await tapOn(tester, find.text('Jour de paie'));
    expect(_undo(l10n.commonMonthStart), findsOneWidget);
    await tapOn(tester, _label('Votre jour de paie\u00A0: Le 25. Modifier'));
    await tapOn(tester, find.text('Le 26'));
    await tapOn(tester, _tab('Budget'));
    expect(find.text('Décembre 2026'), findsOneWidget);
    expect(find.text('26 nov.\u00A0– 25 déc.'), findsOneWidget);

    // From the 18th, the 20 December already belongs to January.
    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(l10n.settingsBudgetSummary));
    await tapOn(tester, _label('Votre jour de paie\u00A0: Le 26. Modifier'));
    await tapOn(tester, find.text('Le 18'));
    await tapOn(tester, _tab('Budget'));
    expect(find.text('Janvier 2027'), findsOneWidget);
    expect(find.text('18 déc.\u00A0– 17 janv.'), findsOneWidget);

    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(l10n.settingsLanguage));
    await tapOn(
      tester,
      _label('${l10n.commonWeekStart}\u00A0: Lundi. Modifier'),
    );
    await tapOn(tester, find.text('Dimanche'));
    expect(_undo(l10n.commonWeekStart), findsOneWidget);
    expect(firstWeekday, DateTime.sunday);

    await tapOn(tester, _undo(l10n.commonWeekStart));
    expect(firstWeekday, DateTime.monday);
  });

  testApp('display choices apply to the whole app', _phone, (tester) async {
    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(find.byType(Meter), findsWidgets);
    await _open(tester, l10n.settingsDisplay);

    await tapOn(tester, find.text('Sombre'));
    expect(app().themeMode, ThemeMode.dark);
    await tapOn(tester, _label('Violet'));
    expect(
      app().theme!.extension<PeculeColors>()!.accent,
      PeculeColors.of(Brightness.light, accent: PeculeAccent.violet).accent,
    );
    await tapOn(tester, find.text('Grande'));
    expect(
      MediaQuery.of(tester.element(find.text(l10n.settingsTextSize))).textScaler
          .scale(10),
      closeTo(11, 0.001),
    );
    // Density is a desktop choice.
    expect(find.text(l10n.settingsDensity), findsNothing);

    await tapOn(tester, _toggle(l10n.settingsBars));
    await tapOn(tester, _tab('Budget'));
    expect(find.byType(Meter), findsNothing);
  });

  testApp('the app opens where chosen, amounts hidden if asked', _phone, (
    tester,
  ) async {
    expect(find.text(l10n.commonStatistics), findsWidgets);
    await tapOn(tester, _tab('Budget'));
    expect(_label('Afficher les montants'), findsOneWidget);
  }, prefs: const {'start': 'reports', 'hide_amounts': 'true'});

  testApp(
    'a compact desktop is denser',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      double control() =>
          Theme.of(tester.element(find.text(l10n.settingsDensity)))
              .extension<PeculeMetrics>()!
              .controlHeight;
      await tapOn(tester, find.text(l10n.commonSettings));
      await tapOn(tester, find.text(l10n.settingsDisplay).first);
      expect(control(), 34);
      await tapOn(tester, find.text('Compacte'));
      expect(control(), 30);
    },
  );

  testApp('categories are hidden, shown again and moved', _phone, (
    tester,
  ) async {
    await _open(tester, l10n.commonCategories);
    expect(
      tester.getTopLeft(find.text(l10n.settingsDragTouch)).dy,
      greaterThan(tester.getBottomLeft(find.text(l10n.commonGroup)).dy),
    );
    await tapOn(tester, _label('Masquer Loyer'));
    expect(_field('Loyer'), findsNothing);
    expect(_undo('Masquage de Loyer'), findsOneWidget);
    await tapOn(tester, _tab('Budget'));
    expect(find.text('Loyer'), findsNothing);

    await _open(tester, l10n.commonCategories);
    await tester.scrollUntilVisible(
      find.text(l10n.settingsHidden),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tapOn(tester, find.text(l10n.settingsHidden));
    await tapOn(tester, _label('Afficher Loyer'));
    await scrollToTop(tester);
    expect(_field('Loyer'), findsOneWidget);

    await tapOn(tester, _label(l10n.settingsMoveAria('Électricité')));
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
      await tapOn(tester, find.text(l10n.commonSettings));
      await tapOn(tester, find.text(l10n.commonCategories).first);
      expect(find.text(l10n.settingsDragPointer), findsOneWidget);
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
      await _open(tester, l10n.settingsPayees);
      await tapOn(tester, find.text('SNCF Connect'));
      await tapOn(tester, find.text(l10n.settingsAddRule));
      await tapOn(
        tester,
        _label(
          '${l10n.settingsRuleWhen}\u00A0: ${Prefs.ruleKind(RuleKind.contains)}. Modifier',
        ),
      );
      await tapOn(tester, find.text(Prefs.ruleKind(RuleKind.regex)));
      PrimaryButton save() => tester.widget(find.byType(PrimaryButton));

      await tester.enterText(_field(l10n.settingsExpressionHint), '(');
      await settle(tester);
      expect(find.text(l10n.settingsBadExpression), findsOneWidget);
      expect(save().onTap, isNull);
      const expression = r'^CB SNCF .* PARIS$';
      await tester.enterText(_field('('), expression);
      await settle(tester);
      expect(find.text(l10n.settingsBadExpression), findsNothing);
      expect(find.text(l10n.settingsRuleCatches(2)), findsOneWidget);

      // The line came on the card: another account catches nothing.
      await tapOn(
        tester,
        _label(
          '${l10n.settingsRuleAccount}\u00A0: ${l10n.commonAllAccounts}. Modifier',
        ),
      );
      await tapOn(tester, find.text('Compte courant').last);
      expect(find.text(l10n.settingsRuleCatches(0)), findsOneWidget);
      await tapOn(
        tester,
        _label('${l10n.settingsRuleAccount}\u00A0: Compte courant. Modifier'),
      );
      await tapOn(tester, find.text('Visa Premier').last);
      expect(find.text(l10n.settingsRuleCatches(2)), findsOneWidget);

      // 64 € is under the minimum, then between the bounds.
      // Both bounds are hinted as optional, the minimum first.
      await tester.enterText(_field(l10n.settingsOptional).first, '100');
      await settle(tester);
      expect(find.text(l10n.settingsRuleCatches(0)), findsOneWidget);
      await tester.enterText(_field(l10n.settingsOptional).last, '50');
      await settle(tester);
      expect(find.text(l10n.settingsBadBounds), findsOneWidget);
      expect(save().onTap, isNull);
      await tester.enterText(_field(l10n.settingsOptional).last, 'abc');
      await settle(tester);
      expect(find.text(l10n.settingsBadAmount), findsOneWidget);
      expect(save().onTap, isNull);
      await tester.enterText(_field(l10n.settingsOptional).last, '100');
      await tester.enterText(_field(l10n.settingsOptional).first, '50');
      await settle(tester);
      expect(find.text(l10n.settingsRuleCatches(2)), findsOneWidget);

      await tapOn(tester, find.text(l10n.commonSave));
      final summary = [
        Prefs.ruleText(RuleKind.regex, expression),
        l10n.settingsRuleOn('Visa Premier'),
        Prefs.ruleAmount(formatCents(5000), formatCents(10000)),
      ].join(' · ');
      expect(find.text(summary), findsOneWidget);

      // Deleted from its own panel.
      await tapOn(tester, _label(l10n.settingsEditRule(summary)));
      await tapOn(tester, find.text(l10n.settingsDeleteRule));
      expect(find.text(summary), findsNothing);
      expect(find.text(l10n.settingsNoRules), findsOneWidget);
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
    await _open(tester, l10n.settingsPayees);
    expect(
      find.text('Courses · libellé contient «\u00A0CARREFOUR CITY\u00A0»'),
      findsOneWidget,
    );
    await tester.enterText(_field(l10n.commonSearchPayee).first, 'zzz');
    await settle(tester);
    expect(find.text(l10n.settingsNoMatch), findsOneWidget);
    await tapOn(tester, find.text(l10n.settingsClearSearch));
    expect(find.text('SNCF Connect'), findsOneWidget);

    await tapOn(tester, find.text('SNCF Connect'));
    expect(find.text(l10n.settingsAutoCategory.toUpperCase()), findsOneWidget);
    expect(find.text(l10n.settingsNoRules), findsOneWidget);
    await tapOn(tester, find.text(l10n.settingsAddRule));
    await tester.enterText(_field(l10n.settingsPatternHint), 'SNCF');
    await settle(tester);
    expect(find.text(l10n.settingsRuleCatches(1)), findsOneWidget);
    expect(find.text('CB SNCF INTERNET PARIS'), findsOneWidget);
    await tapOn(tester, find.text(l10n.commonSave));
    await tapOn(
      tester,
      _label(
        '${l10n.settingsFileUnder}\u00A0: ${l10n.settingsNoDefault}. Modifier',
      ),
    );
    await tapOn(tester, find.text('Transport et carburant'));
    await tapOn(tester, _label(l10n.commonClose).last);
    expect(
      find.text('Transport et carburant · libellé contient «\u00A0SNCF\u00A0»'),
      findsOneWidget,
    );

    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(l10n.commonToReview));
    // The demo's rules filed their own lines.
    Finder card(String payee) =>
        find.ancestor(of: find.text(payee), matching: find.byType(ReviewCard));
    Finder inCard(String payee, String text) =>
        find.descendant(of: card(payee), matching: find.text(text));
    expect(inCard('Carrefour City', 'Courses'), findsOneWidget);
    expect(inCard('Carrefour City', l10n.settingsRuleReason), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('SNCF Connect'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(inCard('SNCF Connect', 'Transport et carburant'), findsOneWidget);
    expect(inCard('SNCF Connect', l10n.settingsRuleReason), findsOneWidget);
    expect(inCard('SNCF Connect', 'CB SNCF INTERNET PARIS'), findsOneWidget);
  });

  testApp('payees are merged and deleted, and come back', _phone, (
    tester,
  ) async {
    await _open(tester, l10n.settingsPayees);
    await tapOn(tester, find.text('Lidl'));
    await tapOn(tester, find.text(l10n.settingsMergeWith));
    expect(find.text(l10n.settingsMergeTitle('Lidl')), findsOneWidget);
    await tapOn(tester, find.text('Carrefour').last);
    expect(find.text('Lidl'), findsNothing);
    expect(_undo('Fusion de Lidl avec Carrefour'), findsOneWidget);

    await tapOn(tester, find.text('Proton'));
    await tapOn(tester, find.text(l10n.commonDelete));
    expect(find.text(l10n.settingsDeletePayeeTitle('Proton')), findsOneWidget);
    await tapOn(tester, find.text(l10n.commonDelete).last);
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

    await _open(tester, l10n.settingsPayees);
    await tapOn(tester, find.text('Biocoop'));
    await tapOn(tester, _toggle(l10n.settingsSuggest));
    await tapOn(tester, _label(l10n.commonClose).last);
    await type();
    expect(find.text('Biocoop'), findsNothing);
  });

  testApp(
    'a desktop merges checked payees and details one beside the list',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text(l10n.commonSettings));
      await tapOn(tester, find.text(l10n.settingsPayees).first);
      await tapOn(tester, find.text('EDF'));
      expect(
        find.text(l10n.settingsAutoCategory.toUpperCase()),
        findsOneWidget,
      );
      expect(_inDialog(l10n.settingsAutoCategory.toUpperCase()), findsNothing);
      expect(_field('EDF'), findsWidgets);

      await tapOn(tester, _label(l10n.commonSelect('Netflix')));
      expect(find.text(l10n.settingsMergeCount(2)), findsNothing);
      await tapOn(tester, _label(l10n.commonSelect('Proton')));
      await tapOn(tester, find.text(l10n.settingsMergeCount(2)));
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
      await tapOn(tester, find.text(l10n.commonImportFile));
      await tapOn(tester, find.text('Parcourir'));
      await tapOn(tester, find.text('Compte courant').first);
      await tapOn(tester, find.text('Continuer'));
      await tapOn(tester, find.text('Voir l’aperçu'));
      expect(find.text('Lidl'), findsOneWidget);
      await tapOn(tester, find.text(l10n.commonImport));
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
        find.descendant(of: lidl, matching: find.text(l10n.settingsRuleReason)),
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
      await _open(tester, l10n.settingsData);
      expect(find.text(l10n.settingsYnabDesc), findsOneWidget);
      await tapOn(
        tester,
        _label('${l10n.commonExport} : ${l10n.settingsExportCsv}'),
      );
      expect(saved.single.$1, 'pecule-operations-2026-12-20.csv');
      expect(saved.single.$2, contains('Date;Compte;Tiers;Catégorie'));
      expect(
        saved.single.$2,
        contains('2026-12-15;Compte courant;La Table du Canal;Restaurants'),
      );
      expect(
        find.text(l10n.settingsExported('pecule-operations-2026-12-20.csv')),
        findsOneWidget,
      );

      await tapOn(
        tester,
        _label('${l10n.commonExport} : ${l10n.settingsExportJson}'),
      );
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
    await _open(tester, l10n.settingsData);
    await tapOn(tester, find.text(l10n.settingsDeleteBudgetCta));
    expect(find.text(l10n.settingsDeleteTitle('Budget perso')), findsOneWidget);
    await tapOn(tester, find.text(l10n.settingsDeleteBudgetConfirm));
    expect(find.text(l10n.settingsDeleteTitle('Budget perso')), findsOneWidget);

    await tester.enterText(_field('Budget perso'), 'Budget perso');
    await settle(tester);
    await tapOn(tester, find.text(l10n.settingsDeleteBudgetConfirm));
    expect(find.text('Créer un budget sur cet appareil'), findsOneWidget);
  });

  testApp('a budget set up here, once erased, is set up again', _phone, (
    tester,
  ) async {
    await setUpBudget(tester);
    await _open(tester, l10n.settingsData);
    await tapOn(tester, find.text(l10n.settingsDeleteBudgetCta));
    await tester.enterText(
      _field(l10n.settingsUntitled),
      l10n.settingsUntitled,
    );
    await settle(tester);
    await tapOn(tester, find.text(l10n.settingsDeleteBudgetConfirm));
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
    await _open(tester, l10n.settingsDevices);
    await _io(tester, find.text('Aujourd’hui à 00:00'));
    expect(find.text('Aujourd’hui à 00:00'), findsOneWidget);
    final files = await tester.runAsync(() => listBackups(backups));
    expect(files!.single.path, endsWith('pecule-2026-12-20-000000.json'));

    await tapOn(tester, _label(l10n.settingsBackHome));
    await tapOn(tester, find.text(l10n.commonCategories));
    await tapOn(tester, _label('Supprimer Loyer'));
    await tapOn(tester, find.text('Supprimer'));
    expect(_field('Loyer'), findsNothing);

    await tapOn(tester, _label(l10n.settingsBackHome));
    await tapOn(tester, find.text(l10n.settingsDevices));
    await tapOn(tester, find.text(l10n.commonRestore));
    await _io(tester, find.text('pecule-2026-12-20-000000.json'));
    await tapOn(tester, find.text('pecule-2026-12-20-000000.json'));
    final title = find.text(
      l10n.settingsRestoreTitle('pecule-2026-12-20-000000.json'),
    );
    await _io(tester, title);
    expect(title, findsOneWidget);
    await tapOn(tester, find.text(l10n.commonRestore).last);
    await _io(tester, find.text(l10n.settingsRestored));
    expect(find.text(l10n.settingsRestored), findsOneWidget);
    expect(_undo('Restauration d’une sauvegarde'), findsOneWidget);

    clock = DateTime(2026, 12, 20, 9, 30);
    await tapOn(tester, find.text(l10n.settingsBackupCta));
    await _io(tester, find.text(l10n.settingsBackupDone));
    expect(find.text(l10n.settingsBackupDone), findsOneWidget);
    expect(find.text('Aujourd’hui à 09:30'), findsOneWidget);
    expect(await tester.runAsync(() => listBackups(backups)), hasLength(2));

    await _open(tester, l10n.commonCategories);
    expect(_field('Loyer'), findsOneWidget);
  }, backups: () => backups);

  testApp('the copies of a deleted budget can still be restored', _phone, (
    tester,
  ) async {
    await _open(tester, l10n.settingsDevices);
    await _io(tester, find.text('Aujourd’hui à 00:00'));
    const old = 'pecule-2026-01-02-000000.json';
    await tester.runAsync(() async {
      final folder = Directory('${backups.path}/pecule-1');
      await folder.create();
      final copy = (await listBackups(backups)).single;
      await copy.copy('${folder.path}/$old');
    });
    await tapOn(tester, find.text(l10n.commonRestore));
    await _io(tester, find.text(old));
    expect(find.text(Prefs.restoreFrom(null)), findsOneWidget);
    await tapOn(tester, find.text(old));
    await _io(tester, find.text(l10n.settingsRestoreTitle(old)));
    await tapOn(tester, find.text(l10n.commonRestore).last);
    await _io(tester, find.text(l10n.settingsRestored));
    expect(find.text(l10n.settingsRestored), findsOneWidget);
  }, backups: () => backups);

  testApp(
    'a file that is not a backup is refused',
    _phone,
    (tester) async {
      await _open(tester, l10n.settingsDevices);
      await tapOn(tester, find.text(l10n.commonRestore));
      expect(find.text(l10n.settingsRestoreNone), findsOneWidget);
      await tapOn(tester, find.text(l10n.settingsRestoreOther));
      await _io(tester, find.text(l10n.settingsRestoreBad));
      expect(find.text(l10n.settingsRestoreBad), findsOneWidget);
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
        await tapOn(tester, find.text(l10n.settingsDevices));
        await tapOn(
          tester,
          find.descendant(
            of: find.widgetWithText(SettingRow, l10n.settingsBackupNow),
            matching: find.byType(RowButton),
          ),
        );
        await _io(tester, find.text(Prefs.backupWhen(clock, clock)));
        await tapOn(tester, _label(l10n.settingsBackHome));
      }

      await _open(tester, l10n.settingsSecurity);
      expect(find.text(l10n.settingsBackupPassword), findsNothing);
      await tapOn(tester, _toggle(l10n.settingsEncryptBackups));
      expect(find.text(l10n.settingsSetPasswordText), findsOneWidget);
      await tester.enterText(_code(l10n.settingsPassword), 'court');
      await tester.enterText(_code(l10n.settingsPasswordAgain), 'court');
      await tapOn(tester, find.text(l10n.settingsPasswordSave));
      expect(find.text(l10n.settingsPasswordShort), findsOneWidget);
      await tester.enterText(_code(l10n.settingsPassword), 'mot de passe');
      await tapOn(tester, find.text(l10n.settingsPasswordSave));
      expect(find.text(l10n.settingsPasswordDiffers), findsOneWidget);
      await tester.enterText(_code(l10n.settingsPasswordAgain), 'mot de passe');
      await tapOn(tester, find.text(l10n.settingsPasswordSave));
      await _io(tester, find.text(l10n.settingsBackupPassword));
      expect(find.text(l10n.settingsBackupPassword), findsOneWidget);
      await tapOn(tester, _label(l10n.settingsBackHome));

      await backUp();
      expect(await sealed(), [true, false]);

      await tapOn(tester, find.text(l10n.settingsData));
      expect(find.text(l10n.settingsExportJsonSealed), findsOneWidget);
      await tapOn(
        tester,
        _label('${l10n.commonExport} : ${l10n.settingsExportJson}'),
      );
      expect(isSealed(readBackup(utf8.encode(exported!))), isTrue);
      await tapOn(
        tester,
        _label('${l10n.commonExport} : ${l10n.settingsExportCsv}'),
      );
      expect(
        exported,
        contains(
          [
            l10n.commonDate,
            l10n.commonAccount,
            l10n.commonPayee,
            l10n.commonCategory,
            l10n.commonNote,
            l10n.commonAmount,
            l10n.commonCleared,
            l10n.commonToReview,
          ].first,
        ),
      );
      await tapOn(tester, _label(l10n.settingsBackHome));

      await tapOn(tester, find.text(l10n.settingsSecurity));
      await tapOn(tester, _toggle(l10n.settingsEncryptBackups));
      await tapOn(tester, find.text(l10n.settingsStopEncryptingConfirm));
      expect(find.text(l10n.settingsBackupPassword), findsNothing);
      await tapOn(tester, _label(l10n.settingsBackHome));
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
        await tapOn(tester, find.text(l10n.commonRestore));
        await tapOn(tester, find.text(l10n.settingsRestoreOther));
      }

      sealedFile = await tester.runAsync(() async {
        final db = AppDatabase(NativeDatabase.memory());
        final repo = BudgetRepository(db, await Journal.open(db));
        await repo.finishSetup(['Vacances']);
        final text = await backupText(await repo.snapshot(), await lightKey());
        await db.close();
        return (name: 'copie.json', bytes: utf8.encode(text));
      });
      await _open(tester, l10n.settingsDevices);
      await pick();
      expect(find.text(l10n.settingsRestoreSealedText), findsOneWidget);
      await tester.enterText(_code(l10n.settingsPassword), 'faux');
      await tapOn(tester, find.text(l10n.settingsRestoreOpen));
      await _io(tester, find.text(l10n.settingsWrongPassword));
      expect(find.text(l10n.settingsWrongPassword), findsOneWidget);
      await tester.enterText(_code(l10n.settingsPassword), 'correct');
      await tapOn(tester, find.text(l10n.settingsRestoreOpen));
      final title = find.text(l10n.settingsRestoreTitle('copie.json'));
      await _io(tester, title);
      await tapOn(tester, find.text(l10n.commonRestore).last);
      await _io(tester, find.text(l10n.settingsRestored));
      expect(find.text(l10n.settingsRestored), findsOneWidget);

      // Giving up leaves everything as it was.
      await pick();
      await tapOn(tester, _label(l10n.commonClose));
      expect(title, findsNothing);

      final whole = sealedFile!.bytes;
      sealedFile = (
        name: 'copie.json',
        bytes: Uint8List.sublistView(whole, 0, whole.length - 9),
      );
      await pick();
      expect(find.text(l10n.settingsRestoreSealedText), findsNothing);
      expect(find.text(l10n.settingsRestoreDamaged), findsOneWidget);
      await _open(tester, l10n.commonCategories);
      expect(_field('Vacances'), findsOneWidget);
    },
    overrides: [backupPickerProvider.overrideWithValue(() async => sealedFile)],
  );

  testApp('the app locks with a code when it comes back', _phone, (
    tester,
  ) async {
    await _open(tester, l10n.settingsSecurity);
    expect(find.text(l10n.settingsLockAfter), findsNothing);
    await tapOn(tester, _toggle(l10n.settingsLock));
    await tester.enterText(_code(l10n.settingsCode), '12');
    await tester.enterText(_code(l10n.settingsCodeAgain), '12');
    await tapOn(tester, find.text(l10n.settingsCodeSave));
    expect(find.text(l10n.settingsCodeShort), findsOneWidget);
    await tester.enterText(_code(l10n.settingsCode), '1234');
    await tester.enterText(_code(l10n.settingsCodeAgain), '1235');
    await tapOn(tester, find.text(l10n.settingsCodeSave));
    expect(find.text(l10n.settingsCodeDiffers), findsOneWidget);
    await tester.enterText(_code(l10n.settingsCodeAgain), '1234');
    await tapOn(tester, find.text(l10n.settingsCodeSave));
    expect(find.text(l10n.settingsLockAfter), findsOneWidget);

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
    expect(find.text(l10n.settingsLocked), findsNothing);

    away(const Duration(minutes: 2));
    await settle(tester);
    expect(find.text(l10n.settingsLocked), findsOneWidget);
    expect(find.text(l10n.settingsLockAfter), findsNothing);
    await tester.enterText(_code(l10n.settingsCode), '9999');
    await tapOn(tester, find.text(l10n.settingsUnlock));
    expect(find.text(l10n.settingsWrongCode), findsOneWidget);
    await tester.enterText(_code(l10n.settingsCode), '1234');
    await tapOn(tester, find.text(l10n.settingsUnlock));
    expect(find.text(l10n.settingsLocked), findsNothing);
    expect(find.text(l10n.settingsLockAfter), findsOneWidget);

    await tapOn(tester, _toggle(l10n.settingsLock));
    await tester.enterText(_code(l10n.settingsCode), '0000');
    await tapOn(tester, find.text(l10n.commonRemove));
    expect(find.text(l10n.settingsWrongCode), findsOneWidget);
    await tester.enterText(_code(l10n.settingsCode), '1234');
    await tapOn(tester, find.text(l10n.commonRemove));
    expect(find.text(l10n.settingsLockAfter), findsNothing);
  });

  testApp(
    'the lock covers a panel left open, which is back once unlocked',
    _phone,
    (tester) async {
      Future<void> back() async {
        await tester.binding.handlePopRoute();
        await settle(tester);
      }

      await tester.enterText(_code(l10n.settingsCode), '2468');
      await tapOn(tester, find.text(l10n.settingsUnlock));
      await _open(tester, l10n.settingsSecurity);
      await tapOn(tester, _toggle(l10n.settingsLock));
      expect(find.text(l10n.settingsRemoveCodeText), findsOneWidget);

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
      expect(find.text(l10n.settingsLocked), findsOneWidget);
      expect(find.text(l10n.settingsRemoveCodeText), findsNothing);

      await back();
      expect(find.text(l10n.settingsLocked), findsOneWidget);

      await tester.enterText(_code(l10n.settingsCode), '2468');
      await tapOn(tester, find.text(l10n.settingsUnlock));
      expect(find.text(l10n.settingsLocked), findsNothing);
      expect(find.text(l10n.settingsRemoveCodeText), findsOneWidget);

      await back();
      expect(find.text(l10n.settingsRemoveCodeText), findsNothing);
    },
    prefs: {
      'lock_salt': 'sel',
      'lock_hash': lockDigest('2468', 'sel'),
      'lock_after': 'now',
    },
  );

  /// What was left to the user each time biometrics were asked for.
  final asked = <BiometricFallback>[];
  late Future<bool> Function() biometrics;
  setUp(asked.clear);
  final biometricOverrides = [
    biometricPromptProvider.overrideWithValue((fallback) {
      asked.add(fallback);
      return biometrics();
    }),
  ];
  bool on(WidgetTester tester, String label) =>
      tester.widget<ToggleRow>(find.widgetWithText(ToggleRow, label)).value;

  testApp(
    'biometrics lock the app on their own, once they are recognised',
    _phone,
    (tester) async {
      await _open(tester, l10n.settingsSecurity);
      expect(find.text(l10n.settingsLockBiometricsAlone), findsOneWidget);
      biometrics = () async => false;
      await tapOn(tester, _toggle(l10n.settingsLockBiometrics));
      expect(on(tester, l10n.settingsLockBiometrics), isFalse);
      expect(find.text(l10n.settingsBiometricsFailed), findsOneWidget);
      expect(find.text(l10n.settingsLockAfter), findsNothing);
      biometrics = () async => true;
      await tapOn(tester, _toggle(l10n.settingsLockBiometrics));
      expect(on(tester, l10n.settingsLockBiometrics), isTrue);
      expect(on(tester, l10n.settingsLock), isFalse);
      expect(find.text(l10n.settingsLockAfter), findsOneWidget);
      expect(asked, [BiometricFallback.none, BiometricFallback.none]);

      // The only lock of the app does not go without its owner.
      asked.clear();
      biometrics = () async => false;
      await tapOn(tester, _toggle(l10n.settingsLockBiometrics));
      expect(on(tester, l10n.settingsLockBiometrics), isTrue);
      biometrics = () async => true;
      await tapOn(tester, _toggle(l10n.settingsLockBiometrics));
      expect(on(tester, l10n.settingsLockBiometrics), isFalse);
      expect(find.text(l10n.settingsLockAfter), findsNothing);
      expect(asked, [
        BiometricFallback.deviceLock,
        BiometricFallback.deviceLock,
      ]);
    },
    overrides: biometricOverrides,
    biometrics: true,
  );

  testApp(
    'the code and biometrics come and go without each other',
    _phone,
    (tester) async {
      await _open(tester, l10n.settingsSecurity);
      await tapOn(tester, _toggle(l10n.settingsLockBiometrics));
      await tapOn(tester, _toggle(l10n.settingsLock));
      await tester.enterText(_code(l10n.settingsCode), '1234');
      await tester.enterText(_code(l10n.settingsCodeAgain), '1234');
      await tapOn(tester, find.text(l10n.settingsCodeSave));
      expect(on(tester, l10n.settingsLock), isTrue);
      expect(on(tester, l10n.settingsLockBiometrics), isTrue);
      expect(find.text(l10n.settingsLockBiometricsCode), findsOneWidget);

      await tapOn(tester, _toggle(l10n.settingsLock));
      await tester.enterText(_code(l10n.settingsCode), '1234');
      await tapOn(tester, find.text(l10n.commonRemove));
      expect(on(tester, l10n.settingsLock), isFalse);
      expect(on(tester, l10n.settingsLockBiometrics), isTrue);
      expect(find.text(l10n.settingsLockAfter), findsOneWidget);
    },
    prepare: (_) async => biometrics = () async => true,
    overrides: biometricOverrides,
    biometrics: true,
  );

  final code = {'lock_salt': 'sel', 'lock_hash': lockDigest('2468', 'sel')};
  final locked = {...code, 'lock_after': 'now', 'biometrics': 'true'};

  testApp(
    'without any fingerprint left, the code opens the app and goes last',
    _phone,
    (tester) async {
      await tester.enterText(_code(l10n.settingsCode), '2468');
      await tapOn(tester, find.text(l10n.settingsUnlock));
      await _open(tester, l10n.settingsSecurity);
      expect(find.text(l10n.settingsLockAfter), findsOneWidget);
      expect(find.text(l10n.settingsLockBiometrics), findsNothing);

      // Kept without the code, biometrics would lock the owner out.
      await tapOn(tester, _toggle(l10n.settingsLock));
      await tester.enterText(_code(l10n.settingsCode), '2468');
      await tapOn(tester, find.text(l10n.commonRemove));
      expect(find.text(l10n.settingsLockAfter), findsNothing);
    },
    prefs: locked,
    overrides: [biometricPromptProvider.overrideWithValue((_) async => false)],
  );

  testApp(
    'without a code, biometrics open the app, or the lock of the device',
    _phone,
    (tester) async {
      expect(find.text(l10n.settingsLocked), findsOneWidget);
      expect(find.byType(SecretField), findsNothing);
      expect(find.text(l10n.settingsUseCode), findsNothing);
      expect(asked, [BiometricFallback.deviceLock]);
      expect(find.text(l10n.settingsLockedRefused), findsOneWidget);

      biometrics = () async => true;
      await tapOn(tester, find.text(l10n.settingsUnlock));
      expect(find.text(l10n.settingsLocked), findsNothing);
    },
    prepare: (_) async => biometrics = () async => false,
    prefs: {'biometrics': 'true', 'lock_after': 'now'},
    overrides: biometricOverrides,
    biometrics: true,
  );

  late Completer<bool> prompt;

  testApp(
    'biometrics come first, once per lock, and the code when they fail',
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
      expect(asked, [BiometricFallback.code]);
      expect(_code(l10n.settingsCode), findsNothing);
      go([AppLifecycleState.inactive]);
      prompt.complete(false);
      go([AppLifecycleState.resumed]);
      await settle(tester);
      expect(find.text(l10n.settingsLocked), findsOneWidget);
      expect(_code(l10n.settingsCode), findsOneWidget);
      expect(asked, hasLength(1));

      prompt = Completer();
      await tapOn(tester, find.text(l10n.settingsBiometrics));
      expect(asked, hasLength(2));
      prompt.complete(true);
      await settle(tester);
      expect(find.text(l10n.settingsLocked), findsNothing);

      // Some prompts pause the app, and answer before it is back.
      prompt = Completer();
      go([...leave, ...comeBack]);
      await settle(tester);
      expect(find.text(l10n.settingsLocked), findsOneWidget);
      expect(asked, hasLength(3));
      go(leave);
      prompt.complete(true);
      await settle(tester);
      go(comeBack);
      await settle(tester);
      expect(find.text(l10n.settingsLocked), findsNothing);
      expect(asked, hasLength(3));

      prompt = Completer();
      go([...leave, ...comeBack]);
      await settle(tester);
      expect(asked, hasLength(4));
      expect(_code(l10n.settingsCode), findsNothing);
      await tapOn(tester, find.text(l10n.settingsUseCode));
      await tester.enterText(_code(l10n.settingsCode), '2468');
      await tapOn(tester, find.text(l10n.settingsUnlock));
      expect(find.text(l10n.settingsLocked), findsNothing);
      prompt.complete(false);
      await settle(tester);
      expect(find.text(l10n.settingsLocked), findsNothing);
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
    await _open(tester, l10n.settingsSecurity);
    expect(hidden, isEmpty);
    expect(
      find.text(Prefs.hideInSwitcherDesc(blocksScreenshots: false)),
      findsOneWidget,
    );
    await tapOn(tester, _toggle(l10n.settingsHideInSwitcher));
    expect(hidden, [true]);
    await tapOn(tester, _toggle(l10n.settingsHideInSwitcher));
    expect(hidden, [true, false]);
  }, overrides: switcherOverrides);

  testApp(
    'the content stays hidden after a restart, screenshots with it if need be',
    _phone,
    (tester) async {
      expect(hidden, [true]);
      await _open(tester, l10n.settingsSecurity);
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
      await tester.enterText(_code(l10n.settingsCode), '2468');
      await tapOn(tester, find.text(l10n.settingsUnlock));
      await tapOn(tester, find.text('Réglages'));
      await tapOn(tester, find.text(l10n.settingsSecurity).first);
      expect(find.text(l10n.settingsLockAfter), findsOneWidget);
      expect(find.text(l10n.settingsLockBiometrics), findsNothing);
      expect(find.text(l10n.settingsHideInSwitcher), findsNothing);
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

    await _open(tester, l10n.settingsSecurity);
    await tapOn(tester, _toggle(l10n.settingsLock));
    expectSecret(await keyboardFor(l10n.settingsCodeAgain));
    expectSecret(await keyboardFor(l10n.settingsCode));
    await tester.enterText(_code(l10n.settingsCode), '1234');
    await tester.enterText(_code(l10n.settingsCodeAgain), '1234');
    await tapOn(tester, find.text(l10n.settingsCodeSave));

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
    expect(find.text(l10n.settingsLocked), findsOneWidget);
    expectSecret(await keyboardFor(l10n.settingsCode));
    await tester.enterText(_code(l10n.settingsCode), '1234');
    await tapOn(tester, find.text(l10n.settingsUnlock));

    await tapOn(tester, _toggle(l10n.settingsLock));
    expect(find.text(l10n.commonRemove), findsOneWidget);
    expectSecret(await keyboardFor(l10n.settingsCode));
  });

  testApp('a locked app opens on its lock screen', _phone, (tester) async {
    expect(find.text(l10n.settingsLocked), findsOneWidget);
    expect(find.text(formatCents(18400)), findsNothing);
    await tester.enterText(_code(l10n.settingsCode), '2468');
    await tapOn(tester, find.text(l10n.settingsUnlock));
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

      await _open(tester, l10n.settingsAbout);
      expect(find.text(appVersion), findsOneWidget);
      await tapOn(
        tester,
        _label('${l10n.settingsOpenLink} : ${l10n.settingsSource}'),
      );
      expect(opened, [Uri.parse(sourceUrl)]);
      expect(copied, isEmpty);
      expect(find.text(l10n.settingsLinkCopied), findsNothing);

      // Nothing on the device opens it: the address is copied instead.
      opens = false;
      await tapOn(
        tester,
        _label('${l10n.settingsOpenLink} : ${l10n.settingsReleases}'),
      );
      expect(opened.last, Uri.parse(releasesUrl));
      expect(copied, [releasesUrl]);
      expect(find.text(l10n.settingsLinkCopied), findsOneWidget);
    },
    overrides: [
      linkOpenerProvider.overrideWithValue((uri) async {
        opened.add(uri);
        return opens;
      }),
    ],
  );

  testApp(
    'the language section offers the languages and the amount formats',
    _phone,
    (tester) async {
      await _open(tester, l10n.settingsLanguage);
      expect(find.text(l10n.settingsFrench), findsOneWidget);
      expect(find.text(l10n.settingsEnglish), findsOneWidget);
      expect(find.text(l10n.settingsSystemLanguage), findsOneWidget);
      await tapOn(
        tester,
        _label('Format des nombres\u00A0: 1\u202F234,56. Modifier'),
      );
      await tapOn(tester, find.text('1.234,56'));
      await tapOn(tester, _tab('Budget'));
      expect(find.text('184,00\u00A0€'), findsOneWidget);
      await tapOn(tester, _tab('Comptes'));
      expect(find.text('6.497,86\u00A0€'), findsWidgets);
    },
  );

  testApp('a tablet lists the sections beside the one open', _tablet, (
    tester,
  ) async {
    await tapOn(tester, find.text('Réglages'));
    expect(_label(l10n.settingsSections), findsOneWidget);
    expect(find.text(l10n.settingsBudgetSummary), findsOneWidget);
    await tapOn(tester, find.text(l10n.commonCategories));
    expect(find.text('5 groupes · 18 catégories'), findsOneWidget);
    expect(find.text(l10n.settingsDragTouch), findsOneWidget);
    // The hint ends the line of the buttons when there is room.
    expect(
      tester.getCenter(find.text(l10n.settingsDragTouch)).dy,
      closeTo(tester.getCenter(find.text(l10n.commonGroup)).dy, 1),
    );
    // The goal of each category shows on a wide screen.
    expect(find.text('720,00\u00A0€ chaque mois'), findsOneWidget);

    // Beside the list, a payee's detail would leave the names no room.
    await tapOn(tester, find.text(l10n.settingsPayees));
    await tapOn(tester, find.text('EDF'));
    expect(_inDialog(l10n.settingsAutoCategory.toUpperCase()), findsOneWidget);
    await tapOn(tester, _label(l10n.commonClose).last);
    expect(find.text(l10n.settingsAutoCategory.toUpperCase()), findsNothing);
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
      await tapOn(tester, _label(l10n.settingsBackHome));
    }

    await tapOn(tester, find.text(l10n.settingsPayees));
    await tapOn(tester, find.text('Carrefour City'));
    expect(find.text(l10n.settingsMergeWith), findsOneWidget);
    await tapOn(tester, _label(l10n.commonClose).last);
    await tapOn(tester, _label(l10n.settingsBackHome));

    // Four options go on two lines rather than out of sight.
    await tapOn(tester, find.text(l10n.settingsDisplay));
    // Scrolled down by hand: ensureVisible would also scroll an option
    // hidden sideways into view.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -1000));
    await settle(tester);
    expect(tester.getRect(find.text('Statistiques')).right, lessThan(304));
    await tapOn(tester, find.text('Statistiques'));
    await tapOn(tester, _tab('Budget'));
    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(l10n.settingsDisplay));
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
      await tester.enterText(_code(l10n.settingsCode), '2468');
      await tapOn(tester, find.text(l10n.settingsUnlock));
      await _open(tester, l10n.settingsData);
      await tapOn(tester, find.text(l10n.settingsDeleteBudgetCta));
      await tester.enterText(_field('Budget perso'), 'Budget perso');
      await settle(tester);
      await tapOn(tester, find.text(l10n.settingsDeleteBudgetConfirm));
      await setUpBudget(tester);
      expect(find.text(l10n.settingsLocked), findsNothing);
      expect(find.text('Plus'), findsOneWidget);
    },
    prefs: code,
  );

  testApp('the budget leads to its categories and back', _phone, (
    tester,
  ) async {
    await tester.scrollUntilVisible(
      find.text(l10n.settingsManageCategories),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tapOn(tester, find.text(l10n.settingsManageCategories));
    expect(_field('Loyer'), findsOneWidget);
    await tapOn(tester, _label(l10n.settingsBackFrom));
    expect(find.text(formatCents(18400)), findsOneWidget);
  });

  testApp(
    'the desktop budget opens the categories from its tools',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      expect(find.text('Budget perso'), findsOneWidget);
      await tapOn(tester, _label(l10n.settingsManageCategories));
      expect(find.text(l10n.settingsDragPointer), findsOneWidget);
    },
  );
}
