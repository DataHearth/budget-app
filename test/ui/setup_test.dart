import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/app/budgets.dart';
import 'package:pecule/app/providers.dart';
import 'package:pecule/app/sealed_backup.dart';
import 'package:pecule/budget/budget_math.dart' show BudgetData;
import 'package:pecule/budget/settings.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/data/device_database.dart';
import 'package:pecule/data/journal.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/main.dart';
import 'package:pecule/ui/icons.dart';
import 'package:pecule/ui/labels.dart';
import 'package:pecule/ui/panel.dart';
import 'package:pecule/ui/import/import_screen.dart' show PickedStatement;
import 'package:pecule/ui/onboarding/start_file.dart';

import '../demo_seed.dart';
import '../app/budget_files.dart';
import 'harness.dart';

const _phone = Size(390, 844);
const _tablet = Size(800, 1000);
const _desktop = Size(1280, 824);

Future<void> _setUp(WidgetTester tester) => setUpBudget(tester);

Future<void> _categories(WidgetTester tester) async {
  await tapOn(tester, find.text('Plus'));
  await tapOn(tester, find.text('Catégories'));
}

/// A text field, found by its hint or by what it holds.
Finder _field(String text) => find.widgetWithText(TextField, text);

Finder _sample(String amount) =>
    find.text('${l10n.onboardingSample}$amount', findRichText: true);

/// How wide the space at [index] of the text of [finder] is set, against
/// the digit before it.
double _spaceToDigit(WidgetTester tester, Finder finder, int index) {
  final text = tester.renderObject<RenderParagraph>(finder);
  double width(int at) => text
      .getBoxesForSelection(TextSelection(baseOffset: at, extentOffset: at + 1))
      .fold(0, (sum, box) => sum + box.right - box.left);
  return width(index) / width(index - 1);
}

Finder _icon(String data) =>
    find.byWidgetPredicate((w) => w is PcIcon && w.data == data);

bool _enabled(WidgetTester tester, String label) =>
    tester
        .widget<PrimaryButton>(find.widgetWithText(PrimaryButton, label))
        .onTap !=
    null;

/// What the file dialog hands back.
List<PickedStatement> _picked = const [];

