import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/theme/pecule_theme.dart';
import 'package:pecule/ui/accounts/accounts_screen.dart';
import 'package:pecule/ui/accounts/register_screen.dart';
import 'package:pecule/ui/bank/bank_screen.dart';
import 'package:pecule/ui/budget/budget_screen.dart';
import 'package:pecule/ui/import/import_screen.dart';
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

/// The colour of each logical pixel of the app as it is drawn now.
Future<Color Function(double x, double y)> _pixels(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byType(RepaintBoundary).first,
  );
  late final ByteData bytes;
  late final int width;
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    width = image.width;
    bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  });
  return (x, y) {
    final i = (y.floor() * width + x.floor()) * 4;
    return Color.fromARGB(
      bytes.getUint8(i + 3),
      bytes.getUint8(i),
      bytes.getUint8(i + 1),
      bytes.getUint8(i + 2),
    );
  };
}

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
    expect(find.text(l10n.importAmounts), findsOneWidget);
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
      find.bySemanticsLabel(l10n.commonBack),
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
      expect(find.text(l10n.settingsBudgetsHere.toUpperCase()), findsNothing);
      await tapOn(
        tester,
        find.bySemanticsLabel(l10n.settingsSwitchBudget('Budget perso')),
      );
      expect(find.text(l10n.settingsBudgetsHere.toUpperCase()), findsOneWidget);
      expect(find.text(l10n.settingsBudgetOpen), findsOneWidget);
      expect(find.text('Budget perso'), findsNWidgets(2));

      await tapOn(tester, find.text(l10n.settingsDevices));
      expect(find.text(l10n.settingsBudgetsHere.toUpperCase()), findsNothing);
      expect(find.text(l10n.commonStatus), findsOneWidget);

      await tapOn(
        tester,
        find.bySemanticsLabel(l10n.settingsSwitchBudget('Budget perso')),
      );
      await tapOn(tester, find.text(l10n.settingsBudgetSettings));
      expect(find.text(l10n.commonMonthStart), findsOneWidget);
      expect(find.text(l10n.commonStatus), findsNothing);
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
        await tapOn(tester, find.text(l10n.accountsOpen));
        await below(RegisterScreen);
        await go(Destination.accounts);
        await tapOn(tester, find.bySemanticsLabel(l10n.commonImportFile));
        await below(ImportScreen);
      },
    );
  }

  // The band of the status bar takes the colour of what it sits on: the
  // surface of a header, or the page of a screen without one, as the
  // phone-like budget of a narrow tablet. The rail runs up beneath it.
  for (final (size, sidebar) in [
    (const Size(768, 1024), false),
    (const Size(1280, 800), true),
  ]) {
    testApp(
      'the status bar of the ${sidebar ? 'sidebar' : 'rail'} matches what '
      'lies under it',
      size,
      (tester) async {
        tester.view.padding = const FakeViewPadding(top: 24);
        tester.view.viewPadding = const FakeViewPadding(top: 24);
        await settle(tester);
        final nav = sidebar ? 248.0 : 80.0;
        final edge = size.width - 6;

        final shot = await _pixels(tester);
        expect(shot(nav - 1, 10), shot(nav - 1, size.height / 2));
        expect(shot(nav - 1, 10), isNot(shot(nav / 2, 10)));
        for (final destination in [
          Destination.budget,
          Destination.accounts,
          Destination.review,
          Destination.scheduled,
          Destination.reports,
          Destination.bank,
          Destination.settings,
        ]) {
          await tapOn(
            tester,
            find.text(sidebar ? destination.title : destination.short).first,
          );
          final shot = await _pixels(tester);
          expect(shot(edge, 10), shot(edge, 26), reason: destination.name);
        }
      },
    );
  }

  testApp(
    'a narrow tablet shows its budget on the page, up to the status bar',
    const Size(768, 1024),
    (tester) async {
      tester.view.padding = const FakeViewPadding(top: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 24);
      await settle(tester);
      final page = tester.element(find.byType(BudgetScreen)).colors.background;
      expect((await _pixels(tester))(700, 10), page);
    },
  );

  // A gesture bar below and a display cutout to the left, on a tablet held
  // sideways: the rail widens over the cutout, and the screen beside it
  // keeps its controls above the bar, without a gap of its own.
  testApp(
    'the rail and its screen stay clear of the bars and of a cutout',
    const Size(1024, 768),
    (tester) async {
      final rail = find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_Rail',
      );
      final add = find.bySemanticsLabel(l10n.commonNewTransaction);
      Future<double> titleInset() async {
        await tapOn(tester, find.text(Destination.settings.short).first);
        return tester.getTopLeft(find.text(l10n.commonSettings).last).dx -
            tester.getTopLeft(find.byType(SettingsScreen)).dx;
      }

      final bare = await titleInset();
      tester.view.padding = const FakeViewPadding(
        top: 24,
        left: 40,
        bottom: 48,
      );
      tester.view.viewPadding = const FakeViewPadding(
        top: 24,
        left: 40,
        bottom: 48,
      );
      await settle(tester);
      expect(await titleInset(), bare, reason: 'no inset of the settings');
      expect(tester.getSize(rail).width, 80 + 40.0);
      expect(
        tester.getRect(find.byType(SettingsScreen)).left,
        tester.getRect(rail).right,
      );
      expect(tester.getRect(add).left, greaterThanOrEqualTo(40));
      expect(tester.getRect(add).right, lessThanOrEqualTo(80 + 40.0));

      await tapOn(tester, find.text(Destination.review.short).first);
      await tapOn(tester, find.text('Carrefour City').first);
      expect(
        tester.getRect(find.text(l10n.commonApprove).last).bottom,
        lessThanOrEqualTo(768 - 48),
        reason: 'the buttons at the foot of the pane clear the gesture bar',
      );
      expect(tester.getRect(rail).bottom, 768, reason: 'the rail runs under');
    },
  );

  // A phone keeps insetting each screen on its own.
  testApp('a phone screen stays below the status bar', _phone, (tester) async {
    await tapOn(tester, find.text(l10n.commonMore));
    double top() => tester
        .widgetList<Text>(
          find.descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Text),
          ),
        )
        .map((text) => tester.getRect(find.byWidget(text)).top)
        .reduce((a, b) => a < b ? a : b);
    final bare = top();
    tester.view.padding = const FakeViewPadding(top: 24, left: 30);
    tester.view.viewPadding = const FakeViewPadding(top: 24, left: 30);
    await settle(tester);
    expect(top(), bare + 24);
  });

  testApp(
    'a tap in the sidebar leaves its list where it was',
    const Size(1280, 800),
    (tester) async {
      final search = find.text(l10n.settingsSearchShort);
      final list = find
          .ancestor(of: search, matching: find.byType(Scrollable))
          .first;
      final top = tester.getTopLeft(list).dy;
      for (final label in [
        Destination.reports.title,
        Destination.budget.title,
        'Compte courant',
      ]) {
        await tapOn(
          tester,
          find.descendant(of: list, matching: find.text(label)),
        );
        expect(
          tester.state<ScrollableState>(list).position.pixels,
          0,
          reason: label,
        );
        expect(tester.getTopLeft(search).dy, greaterThan(top), reason: label);
      }
    },
    platform: TargetPlatform.linux,
  );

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
      await tapOn(tester, find.text(l10n.settingsSecurity));
      expect(find.text(l10n.settingsLock), findsOneWidget);
      await back(tester);
      at(SettingsScreen);
      expect(find.text(l10n.settingsSecurity), findsOneWidget);
      await back(tester);
      at(BudgetScreen);

      await tapOn(tester, find.text('Plus'));
      await tapOn(tester, find.text(l10n.commonBankSync));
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

      await tapOn(tester, find.text(l10n.navStatsShort));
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

      await tapOn(tester, find.text(l10n.commonBank));
      at(BankScreen);
      await back(tester);
      at(BudgetScreen);

      await tapOn(tester, find.text(l10n.commonSettings).last);
      await tapOn(tester, find.text(l10n.settingsSecurity));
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
          find.bySemanticsLabel(l10n.settingsSwitchBudget('Budget perso')),
        );
        await tapOn(tester, find.text(l10n.settingsDevices));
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
        await tapOn(tester, find.text(l10n.commonBank));
        await tapOn(tester, find.text(l10n.bankAppTitle));
        expect(find.text(l10n.commonBankSync), findsNothing);
        await back(tester);
        at(BankScreen);
        expect(find.text(l10n.commonBankSync), findsOneWidget);
        await back(tester);
        at(BudgetScreen);
      },
    );
  });
}
