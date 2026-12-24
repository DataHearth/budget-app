import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/app/backup.dart';
import 'package:pecule/app/budgets.dart';
import 'package:pecule/app/providers.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/l10n/l10n.dart';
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
  await tapOn(tester, find.text(l10n.budgetsCard));
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await settle(tester);
}

/// Creates a budget in dollars, from scratch.
Future<void> _createAsso(WidgetTester tester) async {
  await tapOn(tester, find.text(l10n.commonNewBudget));
  await tapOn(tester, find.text(l10n.onboardingCreate));
  await tester.enterText(
    find.widgetWithText(TextField, l10n.onboardingNameHint),
    'Association',
  );
  await tapOn(
    tester,
    find.bySemanticsLabel(RegExp(l10n.onboardingCurrencyLabel)),
  );
  await tapOn(tester, find.text(currencyLabel(Currency.usd)));
  await tapOn(tester, find.text(l10n.commonContinue));
  await tapOn(tester, find.text(l10n.commonContinue));
  await tapOn(tester, find.text(l10n.commonLater));
  await tapOn(tester, find.text(l10n.onboardingOpen));
}

void main() {
  testApp(
    'a phone that has a budget joins a device from its settings',
    _phone,
    (tester) async {
      await tapOn(tester, find.text('Plus'));
      await tapOn(tester, find.text(l10n.syncSummaryAlone));
      await tapOn(tester, find.bySemanticsLabel(l10n.syncJoin));
      expect(find.text(l10n.syncJoinText), findsOneWidget);
      expect(await _held(tester), 2);

      await _back(tester);
      expect(find.text(l10n.onboardingCreate), findsOneWidget);
      await _back(tester);
      expect(find.text('184,00\u00A0€'), findsOneWidget);
      expect(await _held(tester), 1);
    },
  );

  testApp('a phone joins a device from the list of budgets', _phone, (
    tester,
  ) async {
    await _openList(tester);
    await tapOn(tester, find.text(l10n.syncJoin));
    expect(find.text(l10n.syncJoinText), findsOneWidget);
  });

  testApp('a desktop joins a device from the menu of budgets', _desktop, (
    tester,
  ) async {
    await tapOn(
      tester,
      find.bySemanticsLabel(l10n.settingsSwitchBudget('Budget perso')),
    );
    await tapOn(tester, find.text(l10n.syncJoin));
    expect(find.text(l10n.syncJoinText), findsOneWidget);
  });

  testApp('a phone creates a budget and goes from one to the other', _phone, (
    tester,
  ) async {
    expect(find.text('184,00\u00A0€'), findsOneWidget);
    await _openList(tester);
    expect(find.text(l10n.budgetsTitle), findsOneWidget);
    expect(find.text(l10n.budgetsOpen), findsOneWidget);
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
        tapOn(tester, find.bySemanticsLabel(l10n.settingsSwitchBudget(name)));
    await menu('Budget perso');
    await _createAsso(tester);
    await menu('Association');
    await tapOn(tester, find.text('Budget perso'));
    expect(find.text('184,00\u00A0€'), findsWidgets);
    await tapOn(tester, find.text(l10n.commonSettings));
    await tapOn(tester, find.text(l10n.budgetsChange));
    await tapOn(tester, find.text('Association'));
    expect(
      find.bySemanticsLabel(l10n.settingsSwitchBudget('Association')),
      findsOneWidget,
    );
  }, platform: TargetPlatform.linux);

  testApp('a new budget is given up from any step', _phone, (tester) async {
    Future<void> isBack() async {
      expect(find.text('184,00\u00A0€'), findsOneWidget);
      expect(await _held(tester), 1);
    }

    await _openList(tester);
    await tapOn(tester, find.text(l10n.commonNewBudget));
    expect(find.text(l10n.onboardingCreateAnotherText), findsOneWidget);
    expect(await _held(tester), 2);
    await tapOn(tester, find.bySemanticsLabel(l10n.commonBack));
    await isBack();

    await _openList(tester);
    await tapOn(tester, find.text(l10n.commonNewBudget));
    await tapOn(tester, find.text(l10n.onboardingJoin));
    await _back(tester);
    await _back(tester);
    await isBack();

    await _openList(tester);
    await tapOn(tester, find.text(l10n.commonNewBudget));
    await tapOn(tester, find.text(l10n.onboardingCreate));
    await tapOn(tester, find.text(l10n.commonContinue));
    await tapOn(tester, find.text(l10n.commonContinue));
    for (var i = 0; i < 4; i++) {
      await _back(tester);
    }
    await isBack();
  });

  testApp('the only budget has nothing to go back to', _phone, (tester) async {
    expect(find.text(l10n.onboardingCreateText), findsOneWidget);
    expect(find.bySemanticsLabel(l10n.commonBack), findsNothing);
  }, seed: false);

  testApp(
    'opening another budget neither asks for the code nor stops the lock',
    _phone,
    (tester) async {
      final field = find.byType(TextField);
      await tester.enterText(field, '2468');
      await tapOn(tester, find.text(l10n.settingsUnlock));
      await _openList(tester);
      await _createAsso(tester);
      expect(find.text(l10n.settingsLocked), findsNothing);

      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      clock = clock.add(const Duration(minutes: 2));
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(find.text(l10n.settingsLocked), findsOneWidget);
    },
    prefs: {'lock_salt': 'sel', 'lock_hash': lockDigest('2468', 'sel')},
  );

  testApp('deleting a budget names it and opens the other', _phone, (
    tester,
  ) async {
    await _openList(tester);
    await _createAsso(tester);
    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text(l10n.settingsData));
    await tapOn(tester, find.text(l10n.settingsDeleteBudgetCta));
    expect(find.text(l10n.settingsDeleteTitle('Association')), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Association'),
      'Association',
    );
    await settle(tester);
    await tapOn(tester, find.text(l10n.settingsDeleteBudgetConfirm));
    expect(find.text('184,00\u00A0€'), findsOneWidget);
    expect(await _held(tester), 1);
  });

  testApp('the list renames and deletes a budget that is not open', _phone, (
    tester,
  ) async {
    await _openList(tester);
    await _createAsso(tester);
    await _openList(tester);
    await tapOn(
      tester,
      find.bySemanticsLabel(l10n.budgetsManageOne('Budget perso')),
    );
    await tester.enterText(find.byType(TextField), 'Maison');
    await tapOn(tester, find.text(l10n.commonSave));
    expect(find.text('Maison'), findsOneWidget);
    expect(find.text('Budget perso'), findsNothing);

    await tapOn(tester, find.bySemanticsLabel(l10n.budgetsManageOne('Maison')));
    await tapOn(tester, find.text(l10n.settingsDeleteBudgetCta));
    expect(find.text(l10n.settingsDeleteTitle('Maison')), findsOneWidget);
    // Nothing goes until its name is typed.
    await tapOn(tester, find.text(l10n.settingsDeleteBudgetConfirm));
    expect(await _held(tester), 2);
    await tester.enterText(find.byType(TextField).last, 'Maison');
    await settle(tester);
    await tapOn(tester, find.text(l10n.settingsDeleteBudgetConfirm));
    expect(find.text('Maison'), findsNothing);
    expect(find.text(l10n.budgetsOpen), findsOneWidget);
    expect(await _held(tester), 1);
  });

  testApp('a computer manages the budget open from its menu', _desktop, (
    tester,
  ) async {
    await tapOn(
      tester,
      find.bySemanticsLabel(l10n.settingsSwitchBudget('Budget perso')),
    );
    await tapOn(tester, find.text(l10n.budgetsManage));
    await tapOn(
      tester,
      find.bySemanticsLabel(l10n.budgetsManageOne('Budget perso')),
    );
    await tester.enterText(find.byType(TextField).last, 'Maison');
    await tapOn(tester, find.text(l10n.commonSave));
    // In the list, and on the screen behind it.
    expect(find.text('Maison'), findsWidgets);
    expect(find.text('Budget perso'), findsNothing);

    await tapOn(tester, find.bySemanticsLabel(l10n.budgetsManageOne('Maison')));
    await tapOn(tester, find.text(l10n.settingsDeleteBudgetCta));
    await tester.enterText(find.byType(TextField).last, 'Maison');
    await settle(tester);
    await tapOn(tester, find.text(l10n.settingsDeleteBudgetConfirm));
    expect(find.text(l10n.onboardingCreateText), findsOneWidget);
  }, platform: TargetPlatform.linux);

  testApp('a budget that does not open leaves the others open', _phone, (
    tester,
  ) async {
    await _openList(tester);
    await _createAsso(tester);
    budgetFiles.held.remove(firstBudget);
    await _openList(tester);
    await tapOn(tester, find.text('Budget perso'));
    expect(find.text(l10n.budgetsBroken('Budget perso')), findsOneWidget);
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
    expect(find.text(l10n.budgetsBroken('Budget perso')), findsOneWidget);
    await tapOn(tester, find.text(l10n.commonNewBudget));
    expect(find.text(l10n.onboardingCreateAnotherText), findsOneWidget);
  }, prefs: const {'start': 'accounts'});
}
