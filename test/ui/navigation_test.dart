import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/theme/pecule_theme.dart';
import 'package:pecule/ui/accounts/accounts_screen.dart';
import 'package:pecule/ui/accounts/register_screen.dart';
import 'package:pecule/ui/bank/bank_screen.dart';
import 'package:pecule/ui/budget/budget_screen.dart';
import 'package:pecule/ui/import/import_screen.dart';
import 'package:pecule/ui/labels.dart';
import 'package:pecule/ui/review/review_screen.dart';
import 'package:pecule/ui/scheduled/scheduled_screen.dart';
import 'package:pecule/ui/settings/settings_screen.dart';
import 'package:pecule/ui/shell.dart';
import 'package:pecule/ui/stats/stats_screen.dart';
import 'package:pecule/ui/widgets.dart';

import 'harness.dart';

const _phone = Size(390, 844);
const _tablet = Size(1024, 800);
const _desktop = Size(1280, 1000);

/// A Pixel phone of 1080 × 2400 pixels, in logical pixels.
const _pixel = Size(412, 915);

Color? _color(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text).last).style?.color;

void main() {
  // The app's « Grande » size is 1.1 and a phone's own setting goes beyond.
  for (final (size, place) in [
    (const Size(768, 1024), 'the rail of a tablet'),
    (const Size(320, 640), 'the tab bar of a phone'),
  ]) {
    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      testApp('$place holds a larger text', size, platform: platform, (
        tester,
      ) async {
        for (final scale in [1.1, 1.3]) {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await settle(tester);
          await tapOn(tester, find.text('Comptes').last);
          await tapOn(tester, find.text('Budget').last);
          expect(find.text('Comptes'), findsWidgets);
        }
      });
    }
  }

  for (final (platform, ios) in [
    (TargetPlatform.android, false),
    (TargetPlatform.iOS, true),
  ]) {
    testApp(
      'the tab of the screen open is ${ios ? 'tinted' : 'set on a pill'}',
      _phone,
      platform: platform,
      (tester) async {
        final c = tester.element(find.text('Budget').last).colors;
        expect(_color(tester, 'Budget'), ios ? c.accent : c.text);
        expect(_color(tester, 'Comptes'), c.textTertiary);
        final pills = find.byWidgetPredicate(
          (w) =>
              w is AnimatedContainer &&
              (w.decoration as BoxDecoration?)?.color == c.accentSoft,
        );
        expect(pills, ios ? findsNothing : findsOneWidget);
      },
    );
  }

  testApp('the rail names the amounts switch and opens the review', _tablet, (
    tester,
  ) async {
    expect(find.text(Prefs.amounts), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel('Masquer les montants'));
    expect(find.bySemanticsLabel('Afficher les montants'), findsOneWidget);
    final amounts = find.descendant(
      of: find.byType(Amount),
      matching: find.byType(ExcludeSemantics),
    );
    expect(amounts, findsWidgets);
    expect(
      tester.widgetList<ExcludeSemantics>(amounts).every((w) => w.excluding),
      isTrue,
    );

    await tapOn(
      tester,
      find.bySemanticsLabel('À valider, 5 opérations en attente'),
    );
    expect(find.text('5 opérations en attente'), findsOneWidget);
    expect(
      find.bySemanticsLabel(BankLabels.back),
      findsNothing,
      reason: 'the rail is the way back',
    );
  });

  testApp(
    'the sidebar opens the budget menu and its settings',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      expect(find.text('Budget perso'), findsOneWidget);
      expect(find.text(Prefs.budgetsHere.toUpperCase()), findsNothing);
      await tapOn(
        tester,
        find.bySemanticsLabel(Prefs.switchBudget('Budget perso')),
      );
      expect(find.text(Prefs.budgetsHere.toUpperCase()), findsOneWidget);
      expect(find.text(Prefs.budgetOpen), findsOneWidget);
      expect(find.text('Budget perso'), findsNWidgets(2));

      await tapOn(tester, find.text(Prefs.devices));
      expect(find.text(Prefs.budgetsHere.toUpperCase()), findsNothing);
      expect(find.text(Prefs.syncState), findsOneWidget);

      await tapOn(
        tester,
        find.bySemanticsLabel(Prefs.switchBudget('Budget perso')),
      );
      await tapOn(tester, find.text(Prefs.budgetSettings));
      expect(find.text(Prefs.monthStart), findsOneWidget);
      expect(find.text(Prefs.syncState), findsNothing);
    },
  );

  // An Android tablet draws its status bar over the app: every screen of a
  // rail or a sidebar starts below it, once.
  for (final (size, sidebar) in [
    (const Size(768, 1024), false),
    (const Size(1280, 800), true),
  ]) {
    testApp(
      'the ${sidebar ? 'sidebar' : 'rail'} keeps every screen below the '
      'status bar',
      size,
      (tester) async {
        double top(Finder within) => tester
            .widgetList<Text>(
              find.descendant(of: within, matching: find.byType(Text)),
            )
            .map((text) => tester.getRect(find.byWidget(text)).top)
            .reduce((a, b) => a < b ? a : b);

        Future<void> below(Type screen) async {
          tester.view.padding = FakeViewPadding.zero;
          tester.view.viewPadding = FakeViewPadding.zero;
          await settle(tester);
          final bare = top(find.byType(screen));
          tester.view.padding = const FakeViewPadding(top: 24);
          tester.view.viewPadding = const FakeViewPadding(top: 24);
          await settle(tester);
          expect(top(find.byType(screen)), bare + 24, reason: '$screen');
        }

        Future<void> go(Destination destination) => tapOn(
          tester,
          find.text(sidebar ? destination.title : destination.short).first,
        );

        await below(BudgetScreen);
        expect(
          top(find.byType(Scaffold).first),
          greaterThanOrEqualTo(24),
          reason: 'the ${sidebar ? 'sidebar' : 'rail'} too',
        );
        for (final (destination, screen) in const [
          (Destination.accounts, AccountsScreen),
          (Destination.review, ReviewScreen),
          (Destination.scheduled, ScheduledScreen),
          (Destination.reports, StatsScreen),
          (Destination.bank, BankScreen),
          (Destination.settings, SettingsScreen),
        ]) {
          await go(destination);
          await below(screen);
        }
        await go(Destination.accounts);
        await tapOn(tester, find.text(AccountLabels.open));
        await below(RegisterScreen);
        await go(Destination.accounts);
        await tapOn(tester, find.bySemanticsLabel(AccountLabels.importFile));
        await below(ImportScreen);
      },
    );
  }

  group('the system back', () {
    late int Function() exits;
    Future<void> back(WidgetTester tester) async {
      await tester.binding.handlePopRoute();
      await settle(tester);
    }

    void at(Type screen) {
      expect(find.byType(screen), findsOneWidget);
      expect(exits(), 0, reason: 'the app is still open');
    }

    void watch(WidgetTester tester) {
      var count = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemNavigator.pop') count++;
          return null;
        },
      );
      exits = () => count;
    }

    testApp('goes from a tab to the budget before leaving', _pixel, (
      tester,
    ) async {
      watch(tester);
      await tapOn(tester, find.text('Plus'));
      await tapOn(tester, find.text(Prefs.security));
      expect(find.text(Prefs.lock), findsOneWidget);
      await back(tester);
      at(SettingsScreen);
      expect(find.text(Prefs.security), findsOneWidget);
      await back(tester);
      at(BudgetScreen);

      await tapOn(tester, find.text('Plus'));
      await tapOn(tester, find.text(Prefs.bank));
      at(BankScreen);
      await back(tester);
      at(SettingsScreen);
      await back(tester);
      at(BudgetScreen);

      await tapOn(tester, find.text('Comptes'));
      await tapOn(tester, find.text('Compte courant'));
      at(RegisterScreen);
      await back(tester);
      at(AccountsScreen);
      await back(tester);
      at(BudgetScreen);

      await tapOn(tester, find.text(NavLabels.statsShort));
      at(StatsScreen);
      await back(tester);
      at(BudgetScreen);

      await back(tester);
      expect(exits(), 1, reason: 'back on the budget leaves the app');
    });

    testApp('of a tablet goes from a rail destination to the budget', _tablet, (
      tester,
    ) async {
      watch(tester);
      await tapOn(
        tester,
        find.bySemanticsLabel('À valider, 5 opérations en attente'),
      );
      at(ReviewScreen);
      await back(tester);
      at(BudgetScreen);

      await tapOn(tester, find.text(NavLabels.bankShort));
      at(BankScreen);
      await back(tester);
      at(BudgetScreen);

      await tapOn(tester, find.text(NavLabels.settings).last);
      await tapOn(tester, find.text(Prefs.security));
      await back(tester);
      at(BudgetScreen);

      await back(tester);
      expect(exits(), 1);
    });

    testApp(
      'of a desktop goes from an account or the settings to the budget',
      _desktop,
      platform: TargetPlatform.linux,
      (tester) async {
        watch(tester);
        await tapOn(tester, find.text('Compte courant').first);
        at(RegisterScreen);
        await back(tester);
        at(BudgetScreen);

        await tapOn(tester, find.text('Compte courant').first);
        await tapOn(
          tester,
          find.bySemanticsLabel(Prefs.switchBudget('Budget perso')),
        );
        await tapOn(tester, find.text(Prefs.devices));
        at(SettingsScreen);
        await back(tester);
        at(BudgetScreen);

        await back(tester);
        expect(exits(), 1);
      },
    );

    testApp(
      'closes what a screen opened before leaving it',
      const Size(768, 1024),
      (tester) async {
        watch(tester);
        await tapOn(tester, find.text(NavLabels.bankShort));
        await tapOn(tester, find.text(BankLabels.appTitle));
        expect(find.text(BankLabels.title), findsNothing);
        await back(tester);
        at(BankScreen);
        expect(find.text(BankLabels.title), findsOneWidget);
        await back(tester);
        at(BudgetScreen);
      },
    );
  });
}