void main() {
  testApp(
    'a new device sets the budget up with its settings and groups',
    _phone,
    (tester) async {
      expect(find.text(appName), findsOneWidget);
      expect(find.bySemanticsLabel(l10n.commonBack), findsNothing);
      await tapOn(tester, find.text(l10n.onboardingCreate));
      expect(find.text('2 sur 5'), findsOneWidget);
      expect(find.text(l10n.onboardingBudgetTitle), findsOneWidget);

      await tester.enterText(_field(l10n.onboardingNameHint), 'Budget de test');
      await tapOn(tester, find.text(currencyLabel(Currency.eur)));
      await tapOn(tester, find.text(currencyLabel(Currency.chf)));
      expect(find.text(currencyLabel(Currency.chf)), findsOneWidget);
      expect(_sample('1\u202F234,56\u00A0CHF'), findsOneWidget);
      await tapOn(tester, find.text('1,234.56'));
      expect(_sample('1,234.56\u00A0CHF'), findsOneWidget);
      await tapOn(tester, find.text('Dimanche'));

      expect(find.text('Votre jour de paie'), findsNothing);
      await tapOn(tester, find.text('Jour de paie'));
      expect(find.text('Votre jour de paie'), findsOneWidget);
      expect(
        find.text('Le mois de décembre ira du 25 novembre au 24 décembre.'),
        findsOneWidget,
      );
      await tapOn(tester, find.text('Le 25'));
      await tapOn(tester, find.text('Le 5'));
      expect(
        find.text('Le mois de décembre ira du 5 décembre au 4 janvier.'),
        findsOneWidget,
      );

      await tapOn(tester, find.text(l10n.commonContinue));
      expect(find.text('3 sur 5'), findsOneWidget);
      expect(find.text(l10n.onboardingGroupsTitle), findsWidgets);
      await tapOn(tester, find.bySemanticsLabel('Retirer Loisirs'));
      expect(find.text('Loisirs'), findsNothing);

      await tapOn(tester, find.text(l10n.commonContinue));
      expect(find.text('4 sur 5'), findsOneWidget);
      expect(find.text(l10n.onboardingBankTitle), findsOneWidget);
      await tapOn(tester, find.text(l10n.onboardingManual));
      expect(find.text('5 sur 5'), findsOneWidget);
      expect(find.text(l10n.onboardingDoneTitle), findsOneWidget);
      expect(
        find.text(
          (l10n.onboardingAddAccounts, l10n.onboardingAddAccountsText).$1,
        ),
        findsOneWidget,
      );
      // The budget exists from here: there is nothing to go back to.
      expect(find.bySemanticsLabel(l10n.commonBack), findsNothing);

      await tapOn(tester, find.text(l10n.onboardingOpen));
      expect(find.text('TOUT EST ATTRIBUÉ'), findsOneWidget);
      expect(moneyFormat, (currency: Currency.chf, style: NumberStyle.english));
      expect(firstWeekday, DateTime.sunday);
      expect(find.text('Décembre 2026'), findsOneWidget);
      expect(find.text('5 déc.\u00A0– 4 janv.'), findsOneWidget);
      // Every group kept waits for its first category.
      expect(find.text('CHARGES FIXES'), findsOneWidget);
      expect(find.text('LOISIRS'), findsNothing);
      expect(find.text(l10n.budgetAddCategory), findsWidgets);

      await tapOn(tester, find.text('Plus'));
      expect(find.text('Budget de test'), findsOneWidget);
      await tapOn(tester, find.text(l10n.commonBudget).first);
      expect(find.text('Jour de paie'), findsOneWidget);
      expect(find.text('Le 5'), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel(l10n.settingsBackHome));
      await tapOn(tester, find.text('Catégories'));
      expect(find.widgetWithText(TextField, 'Charges fixes'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Loisirs'), findsNothing);
    },
    seed: false,
  );

  testApp(
    'the amount of the preview is spaced as the choice above it',
    _phone,
    (tester) async {
      await tapOn(tester, find.text(l10n.onboardingCreate));
      final label = find.text(numberStyleLabel(NumberStyle.french));
      final preview = _sample('1\u202F234,56\u00A0€');
      final at = l10n.onboardingSample.length + 1;
      // A narrow space, in the amount's monospace font as in the text
      // font: a fifth of a digit, not a whole one.
      expect(_spaceToDigit(tester, label, 1), lessThan(0.3));
      expect(_spaceToDigit(tester, preview, at), lessThan(0.3));
      expect(_spaceToDigit(tester, preview, at + 7), lessThan(0.5));
    },
    seed: false,
  );

  testApp('back goes over the steps and keeps what was chosen', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.text(l10n.onboardingCreate));
    expect(_icon(PcIcons.back), findsOneWidget);
    await tester.enterText(_field(l10n.onboardingNameHint), 'Gardé');
    await tapOn(tester, find.text('Autre jour'));
    await tapOn(tester, find.text(l10n.commonContinue));
    await tapOn(tester, find.bySemanticsLabel('Retirer Loisirs'));
    await tapOn(tester, find.bySemanticsLabel(l10n.commonBack));
    expect(find.text('2 sur 5'), findsOneWidget);
    expect(_field('Gardé'), findsOneWidget);
    expect(find.text('Jour de début'), findsOneWidget);

    await tapOn(tester, find.text(l10n.commonContinue));
    // The choice made is still the one picked.
    expect(find.text('Quotidien'), findsOneWidget);
    expect(find.text('Loisirs'), findsNothing);

    // The system's back button goes back a step too, down to the first.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('2 sur 5'), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel(l10n.commonBack));
    expect(find.text('1 sur 5'), findsOneWidget);
    expect(find.bySemanticsLabel(l10n.commonBack), findsNothing);
  }, seed: false);

  testApp('a step slides in from the side the setup moves to', _phone, (
    tester,
  ) async {
    double x() => tester.getTopLeft(find.text(l10n.onboardingBudgetTitle)).dx;
    await tester.tap(find.text(l10n.onboardingCreate));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    final coming = x();
    await settle(tester);
    final still = x();
    expect(coming, greaterThan(still));

    await tapOn(tester, find.text(l10n.commonContinue));
    await tester.tap(find.bySemanticsLabel(l10n.commonBack));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(x(), lessThan(still));
    await settle(tester);
    expect(x(), still);
  }, seed: false);

  testApp(
    'on an Apple device, back is a chevron',
    _phone,
    (tester) async {
      await tapOn(tester, find.text(l10n.onboardingCreate));
      expect(_icon(PcIcons.chevL), findsOneWidget);
      expect(_icon(PcIcons.back), findsNothing);
    },
    seed: false,
    platform: TargetPlatform.iOS,
  );

  testApp(
    'a backup brings the budget it holds',
    _phone,
    (tester) async {
      Future<void> pick() => tapOn(tester, find.text(l10n.commonImportFile));

      late final Uint8List sealed;
      late final BudgetData held;
      final plain = (await tester.runAsync(() async {
        final db = AppDatabase(NativeDatabase.memory());
        final repo = BudgetRepository(db, await Journal.open(db));
        await seedDemoBudget(repo);
        held = await repo.load();
        final bytes = utf8.encode(jsonEncode(await repo.snapshot()));
        final key = await BackupKey.derive('correct', {
          'salt': 'c2Vs',
          'memory': 64,
          'iterations': 1,
          'parallelism': 1,
        });
        sealed = utf8.encode(await sealBackup(utf8.decode(bytes), key));
        await db.close();
        return Uint8List.fromList(bytes);
      }))!;

      // Cut short.
      _picked = [(name: 'x.json', bytes: plain.sublist(0, 400))];
      await pick();
      expect(find.text(l10n.settingsRestoreDamaged), findsOneWidget);

      // Nothing is written before the restore is confirmed.
      _picked = [(name: 'pecule.json', bytes: plain)];
      await pick();
      expect(find.text(l10n.settingsRestoreDamaged), findsNothing);
      expect(find.text(l10n.settingsRestoreTitle('pecule.json')), findsOne);
      expect(
        find.text(
          l10n.onboardingBackupHolds(
            held.accounts.length,
            held.categories.length,
          ),
        ),
        findsOneWidget,
      );
      await tapOn(tester, find.text(l10n.commonCancel));
      expect(find.text(l10n.onboardingCreate), findsOneWidget);

      _picked = [(name: 'chiffree.json', bytes: sealed)];
      await pick();
      expect(find.text(l10n.settingsRestoreSealedText), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'faux');
      await tapOn(tester, find.text(l10n.settingsRestoreOpen));
      expect(find.text(l10n.settingsWrongPassword), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'correct');
      await tapOn(tester, find.text(l10n.settingsRestoreOpen));
      await tapOn(tester, find.text(l10n.commonRestore));

      expect(find.text('2 sur 2'), findsOneWidget);
      expect(find.text(l10n.onboardingDoneTitle), findsOneWidget);
      expect(
        find.text(l10n.onboardingAssignText(formatCents(18400))),
        findsOneWidget,
      );
      expect(find.text(l10n.onboardingReview), findsOneWidget);

      await tapOn(tester, find.text(l10n.onboardingOpen));
      expect(find.text('Loyer'), findsOneWidget);
      await tapOn(tester, find.text('Plus'));
      expect(find.text('Budget perso'), findsOneWidget);
    },
    seed: false,
    overrides: [startFilePickerProvider.overrideWithValue(() async => _picked)],
  );

  testApp(
    'a bank statement starts a budget and waits for its account',
    _phone,
    (tester) async {
      _picked = [
        (name: 'photo.jpg', bytes: Uint8List.fromList([0xFF, 0xD8, 0, 1])),
      ];
      await tapOn(tester, find.text(l10n.commonImportFile));
      expect(find.text(l10n.onboardingFileUnknown), findsOneWidget);

      _picked = const [];
      await tapOn(tester, find.text(l10n.commonImportFile));
      expect(find.text(l10n.onboardingFileUnknown), findsOneWidget);

      _picked = [
        (
          name: 'releve.csv',
          bytes: utf8.encode('Date;Libellé;Montant\n05/12/2026;Pain;-1,20\n'),
        ),
      ];
      await tapOn(tester, find.text(l10n.commonImportFile));
      expect(find.text(l10n.importNoAccount), findsOneWidget);
      final repo = await ProviderScope.containerOf(
        tester.element(find.text(l10n.importNoAccount)),
      ).read(repositoryProvider.future);
      await tester.runAsync(() => repo.createAccount('Courant', kind: 'cash'));
      await settle(tester);
      // The file is still there, once an account can take it.
      expect(find.text(l10n.importNoAccount), findsNothing);
      expect(find.textContaining('releve.csv'), findsOneWidget);
      expect(_enabled(tester, l10n.commonContinue), isTrue);

      await tapOn(tester, find.text(l10n.commonBudget));
      expect(find.text('CHARGES FIXES'), findsOneWidget);
    },
    seed: false,
    overrides: [startFilePickerProvider.overrideWithValue(() async => _picked)],
  );

  testApp('the bank step leads to bank sync', _phone, (tester) async {
    await tapOn(tester, find.text(l10n.onboardingCreate));
    await tapOn(tester, find.text(l10n.commonContinue));
    await tapOn(tester, find.text(l10n.commonContinue));
    await tapOn(tester, find.text(l10n.commonConnectBank));
    expect(find.text(l10n.bankAppIntro), findsOneWidget);
    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text('Catégories'));
    expect(find.widgetWithText(TextField, 'Quotidien'), findsOneWidget);
  }, seed: false);

  testApp('the bank step leads to the import of a file', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.text(l10n.onboardingCreate));
    await tapOn(tester, find.text(l10n.commonContinue));
    await tapOn(tester, find.text(l10n.commonContinue));
    await tapOn(tester, find.text(l10n.commonImportFile));
    expect(find.text(l10n.importNoAccount), findsOneWidget);
  }, seed: false);

  testApp(
    'the setup fits a desktop window',
    _desktop,
    (tester) async {
      expect(find.text('LE FONCTIONNEMENT DE PÉCULE'), findsOneWidget);
      expect(find.bySemanticsLabel(l10n.onboardingMethod), findsOneWidget);
      for (final n in ['01', '02', '03', '04']) {
        expect(find.text(n), findsOneWidget);
      }
      expect(find.text(l10n.onboardingFree), findsOneWidget);
      await _setUp(tester);
      expect(find.text('Ajouter un compte'), findsOneWidget);
    },
    seed: false,
    platform: TargetPlatform.linux,
  );

  testWidgets('on a tablet, the card pops in', (tester) async {
    tester.view.physicalSize = _tablet;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final budgets = Budgets(
      DeviceDatabase(NativeDatabase.memory()),
      MemoryBudgetFiles(),
    );
    await tester.runAsync(budgets.load);
    await tester.pumpWidget(BudgetsApp(budgets));
    for (
      var i = 0;
      i < 50 && find.text(l10n.onboardingCreate).evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
    final card = find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration! as BoxDecoration).boxShadow != null,
    );
    final popping = tester.getRect(card).width;
    await tester.pump(const Duration(milliseconds: 400));
    expect(popping, lessThan(559));
    expect(tester.getRect(card).width, 560);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });

  testApp('on a tablet, the setup is a raised card', _tablet, (tester) async {
    final card = find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration! as BoxDecoration).boxShadow != null,
    );
    expect(card, findsOneWidget);
    expect(tester.getSize(card).width, 560);
    await _setUp(tester);
  }, seed: false);

  testApp(
    'weeks start on the day the budget says',
    _phone,
    (tester) async {
      await tapOn(tester, find.bySemanticsLabel('Nouvelle opération'));
      await openField(tester, 'Date');
      final sunday = tester.getCenter(find.text('D')).dx;
      final monday = tester.getCenter(find.text('L')).dx;
      expect(sunday, lessThan(monday));
      final sixth = find.bySemanticsLabel(longDate(DateTime(2026, 12, 6)));
      expect(tester.getCenter(sixth).dx, closeTo(sunday, 1));
    },
    prepare: (repo) =>
        repo.setSetting(SettingKey.weekStart, 'sunday', label: 'Semaine'),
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

    await tapOn(tester, find.text('Livret'));
    await tapOn(tester, find.bySemanticsLabel('Gérer le compte'));
    await tapOn(tester, find.text('Supprimer le compte'));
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
