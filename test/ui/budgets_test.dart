import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/app/backup.dart';
import 'package:pecule/app/budgets.dart';
import 'package:pecule/app/providers.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/main.dart';
import 'package:pecule/ui/labels.dart';

import 'harness.dart';

const _phone = Size(390, 844);
const _small = Size(320, 640);
const _desktop = Size(1280, 824);

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(PeculeApp)));

/// Every budget the device keeps a trace of.
Future<int> _held(WidgetTester tester) async => (await tester.runAsync(
  () => _container(tester).read(deviceDatabaseProvider).budgets(),
))!.length;

Future<void> _openList(WidgetTester tester) async {
  await tapOn(tester, find.text('Plus'));
  await tapOn(tester, find.text(BudgetsLabels.card));
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await settle(tester);
}

/// Creates a budget in dollars, from scratch.
Future<void> _createAsso(WidgetTester tester) async {
  await tapOn(tester, find.text(BudgetsLabels.create));
  await tapOn(tester, find.text(Onboard.create));
  await tester.enterText(
    find.widgetWithText(TextField, Onboard.nameHint),
    'Association',
  );
  await tapOn(tester, find.bySemanticsLabel(RegExp(Onboard.currencyLabel)));
  await tapOn(tester, find.text(currencyLabel(Currency.usd)));
  await tapOn(tester, find.text(Onboard.next));
  await tapOn(tester, find.text(Onboard.next));
  await tapOn(tester, find.text(Onboard.later));
  await tapOn(tester, find.text(Onboard.open));
}

void main() {
  testApp('a phone creates a budget and goes from one to the other', _phone, (
    tester,
  ) async {
    expect(find.text('184,00\u00A0€'), findsOneWidget);
    await _openList(tester);
    expect(find.text(BudgetsLabels.title), findsOneWidget);
    expect(find.text(BudgetsLabels.open), findsOneWidget);
    await _createAsso(tester);
    expect(find.textContaining('€'), findsNothing);
    expect(moneyFormat.currency, Currency.usd);

    await _openList(tester);
    expect(find.text('Association'), findsWidgets);
    expect(find.text('Ouvert aujourd’hui'), findsOneWidget);
    await tapOn(tester, find.text('Budget perso'));
    expect(find.text('184,00\u00A0€'), findsOneWidget);

    clock = DateTime(2026, 12, 24);
    await _openList(tester);
    await tapOn(tester, find.text('Association'));
    expect(find.text('184,00\u00A0€'), findsNothing);
    clock = DateTime(2026, 12, 28);
    await _openList(tester);
    expect(find.text('Ouvert le 24 déc.'), findsOneWidget);
  });

  testApp('the sidebar of a computer does too', _desktop, (tester) async {
    Future<void> menu(String name) =>
        tapOn(tester, find.bySemanticsLabel(Prefs.switchBudget(name)));
    await menu('Budget perso');
    await _createAsso(tester);
    await menu('Association');
    await tapOn(tester, find.text('Budget perso'));
    expect(find.text('184,00\u00A0€'), findsWidgets);
    await tapOn(tester, find.text(NavLabels.settings));
    await tapOn(tester, find.text(BudgetsLabels.change));
    await tapOn(tester, find.text('Association'));
    expect(
      find.bySemanticsLabel(Prefs.switchBudget('Association')),
      findsOneWidget,
    );
  }, platform: TargetPlatform.linux);

  testApp('a new budget is given up from any step', _phone, (tester) async {
    Future<void> isBack() async {
      expect(find.text('184,00\u00A0€'), findsOneWidget);
      expect(await _held(tester), 1);
    }

    await _openList(tester);
    await tapOn(tester, find.text(BudgetsLabels.create));
    expect(find.text(Onboard.createAnotherText), findsOneWidget);
    expect(await _held(tester), 2);
    await tapOn(tester, find.bySemanticsLabel(Onboard.back));
    await isBack();

    await _openList(tester);
    await tapOn(tester, find.text(BudgetsLabels.create));
    await tapOn(tester, find.text(Onboard.join));
    await _back(tester);
    await _back(tester);
    await isBack();

    await _openList(tester);
    await tapOn(tester, find.text(BudgetsLabels.create));
    await tapOn(tester, find.text(Onboard.create));
    await tapOn(tester, find.text(Onboard.next));
    await tapOn(tester, find.text(Onboard.next));
    for (var i = 0; i < 4; i++) {
      await _back(tester);
    }
    await isBack();
  });

  testApp('the only budget has nothing to go back to', _phone, (tester) async {
    expect(find.text(Onboard.createText), findsOneWidget);
    expect(find.bySemanticsLabel(Onboard.back), findsNothing);
  }, seed: false);

  testApp(
    'opening another budget neither asks for the code nor stops the lock',
    _phone,
    (tester) async {
      final field = find.byType(TextField);
      await tester.enterText(field, '2468');
      await tapOn(tester, find.text(Prefs.unlock));
      await _openList(tester);
      await _createAsso(tester);
      expect(find.text(Prefs.locked), findsNothing);

      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      clock = clock.add(const Duration(minutes: 2));
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(find.text(Prefs.locked), findsOneWidget);
    },
    prefs: {'lock_salt': 'sel', 'lock_hash': lockDigest('2468', 'sel')},
  );

  testApp('deleting a budget names it and opens the other', _phone, (
    tester,
  ) async {
    await _openList(tester);
    await _createAsso(tester);
    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(Prefs.data));
    await tapOn(tester, find.text(Prefs.deleteBudgetCta));
    expect(find.text(Prefs.deleteBudgetTitle('Association')), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Association'),
      'Association',
    );
    await settle(tester);
    await tapOn(tester, find.text(Prefs.deleteBudgetConfirm));
    expect(find.text('184,00\u00A0€'), findsOneWidget);
    expect(await _held(tester), 1);
  });

  testApp('a budget that does not open leaves the others open', _phone, (
    tester,
  ) async {
    await _openList(tester);
    await _createAsso(tester);
    budgetFiles.held.remove(firstBudget);
    await _openList(tester);
    await tapOn(tester, find.text('Budget perso'));
    expect(find.text(BudgetsLabels.broken('Budget perso')), findsOneWidget);
    await tapOn(tester, find.text('Association'));
    expect(find.text('Plus'), findsOneWidget);
  });

  testApp('a small phone holds the list with a larger text', _small, (
    tester,
  ) async {
    await _openList(tester);
    await _createAsso(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    budgetFiles.held.remove(firstBudget);
    await _openList(tester);
    await tapOn(tester, find.text('Budget perso'));
    expect(find.text(BudgetsLabels.broken('Budget perso')), findsOneWidget);
    await tapOn(tester, find.text(BudgetsLabels.create));
    expect(find.text(Onboard.createAnotherText), findsOneWidget);
  }, prefs: const {'start': 'accounts'});
}
