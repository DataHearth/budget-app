import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/budget/payees.dart';
import 'package:pecule/budget/settings.dart';
import 'package:pecule/budget/split.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/theme/pecule_theme.dart';
import 'package:pecule/ui/labels.dart';
import 'package:pecule/ui/panel.dart';
import 'package:pecule/ui/transactions/form_parts.dart';
import 'package:pecule/ui/transactions/pickers.dart';
import 'package:pecule/ui/transactions/split_view.dart';
import 'package:pecule/ui/widgets.dart';

import 'harness.dart';

const _phone = Size(390, 844);
const _tallPhone = Size(390, 1600);
const _wide = Size(1280, 800);

Finder _label(Pattern label) => find.bySemanticsLabel(label);

Finder _option(String text) =>
    find.descendant(of: find.byType(OptionRow), matching: find.text(text));

/// A choice of the category picker that is not a category.
Finder _special(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(Tappable)).first;

Finder _row(String text) =>
    find.descendant(of: find.byType(FieldRow), matching: find.text(text));

Future<void> _openForm(WidgetTester tester) =>
    tapOn(tester, _label('Nouvelle opération').first);

Future<void> _pickCategory(WidgetTester tester, String name) async {
  await openField(tester, 'Catégorie');
  await tapOn(tester, name == 'Ventiler…' ? _special(name) : _option(name));
}

late BudgetRepository _repo;

Future<void> _keep(BudgetRepository repo) async => _repo = repo;

Future<BudgetData> _data(WidgetTester tester) async =>
    (await tester.runAsync(_repo.load))!;

int _available(BudgetData data, String name) => computeBudget(
  data,
  const Month(2026, 12),
).categories.firstWhere((l) => l.category.name == name).available;

String _categoryId(BudgetData data, String name) =>
    data.categories.firstWhere((c) => c.name == name && !c.deleted).id;

TransactionRow _saved(BudgetData data, String payee) => data.transactions
    .where((t) => !t.deleted && t.payee == payee && t.date == '2026-12-20')
    .single;

/// Whether the text of [finder] holds on one line, uncut.
bool _whole(WidgetTester tester, Finder finder) {
  final text = tester.renderObject<RenderParagraph>(finder);
  final line = text.getMinIntrinsicHeight(double.infinity);
  return !text.didExceedMaxLines &&
      text.getMaxIntrinsicWidth(double.infinity) <= text.size.width + 0.5 &&
      text.size.height < line * 1.5;
}

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testApp(
      'a 320 px phone keeps the kinds and the title whole on one line',
      const Size(320, 640),
      platform: platform,
      (tester) async {
        await tapOn(tester, _label('Nouvelle opération'));
        // A larger system font too, as phones often have it.
        for (final scale in [1.0, 1.3]) {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await settle(tester);
          for (final kind in ['Sortie', 'Entrée']) {
            await tapOn(tester, find.text(kind));
            for (final text in ['Sortie', 'Entrée', 'Nouvelle opération']) {
              expect(
                _whole(tester, find.text(text)),
                isTrue,
                reason: '$text at $scale',
              );
            }
          }
        }
      },
    );
  }

  testApp(
    'the amount is signed and typed on a keypad that chains a calculation',
    _phone,
    (tester) async {
      await _openForm(tester);
      expect(find.byType(FormKeypad), findsOneWidget);
      await typeKeys(tester, '1250');
      expect(find.text('−12,50\u00A0€'), findsOneWidget);

      await typeKeys(tester, '+300');
      expect(
        tester.getSemantics(_label(l10n.commonAdd)),
        isSemantics(isSelected: true),
      );
      expect(find.text('+ ${formatCents(300)}'), findsOneWidget);
      expect(find.text('−15,50\u00A0€'), findsOneWidget);
      await typeKeys(tester, '-100');
      expect(find.text(formatCents(1250)), findsOneWidget);
      expect(find.text('− ${formatCents(100)}'), findsOneWidget);

      await tapOn(tester, _label(l10n.commonDone));
      expect(find.text('− ${formatCents(100)}'), findsNothing);
      expect(find.text('−14,50\u00A0€'), findsOneWidget);
      expect(find.byType(FormKeypad), findsNothing);

      await tapOn(tester, find.text('Entrée'));
      final income = find.text('+14,50\u00A0€');
      expect(
        tester.widget<Text>(income).style?.color,
        tester.element(income).colors.ok,
      );
      // Back on an amount, digits write a new one.
      await tapOn(tester, find.byType(AmountBox));
      await typeKeys(tester, '7');
      expect(find.text('+0,07\u00A0€'), findsOneWidget);
    },
  );

  testApp(
    'the kind resets the category, and an income goes to assign',
    _phone,
    (tester) async {
      await _openForm(tester);
      expect(_row('Choisir une catégorie'), findsOneWidget);
      expect(_row('Aujourd’hui · 20 déc.'), findsOneWidget);
      await typeAmount(tester, '20');
      await pickPayee(tester, 'Prime');
      await _pickCategory(tester, 'Courses');
      expect(_row('Courses'), findsOneWidget);

      await tapOn(tester, find.text('Entrée'));
      expect(_row('Reste à attribuer'), findsOneWidget);
      await openField(tester, 'Catégorie');
      expect(find.text(l10n.transactionToAssignHint), findsOneWidget);
      expect(
        find.descendant(
          of: _special(l10n.transactionToAssignHint),
          matching: find.text(formatCents(18400)),
        ),
        findsOneWidget,
      );
      expect(find.text('Ventiler…'), findsNothing);
      await tapOn(tester, _label('Fermer'));
      await tapOn(tester, find.text('Enregistrer'));

      final data = await _data(tester);
      final saved = _saved(data, 'Prime');
      expect(
        (saved.amount, saved.inflow, saved.categoryId),
        (2000, true, null),
      );
    },
    prepare: _keep,
  );

  testApp(
    'the category says what it has left, and what this takes from it',
    _tallPhone,
    (tester) async {
      final courses = _available(await _data(tester), 'Courses');
      await tapOn(tester, find.text('Comptes'));
      await tapOn(tester, find.text('Compte courant'));
      await tapOn(tester, find.text('Biocoop'));
      // What it held before this one was spent, then what is left.
      expect(
        find.text('${formatCents(courses + 5412)} → ${formatCents(courses)}'),
        findsOneWidget,
      );
      expect(find.text(l10n.commonAvailable), findsOneWidget);

      await typeAmount(tester, '300');
      final over = 30000 - courses - 5412;
      expect(
        find.text(l10n.transactionOverspend(formatCents(over))),
        findsOneWidget,
      );
      expect(
        find.text('${formatCents(courses + 5412)} → ${formatCents(-over)}'),
        findsOneWidget,
      );

      await tapOn(tester, find.text('Supprimer l’opération'));
      expect(
        find.text(l10n.transactionDeleteText('Biocoop', formatCents(-5412))),
        findsOneWidget,
      );
      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).danger,
        isTrue,
      );
      await tapOn(tester, find.text('Conserver'));
      expect(find.text('Modifier l’opération'), findsOneWidget);
    },
    prepare: _keep,
  );

  testApp(
    'the categories show their state, and nothing is said for a card',
    _phone,
    (tester) async {
      await _openForm(tester);
      await openField(tester, 'Catégorie');
      final tags = tester.widgetList<AvailableTag>(find.byType(AvailableTag));
      final restaurants = tags.singleWhere(
        (t) => t.line.category.name == 'Restaurants',
      );
      expect(restaurants.line.status, CategoryStatus.over);
      final box = tester.widget<Container>(
        find
            .descendant(
              of: find.byWidget(restaurants),
              matching: find.byType(Container),
            )
            .first,
      );
      expect((box.decoration! as BoxDecoration).color, isNotNull);
      expect(
        tags.where((t) => t.line.isCard),
        isEmpty,
        reason: 'a card payment is not spent on',
      );
      expect(find.text('Ventiler…'), findsOneWidget);
      expect(find.text('Reste à attribuer'), findsNothing);
    },
  );

  testApp('payees are searched, created, and their rule files them', _phone, (
    tester,
  ) async {
    await _openForm(tester);
    await openField(tester, 'Tiers');
    expect(find.text(l10n.transactionPayeeRule('Électricité')), findsOneWidget);
    final bakery = payeeList(await _data(tester))
        .singleWhere((p) => p.name == 'Boulangerie');
    expect(bakery.count, greaterThan(0));
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('Boulangerie'),
          matching: find.byType(OptionRow),
        ),
        matching: find.text(l10n.settingsOps(bakery.count)),
      ),
      findsOneWidget,
    );
    final search = find.widgetWithText(
      TextField,
      'Rechercher ou saisir un nouveau tiers',
    );
    await tester.enterText(search, 'zzz');
    await settle(tester);
    expect(find.text('Créer « zzz »'), findsOneWidget);
    expect(find.text(l10n.transactionNoPayeeMatch), findsOneWidget);
    await tester.enterText(search, 'EDF');
    await settle(tester);
    expect(find.text('Créer « EDF »'), findsNothing);
    await tapOn(tester, _option('EDF'));

    expect(_row('EDF'), findsOneWidget);
    expect(_row('Électricité'), findsOneWidget);
    expect(find.text(l10n.transactionFromRule), findsOneWidget);
    await openField(tester, 'Tiers');
    expect(
      tester
          .widget<OptionRow>(
            find.ancestor(of: _option('EDF'), matching: find.byType(OptionRow)),
          )
          .selected,
      isTrue,
    );
    await tapOn(tester, _label('Fermer'));

    await _pickCategory(tester, 'Courses');
    expect(find.text(l10n.transactionFromRule), findsNothing);
  }, prepare: _keep);

  testApp('only an expense offers to be split', _phone, (tester) async {
    final offer = find.text(l10n.transactionSplitAcross);
    await _openForm(tester);
    expect(offer, findsOneWidget);
    await tapOn(tester, find.text('Entrée'));
    expect(offer, findsNothing);
    await tapOn(tester, find.text('Sortie'));
    await _pickCategory(tester, 'Ventiler…');
    expect(offer, findsNothing);
    expect(find.text('VENTILATION'), findsOneWidget);
  });

  testApp(
    'a split shares the amount and is saved only once it adds up',
    _phone,
    (tester) async {
      await _openForm(tester);
      await typeAmount(tester, '62,50');
      await pickPayee(tester, 'Hypermarché');
      await _pickCategory(tester, 'Courses');
      await tapOn(tester, find.text(l10n.transactionSplitAcross));
      expect(find.text(l10n.transactionSplitAcross), findsNothing);
      expect(_row(l10n.transactionSplitValue(2)), findsOneWidget);
      expect(find.text('VENTILATION'), findsOneWidget);
      expect(_label(l10n.transactionLineAmountOf('Courses')), findsOneWidget);

      await tapOn(tester, find.text(l10n.commonAddLine));
      expect(_label(l10n.transactionRemoveLine), findsNWidgets(3));
      await tapOn(tester, _label(l10n.transactionRemoveLine).last);
      expect(_label(l10n.transactionRemoveLine), findsNWidgets(2));

      // Typed on the keypad, into the line.
      await tapOn(tester, _label(l10n.transactionLineAmountOf('Courses')));
      await typeKeys(tester, '5210');
      expect(find.text('−62,50\u00A0€'), findsOneWidget);
      expect(
        tester.getSemantics(_label(l10n.transactionFillRest)),
        isSemantics(value: 'Reste ${formatCents(1040)}'),
      );

      // A line without a category, then a rest: both keep the form open.
      await tapOn(tester, find.text('Enregistrer'));
      expect(find.text('Nouvelle opération'), findsOneWidget);
      await tapOn(tester, find.text('Choisir une catégorie'));
      expect(find.text(l10n.transactionLineCategory), findsOneWidget);
      await tapOn(tester, _option('Maison'));
      await tapOn(tester, find.text('Enregistrer'));
      expect(find.text('Nouvelle opération'), findsOneWidget);

      await tapOn(tester, _label(l10n.transactionFillRest));
      expect(
        tester.getSemantics(_label(l10n.transactionFillRest)),
        isSemantics(value: 'Reste ${formatCents(0)}'),
      );
      await tapOn(tester, find.text('Enregistrer'));
      expect(find.text('Nouvelle opération'), findsNothing);

      final data = await _data(tester);
      final saved = _saved(data, 'Hypermarché');
      expect(saved.categoryId, isNull);
      expect(saved.splitShares, [
        (categoryId: _categoryId(data, 'Courses'), amount: -5210),
        (categoryId: _categoryId(data, 'Maison'), amount: -1040),
      ]);
    },
    prepare: _keep,
  );

  testApp(
    'a split one opens with its shares and shows in its categories',
    _tallPhone,
    (tester) async {
      await tapOn(tester, find.text('Comptes'));
      await tapOn(tester, find.text('Compte courant'));
      await tester.scrollUntilVisible(
        find.text('Carrefour'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.textContaining(l10n.transactionSplitShort(2), findRichText: true),
        findsOneWidget,
      );
      expect(find.byType(SplitMark), findsOneWidget);
      expect(_label(RegExp(l10n.transactionSplitMark)), findsOneWidget);
      await tapOn(tester, find.text('Carrefour'));
      expect(_row(l10n.transactionSplitValue(2)), findsOneWidget);
      expect(
        tester.getSemantics(_label(l10n.transactionLineAmountOf('Maison'))),
        isSemantics(value: '10,40 €'),
      );
      await tapOn(tester, _label('Annuler'));

      await tapOn(tester, find.text('Budget'));
      await openCategory(tester, 'Maison');
      await tester.scrollUntilVisible(
        find.text('Carrefour'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(formatCents(-1040)), findsOneWidget);
      expect(
        find.text(TxnLabels.partOf('Grosses courses du mois', -6250)),
        findsOneWidget,
      );
    },
  );

  testApp('a marker is chosen, and named once for all', _phone, (tester) async {
    await _openForm(tester);
    expect(_row(l10n.transactionNoFlag), findsOneWidget);
    await openField(tester, 'Marqueur');
    expect(find.text(l10n.transactionFlagHint), findsOneWidget);
    expect(find.text(l10n.transactionChoose), findsNWidgets(6));
    await tester.enterText(
      find.widgetWithText(TextField, 'Rouge'),
      'À rembourser',
    );
    await tapOn(tester, find.text(l10n.transactionChoose).first);
    expect(_row('À rembourser'), findsOneWidget);

    await typeAmount(tester, '8');
    await pickPayee(tester, 'Pharmacie');
    await tapOn(tester, find.text('Enregistrer'));
    final data = await _data(tester);
    expect(_saved(data, 'Pharmacie').flag, 'red');
    expect(flagNames(data.settings), {'red': 'À rembourser'});
  }, prepare: _keep);

  testApp(
    'the other accounts are payees of their own, and make a transfer',
    _phone,
    (tester) async {
      await _openForm(tester);
      await openField(tester, 'Tiers');
      expect(find.text('VIREMENTS ENTRE COMPTES'), findsOneWidget);
      expect(_option('Virement vers Compte courant'), findsNothing);
      await tapOn(tester, _option('Virement vers Livret A'));
      expect(_row('Virement vers Livret A'), findsOneWidget);
      // Between two accounts of the budget, there is nothing to file.
      expect(_row('Catégorie'), findsNothing);

      await tapOn(tester, find.text('Entrée'));
      expect(_row('Virement depuis Livret A'), findsOneWidget);
      expect(_row('Catégorie'), findsNothing);

      // A payee makes it an ordinary transaction again.
      await pickPayee(tester, 'Prime');
      expect(_row('Reste à attribuer'), findsOneWidget);

      // The accounts are searched along with the payees.
      await openField(tester, 'Tiers');
      await tester.enterText(find.byType(TextField).last, 'livret');
      await settle(tester);
      expect(_option('Virement depuis Livret A'), findsOneWidget);
      expect(_option('Virement depuis Visa Premier'), findsNothing);
      await tapOn(tester, _option('Virement depuis Livret A'));

      await openField(tester, 'Compte');
      expect(_option('Livret A'), findsNothing);
      final visa = find.ancestor(
        of: _option('Visa Premier'),
        matching: find.byType(OptionRow),
      );
      final balance = tester.widget<Amount>(
        find.descendant(of: visa, matching: find.byType(Amount)),
      );
      expect(balance.cents, lessThan(0));
      expect(balance.style?.color, tester.element(visa).colors.bad);
    },
  );

  testApp(
    'a transfer entered as an income leaves the other account, and opens so',
    _phone,
    (tester) async {
      Future<List<(String, int)>> halves() async {
        final data = await _data(tester);
        final names = {for (final a in data.accounts) a.id: a.name};
        return [
          for (final t in data.transactions)
            if (!t.deleted && t.transferId != null && t.date == '2026-12-20')
              (names[t.accountId]!, t.amount),
        ]..sort((a, b) => a.$2.compareTo(b.$2));
      }

      final before = await halves();
      await _openForm(tester);
      await tapOn(tester, find.text('Entrée'));
      await typeAmount(tester, '70');
      await openField(tester, 'Tiers');
      await tapOn(tester, _option('Virement depuis Livret A'));
      await tapOn(tester, find.text('Enregistrer'));
      expect(before, isEmpty);
      expect(await halves(), [('Livret A', -7000), ('Compte courant', 7000)]);

      // Opened from the account it came into, it still reads as an income.
      await tapOn(tester, find.text('Comptes'));
      await tapOn(tester, find.text('Compte courant'));
      await tapOn(tester, find.textContaining('Livret A → Compte courant'));
      expect(_row('Virement depuis Livret A'), findsOneWidget);
      expect(_row('Compte courant'), findsOneWidget);
      await tapOn(tester, find.text('Sortie'));
      expect(_row('Virement vers Livret A'), findsOneWidget);
      await tapOn(tester, find.text('Enregistrer'));
      expect(await halves(), [('Compte courant', -7000), ('Livret A', 7000)]);
    },
    prepare: _keep,
  );

  testApp(
    'on a desktop the payee typed is a transfer once it names one',
    _wide,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text('Nouvelle opération').first);
      await tester.enterText(find.widgetWithText(TextField, '0,00'), '70');
      final payee = find.widgetWithText(TextField, 'Nom du tiers');
      await tapOn(tester, payee);
      expect(find.text('VIREMENTS ENTRE COMPTES'), findsOneWidget);
      await tester.enterText(payee, 'virement vers livret a');
      await settle(tester);
      expect(_label('Catégorie'), findsNothing);
      await tapOn(tester, find.text('Enregistrer'));
      final data = await _data(tester);
      expect([
        for (final t in data.transactions)
          if (t.transferId != null && t.date == '2026-12-20') t.payee,
      ], List.filled(2, transferPayee('Compte courant', 'Livret A')));
    },
    prepare: _keep,
  );

  testApp('pointing is a switch on a touch screen', _phone, (tester) async {
    await _openForm(tester);
    expect(find.byType(TrackSwitch), findsOneWidget);
    expect(find.text(l10n.transactionClearedOff), findsOneWidget);
    await tapOn(tester, find.text(l10n.commonCleared));
    expect(find.text(l10n.transactionClearedOn), findsOneWidget);
    expect(tester.widget<TrackSwitch>(find.byType(TrackSwitch)).on, isTrue);
  });

  testApp(
    'on an iPhone the header has text buttons around a centred title',
    _phone,
    platform: TargetPlatform.iOS,
    (tester) async {
      await _openForm(tester);
      expect(find.text('Annuler'), findsOneWidget);
      final title = tester.widget<Text>(find.text('Nouvelle opération').last);
      expect(title.textAlign, TextAlign.center);
      expect(title.style?.fontSize, 17);
      await tapOn(tester, find.text('Annuler'));
      expect(find.text('Nouvelle opération'), findsNothing);
    },
  );

  testApp('on Android the header closes with an X', _phone, (tester) async {
    await _openForm(tester);
    expect(find.text('Annuler'), findsNothing);
    expect(_label('Annuler'), findsOneWidget);
    final title = tester.widget<Text>(find.text('Nouvelle opération').last);
    expect(title.style?.fontSize, 20);
  });

  testApp(
    'the tablet keeps the keypad beside the form and its pickers over it',
    _wide,
    (tester) async {
      await _openForm(tester);
      final dialog = find.byType(Dialog);
      final form = find.descendant(of: dialog, matching: find.byType(Column));
      expect(tester.getSize(form.first), const Size(640, 640));
      final keypad = tester.getRect(find.byType(FormKeypad));
      expect(keypad.left, greaterThan(tester.getRect(_row('Tiers')).right));
      expect(find.text(l10n.transactionSaveAndNew), findsNothing);

      await openField(tester, 'Tiers');
      final search = find.widgetWithText(
        TextField,
        'Rechercher ou saisir un nouveau tiers',
      );
      expect(tester.getRect(search).left, greaterThan(keypad.left - 20));
      expect(
        tester.getSemantics(
          find
              .ancestor(of: _row('Tiers'), matching: find.byType(Tappable))
              .first,
        ),
        isSemantics(isSelected: true),
      );
      await tester.enterText(search, 'EDF');
      await settle(tester);
      await tapOn(tester, _option('EDF'));
      expect(search, findsNothing);
      expect(_row('Électricité'), findsOneWidget);
    },
  );

  testApp(
    'the desktop dialog has two columns and a footer, and is typed into',
    _wide,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text('Nouvelle opération').first);
      final payee = find.widgetWithText(TextField, 'Nom du tiers');
      final account = _label('Compte');
      expect(
        tester.getRect(account).left,
        greaterThan(tester.getRect(payee).right),
      );
      expect(
        tester.getRect(find.text('Sortie').last).top,
        lessThan(tester.getRect(payee).top),
      );
      Finder inDialog(String text) =>
          find.descendant(of: find.byType(Dialog), matching: find.text(text));
      for (final button in [
        'Annuler',
        l10n.transactionSaveAndNew,
        'Enregistrer',
      ]) {
        expect(inDialog(button), findsOneWidget);
      }
      expect(inDialog('Supprimer'), findsNothing);
      expect(find.byType(Checkbox), findsOneWidget);
      expect(find.text('−'), findsOneWidget);
      expect(find.text('€'), findsOneWidget);

      // The payees open with the field, before anything is typed.
      await tapOn(tester, payee);
      final known = knownPayees(await _data(tester));
      expect(known.length, greaterThan(6));
      Finder dropdown(String text) => find.descendant(
        of: find.byType(CompositedTransformFollower),
        matching: find.text(text),
      );
      for (final p in known.take(6)) {
        expect(dropdown(p.name), findsOneWidget, reason: p.name);
      }
      expect(dropdown(known[6].name), findsNothing);
      await tester.enterText(payee, 'Nouv');
      await settle(tester);
      expect(dropdown('Créer « Nouv »'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expect(find.text('Créer « Nouv »'), findsNothing);
      expect(payee.evaluate().isEmpty, isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expect(find.text(l10n.transactionSaveAndNew), findsNothing);

      await tapOn(tester, find.text('Nouvelle opération').first);
      await tester.enterText(find.widgetWithText(TextField, '0,00'), '12');
      await tapOn(tester, find.widgetWithText(TextField, 'Nom du tiers'));
      await tester.enterText(
        find.widgetWithText(TextField, 'Nom du tiers'),
        'ED',
      );
      await settle(tester);
      await tapOn(tester, find.text('EDF').last);
      expect(find.text(l10n.transactionFromRule), findsOneWidget);
      expect(
        tester.getSemantics(_label('Catégorie')),
        isSemantics(value: 'Électricité'),
      );
      await tapOn(tester, _label(TxnLabels.flagColorName('red')));
      await tester.enterText(
        find.widgetWithText(TextField, l10n.transactionNoteHint),
        'Régularisation',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(tester);
      expect(find.text(l10n.transactionSaveAndNew), findsNothing);

      final data = await _data(tester);
      final saved = data.transactions.singleWhere(
        (t) => t.memo == 'Régularisation',
      );
      expect(
        (saved.amount, saved.categoryId, saved.flag),
        (-1200, _categoryId(data, 'Électricité'), 'red'),
      );
    },
    prepare: _keep,
  );

  testApp(
    'on a desktop a split is typed in its lines, and editing offers delete',
    _wide,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text('Nouvelle opération').first);
      await tester.enterText(find.widgetWithText(TextField, '0,00'), '30');
      await tapOn(tester, find.text(l10n.transactionSplitAcross));
      final lines = find.byWidgetPredicate(
        (w) =>
            w is Semantics && w.properties.label == l10n.transactionLineAmount,
      );
      expect(lines, findsNWidgets(2));
      await tester.enterText(
        find.descendant(of: lines.first, matching: find.byType(TextField)),
        '30',
      );
      await tapOn(tester, _label(l10n.transactionLineCategory).first);
      await tapOn(tester, _option('Courses'));
      await tapOn(tester, _label(l10n.transactionRemoveLine).last);
      expect(lines, findsOneWidget);
      await tapOn(tester, find.text('Enregistrer'));
      expect(find.text(l10n.transactionSaveAndNew), findsNothing);
      final data = await _data(tester);
      // A single line left is a plain category.
      final saved = data.transactions.singleWhere(
        (t) => t.amount == -3000 && t.date == '2026-12-20',
      );
      expect(
        (saved.categoryId, saved.split),
        (_categoryId(data, 'Courses'), null),
      );

      // Opened from a category, a split one comes whole.
      await tapOn(tester, find.text('Budget'));
      await tapOn(tester, find.text('Courses'));
      await tapOn(tester, find.text('Tout voir'));
      await tapOn(tester, find.text('Carrefour'));
      expect(find.text('Modifier l’opération'), findsOneWidget);
      expect(
        tester.getSemantics(_label('Catégorie')),
        isSemantics(value: l10n.transactionSplitValue(2)),
      );
      expect(find.widgetWithText(TextField, '10,40'), findsOneWidget);
      expect(find.widgetWithText(TextField, '62,50'), findsOneWidget);
      final dialog = find.byType(Dialog);
      expect(
        find.descendant(of: dialog, matching: find.text('Supprimer')),
        findsOneWidget,
      );
      expect(find.text(l10n.transactionSaveAndNew), findsNothing);
    },
    prepare: _keep,
  );
}
